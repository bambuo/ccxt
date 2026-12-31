// Generates the per-exchange Cangjie test dispatcher used by cangjie/tests/test_runner.cj.
//
// Input comes from stdin (assembled by cangjie/scripts/test-runner.sh):
//   ID=<exchange-id>
//   ===CCXT_CJ_FIXTURE_BEGIN=== <request|response>
//   <fixture json>
//   ===CCXT_CJ_FIXTURE_END===
//   ===CCXT_CJ_SOURCE_BEGIN=== <filename>
//   <generated cangjie source, most-derived class first>
//   ===CCXT_CJ_SOURCE_END===
//
// Output goes to stdout; the shell redirects it into cangjie/target/tests/dispatch_<id>.cj.
// The official static request/response fixtures call exchange methods by name with JSON args.
// Cangjie has no runtime reflection, so we emit one typed `TestHarness` for the requested
// exchange: it instantiates the generated exchange class and maps each fixture method name to a
// direct typed call (converting `ArrayList<Any>` arguments and materializing TS defaults for
// omitted trailing arguments like `timeframe = '1m'` / `params = {}`).

import fs from 'node:fs';
import ts from 'typescript6';

const input = fs.readFileSync(0, 'utf8');

// The input is assembled by the trusted shell wrapper from repository files; the exchange id
// is validated by the shell before collection and re-checked here.
let exchangeId = '';
if (/^ID=[A-Za-z0-9]+$/m.test(input)) {
    exchangeId = input.match(/^ID=([A-Za-z0-9]+)$/m)![1];
}
if (!exchangeId) {
    console.error('cangjieTestDispatch: missing ID= header on stdin');
    process.exit(2);
}

interface ParamSig {
    name: string;
    type: string;
}

interface MethodSig {
    name: string;
    params: ParamSig[];
    ret: string;
}

interface SourceBlock {
    name: string;
    text: string;
}

const fixtures: { kind: string; data: any }[] = [];
const sources: SourceBlock[] = [];

{
    const lines = input.split('\n');
    let mode = 'idle';
    let blockKind = '';
    let blockName = '';
    let buffer: string[] = [];
    for (const line of lines) {
        if (mode === 'idle') {
            if (line.startsWith('===CCXT_CJ_FIXTURE_BEGIN=== ')) {
                mode = 'fixture';
                blockKind = line.slice('===CCXT_CJ_FIXTURE_BEGIN=== '.length).trim();
                buffer = [];
            } else if (line.startsWith('===CCXT_CJ_SOURCE_BEGIN=== ')) {
                mode = 'source';
                blockName = line.slice('===CCXT_CJ_SOURCE_BEGIN=== '.length).trim();
                buffer = [];
            }
        } else if (mode === 'fixture') {
            if (line === '===CCXT_CJ_FIXTURE_END===') {
                fixtures.push({ kind: blockKind, data: JSON.parse(buffer.join('\n')) });
                mode = 'idle';
            } else {
                buffer.push(line);
            }
        } else if (mode === 'source') {
            if (line === '===CCXT_CJ_SOURCE_END===') {
                sources.push({ name: blockName, text: buffer.join('\n') });
                mode = 'idle';
            } else {
                buffer.push(line);
            }
        }
    }
}

if (sources.length === 0) {
    console.error(`cangjieTestDispatch: no generated Cangjie sources for '${exchangeId}'`);
    process.exit(1);
}

const lowerFirst = (s: string): string => s.charAt(0).toLowerCase() + s.slice(1);

function splitTopLevel(raw: string): string[] {
    const out: string[] = [];
    if (raw.trim() === '') return out;
    let depth = 0;
    let cur = '';
    for (const ch of raw) {
        if (ch === '<' || ch === '(' || ch === '[') depth++;
        else if (ch === '>' || ch === ')' || ch === ']') depth--;
        if (ch === ',' && depth === 0) {
            out.push(cur.trim());
            cur = '';
        } else {
            cur += ch;
        }
    }
    if (cur.trim() !== '') out.push(cur.trim());
    return out;
}

function parseParams(raw: string): ParamSig[] {
    return splitTopLevel(raw).map((p) => {
        const idx = p.indexOf(':');
        if (idx < 0) return { name: p.trim(), type: '' };
        const name = p.slice(0, idx).trim().replace(/^`|`$/g, '');
        const type = p.slice(idx + 1).trim();
        return { name, type };
    });
}

const METHOD_RE = /^\s*public\s+(?:open\s+)?func\s+`?([A-Za-z_][A-Za-z0-9_]*)`?\s*\(([^)]*)\)\s*:\s*([^{]+?)\s*\{/;
const CLASS_RE = /^\s*public\s+open\s+class\s+([A-Za-z_][A-Za-z0-9_]*)(?:\s*<:\s*([A-Za-z_][A-Za-z0-9_]*))?/;

function parseSource(text: string): { className: string; methods: Map<string, MethodSig[]> } {
    let className = '';
    const methods = new Map<string, MethodSig[]>();
    for (const line of text.split('\n')) {
        if (!className) {
            const cm = line.match(CLASS_RE);
            if (cm) {
                className = cm[1];
                continue;
            }
        }
        const mm = line.match(METHOD_RE);
        if (mm) {
            const name = mm[1];
            const list = methods.get(name) ?? [];
            list.push({ name, params: parseParams(mm[2]), ret: mm[3].trim() });
            methods.set(name, list);
        }
    }
    return { className, methods };
}

const parsedSources = sources.map((s) => parseSource(s.text));
const className = parsedSources[0].className;
if (!className) {
    console.error(`cangjieTestDispatch: cannot determine exchange class name for '${exchangeId}'`);
    process.exit(1);
}

// Methods exercised by the live unified-method runner and --idTests, independent of whether a
// static fixture for the exchange uses them. Missing ones are simply omitted from the harness
// (invoke throws NotSupported and the runner skips them).
const LIVE_METHOD_SPECS: Record<string, number> = {
    loadMarkets: 0,
    fetchMarkets: 0,
    fetchCurrencies: 0,
    fetchTicker: 1,
    fetchTickers: 1,
    fetchOrderBook: 1,
    fetchTrades: 3,
    fetchOHLCV: 2,
    fetchStatus: 0,
    fetchTime: 0,
    createOrder: 6,
    createOrders: 2,
    // Binance implicit order endpoints exercised by the --idTests brokerId suite.
    dapiPrivatePostOrder: 1,
    dapiPrivatePostBatchOrders: 1,
    fapiPrivatePostAlgoOrder: 1,
    papiPostUmOrder: 1,
    papiPostCmOrder: 1,
    papiPostMarginOrder: 1,
    sapiPostMarginOrder: 1,
    papiPostUmAlgoOrder: 1,
    papiPostCmConditionalOrder: 1,
    papiPostUmConditionalOrder: 1,
    eapiPrivatePostOrder: 1,
    eapiPrivatePostBatchOrders: 1,
    sapiPostEquityOrderPlace: 1,
    privatePostOrderListOco: 1,
    privatePostOrderListOtoco: 1,
    sapiPostMarginOrderOco: 1,
    papiPostMarginOrderOco: 1,
    privatePostOrderOco: 1,
    privatePostOrderListOto: 1,
    privatePostOrderListOpo: 1,
    privatePostOrderListOpoco: 1,
    privatePostOrderCancelReplace: 1,
};

// Fixture methods with the largest arg list any entry passes.
const maxArgsByMethod = new Map<string, number>();
const fixtureMethods = new Set<string>();
for (const { data } of fixtures) {
    const methods = data['methods'] ?? {};
    for (const method of Object.keys(methods)) {
        fixtureMethods.add(method);
        let maxArgs = 0;
        for (const entry of methods[method]) {
            const len = Array.isArray(entry['input']) ? entry['input'].length : 0;
            if (len > maxArgs) maxArgs = len;
        }
        const previous = maxArgsByMethod.get(method);
        if (previous === undefined || maxArgs > previous) maxArgsByMethod.set(method, maxArgs);
    }
}
for (const [method, args] of Object.entries(LIVE_METHOD_SPECS)) {
    const previous = maxArgsByMethod.get(method);
    if (previous === undefined || args > previous) maxArgsByMethod.set(method, args);
}
if (maxArgsByMethod.size === 0) {
    console.error(`cangjieTestDispatch: no methods to dispatch for '${exchangeId}'`);
    process.exit(1);
}

// Resolve a signature per fixture method, most-derived source first. Fixtures often omit
// trailing defaults, so a signature must accept every argument the entry passes.
const sigByMethod = new Map<string, MethodSig>();
const missing: string[] = [];
for (const [method, maxArgs] of [...maxArgsByMethod.entries()].sort((a, b) => a[0].localeCompare(b[0]))) {
    let found: MethodSig | undefined;
    for (const parsed of parsedSources) {
        const list = parsed.methods.get(method);
        if (!list) continue;
        const matching = list.filter((s) => s.params.length >= maxArgs).sort((a, b) => a.params.length - b.params.length);
        if (matching.length > 0) {
            found = matching[0];
            break;
        }
    }
    if (found === undefined) {
        if (fixtureMethods.has(method)) missing.push(method);
        continue;
    }
    sigByMethod.set(method, found);
}
if (missing.length > 0) {
    console.error(`cangjieTestDispatch: ${exchangeId} fixture methods not implemented in Cangjie: ${missing.join(', ')}`);
    process.exit(1);
}

function defaultExpr(param: ParamSig): string {
    const t = param.type;
    if (t === 'Dict') return 'Dict()';
    if (t === 'ArrayList<Dict>') return 'ArrayList<Dict>()';
    if (t === 'ArrayList<String>') return 'ArrayList<String>()';
    if (t === 'ArrayList<Any>') return 'ArrayList<Any>()';
    if (t.startsWith('?')) return 'None';
    if (t === 'String') return param.name === 'timeframe' ? '"1m"' : '""';
    if (t === 'Float64') return '0.0';
    if (t === 'Int64') return '0';
    if (t === 'Bool') return 'false';
    throw new Error(`cangjieTestDispatch: unsupported default for parameter '${param.name}: ${t}'`);
}

// TS default initializers are lost in the generated Cangjie signatures (open methods cannot
// declare default parameters), while the official static fixtures rely on them when a trailing
// argument is omitted or null. Parse the TS class chain in the same derived -> base order.
interface TsDefault {
    kind: 'none' | 'undefined' | 'null' | 'string' | 'number' | 'bool' | 'dict' | 'list' | 'unknown';
    value?: string | number | boolean;
    raw?: string;
}

function findTsFileForSource(name: string): string | undefined {
    const base = name.replace(/\.cj$/, '');
    if (base === 'exchange_base') return 'ts/src/base/Exchange.ts';
    if (base.endsWith('_api')) return undefined;
    const candidates = [`ts/src/${base}.ts`, `ts/src/pro/${base}.ts`, `ts/src/prediction/${base}.ts`];
    if (base.endsWith('_pro')) {
        const id = base.slice(0, -4);
        candidates.unshift(`ts/src/pro/${id}.ts`, `ts/src/${id}.ts`);
    }
    return candidates.find((p) => fs.existsSync(p));
}

function extractTsDefault(param: ts.ParameterDeclaration, sf: ts.SourceFile): TsDefault {
    const init = param.initializer;
    if (init === undefined) return { kind: 'none' };
    if (ts.isStringLiteral(init) || ts.isNoSubstitutionTemplateLiteral(init)) {
        return { kind: 'string', value: init.text };
    }
    if (ts.isNumericLiteral(init)) {
        return { kind: 'number', value: Number(init.text) };
    }
    if (ts.isPrefixUnaryExpression(init) && init.operator === ts.SyntaxKind.MinusToken && ts.isNumericLiteral(init.operand)) {
        return { kind: 'number', value: -Number(init.operand.text) };
    }
    if (init.kind === ts.SyntaxKind.TrueKeyword) return { kind: 'bool', value: true };
    if (init.kind === ts.SyntaxKind.FalseKeyword) return { kind: 'bool', value: false };
    if (init.kind === ts.SyntaxKind.NullKeyword) return { kind: 'null' };
    if (ts.isIdentifier(init) && init.text === 'undefined') return { kind: 'undefined' };
    if (ts.isObjectLiteralExpression(init) && init.properties.length === 0) return { kind: 'dict' };
    if (ts.isArrayLiteralExpression(init) && init.elements.length === 0) return { kind: 'list' };
    return { kind: 'unknown', raw: init.getText(sf) };
}

function parseTsMethodDefaults(text: string, path: string): Map<string, TsDefault[]> {
    const sf = ts.createSourceFile(path, text, ts.ScriptTarget.Latest, true, ts.ScriptKind.TS);
    const out = new Map<string, TsDefault[]>();
    const visit = (node: ts.Node): void => {
        if (ts.isClassDeclaration(node) || ts.isClassExpression(node)) {
            for (const member of node.members) {
                if (!ts.isMethodDeclaration(member) || member.name === undefined) continue;
                const name = member.name.getText(sf).replace(/^['"]|['"]$/g, '');
                if (out.has(name)) continue;
                out.set(name, member.parameters.map((p) => extractTsDefault(p, sf)));
            }
        }
        ts.forEachChild(node, visit);
    };
    visit(sf);
    return out;
}

const tsDefaultsByMethod = new Map<string, TsDefault[]>();
for (const source of sources) {
    const tsPath = findTsFileForSource(source.name);
    if (tsPath === undefined) continue;
    let text = '';
    try {
        text = fs.readFileSync(tsPath, 'utf8');
    } catch {
        continue;
    }
    for (const [method, defaults] of parseTsMethodDefaults(text, tsPath)) {
        if (!tsDefaultsByMethod.has(method)) {
            tsDefaultsByMethod.set(method, defaults);
        }
    }
}

function formatCjNumber(value: number): string {
    const text = String(value);
    return text.includes('.') || text.includes('e') || text.includes('E') ? text : `${text}.0`;
}

function cjStringLit(value: string): string {
    return '"' + value.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\$\{/g, '\\${').replace(/\n/g, '\\n').replace(/\r/g, '\\r').replace(/\t/g, '\\t') + '"';
}

function cjDefaultFor(param: ParamSig, index: number, tsParams: TsDefault[] | undefined): string {
    const t = param.type;
    const d = tsParams?.[index] ?? { kind: 'none' as const };
    if (t === 'String') {
        if (d.kind === 'string') return cjStringLit(String(d.value));
        return param.name === 'timeframe' ? '"1m"' : '""';
    }
    if (t === '?String') {
        if (d.kind === 'string') return `Some(${cjStringLit(String(d.value))})`;
        return 'None';
    }
    if (t === 'Float64') {
        if (d.kind === 'number') return formatCjNumber(Number(d.value));
        return '0.0';
    }
    if (t === '?Float64') {
        if (d.kind === 'number') return `Some(${formatCjNumber(Number(d.value))})`;
        return 'None';
    }
    if (t === 'Int64') {
        if (d.kind === 'number') return String(Math.trunc(Number(d.value)));
        return '0';
    }
    if (t === '?Int64') {
        if (d.kind === 'number') return `Some(${Math.trunc(Number(d.value))})`;
        return 'None';
    }
    if (t === 'Bool') {
        if (d.kind === 'bool') return d.value ? 'true' : 'false';
        return 'false';
    }
    if (t === 'Dict') return 'Dict()';
    if (t === 'ArrayList<Dict>') return 'ArrayList<Dict>()';
    if (t === 'ArrayList<String>') return 'ArrayList<String>()';
    if (t === 'ArrayList<Any>') return 'ArrayList<Any>()';
    if (t === '?ArrayList<String>') {
        if (d.kind === 'list') return 'Some(ArrayList<String>())';
        return 'None';
    }
    return defaultExpr(param);
}

function argExpr(param: ParamSig, index: number, tsParams: TsDefault[] | undefined): string {
    const t = param.type;
    switch (t) {
        case 'String':
            return `TestArgStr(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case '?String':
            return `TestArgOptStr(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case 'Float64':
            return `TestArgFloat(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case '?Float64':
            return `TestArgOptFloat(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case 'Int64':
            return `TestArgInt(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case '?Int64':
            return `TestArgOptInt(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case 'Bool':
            return `TestArgBool(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case 'Dict':
            return `TestArgDict(args, ${index})`;
        case 'ArrayList<Dict>':
            return `TestArgDictList(args, ${index})`;
        case 'ArrayList<String>':
            return `TestArgStrList(args, ${index})`;
        case '?ArrayList<String>':
            return `TestArgOptStrList(args, ${index}, ${cjDefaultFor(param, index, tsParams)})`;
        case 'ArrayList<Any>':
            return `TestArgAnyList(args, ${index})`;
        case 'ArrayList<ArrayList<String>>':
            return `TestArgNestedStrList(args, ${index})`;
        default:
            throw new Error(`cangjieTestDispatch: unsupported parameter type '${t}' for ${param.name}`);
    }
}

const lines: string[] = [];
lines.push('// Generated by build/cangjieTestDispatch.ts — do not edit.');
lines.push('package ccxt');
lines.push('');
lines.push('import std.collection.*');
lines.push('');
lines.push('public class TestHarness {');
lines.push(`    private let concrete: ${className}`);
lines.push('');
lines.push('    public init(config: Dict) {');
lines.push(`        this.concrete = ${className}(config)`);
lines.push('    }');
lines.push('');
lines.push('    public func asExchange(): Exchange {');
lines.push('        this.concrete');
lines.push('    }');
lines.push('');
lines.push('    public func invoke(method: String, args: ArrayList<Any>): Any {');
for (const [method, sig] of sigByMethod.entries()) {
    lines.push(`        if (method == "${method}") {`);
    const tsParams = tsDefaultsByMethod.get(method);
    sig.params.forEach((param, i) => {
        lines.push(`            let a${i} = ${argExpr(param, i, tsParams)}`);
    });
    const argNames = sig.params.map((_, i) => `a${i}`).join(', ');
    const call = `this.concrete.${method}(${argNames})`;
    const valueExpr = sig.ret.startsWith('Future<') ? `(${call}).get()` : call;
    let ret = valueExpr;
    if (sig.ret === 'Future<ArrayList<Dict>>' || sig.ret === 'Future<ArrayList<String>>') {
        ret = `AnyList(${valueExpr})`;
    } else if (sig.ret === 'Future<ArrayList<?Dict>>') {
        ret = `TestOptDictRowsToAny(${valueExpr})`;
    } else if (sig.ret === 'Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>>') {
        ret = `TestOhlcvRowsToAny(${valueExpr})`;
    } else if (sig.ret.startsWith('Future<?')) {
        ret = `OptToAny(${valueExpr})`;
    } else if (sig.ret === 'Future<(?Bool, Dict)>') {
        ret = `TestTuple2ToAny(OptToAny(${valueExpr}[0]), ${valueExpr}[1])`;
    } else if (sig.ret === 'Future<(Bool, Bool)>') {
        ret = `TestTuple2ToAny(${valueExpr}[0], ${valueExpr}[1])`;
    }
    lines.push(`            return ${ret}`);
    lines.push('        }');
}
lines.push(`        throw NotSupported("Cangjie test dispatcher: method '${'${method}'}' is not implemented for ${exchangeId}")`);
lines.push('    }');
lines.push('}');
lines.push('');
process.stdout.write(lines.join('\n'));