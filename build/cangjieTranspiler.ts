// Cangjie transpiler driver: TS sources -> Typed IR -> `package ccxt` Cangjie sources.
//
// Output layout (one directory = one package, which is also what makes `extend` blocks on std
// types visible to the generated code):
//   cangjie/src/<id>.cj            the exchange class (`Paymium <: PaymiumApi`)
//   cangjie/src/<id>_api.cj        the implicit-API class generated from `ts/src/abstract/<id>.ts`
//   cangjie/src/*.cj               hand-written runtime and base (not touched here)
//
// Usage: tsx build/cangjieTranspiler.ts <exchange...> | --all
//        tsx build/cangjieTranspiler.ts --pro <exchange...> | --pro --all   (ts/src/pro -> <id>_pro.cj)

import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { createIRProgram } from './ir/program.js';
import { lowerSourceFile } from './ir/lower.js';
import { CangjiePrinter } from './ir/printers/cangjie.js';
import { addModuleParamDefaults, collectHandwrittenParamDefaults } from './ir/printers/cangjie/defaults.js';
import type { CjBaseSig } from './ir/printers/cangjie/context.js';
import type { IRModule, IRParam } from './ir/types.js';
import { isMainEntry } from './transpile.js';

const BASE_MARKER = '// METHODS BELOW THIS LINE ARE TRANSPILED FROM TYPESCRIPT';
/** Fixed output directory: everything generated lives beside the hand-written runtime. */
const OUT_DIR = path.join(process.cwd(), 'cangjie/src');
const TS_SRC = path.join(process.cwd(), 'ts/src');
/** Exchange ids are plain identifiers; anything else never names a file below `ts/src`. */
const PLAIN_ID = /^[A-Za-z0-9]+$/;

const read = (id: string): string => readFileSync(path.join(TS_SRC, `${id}.ts`), 'utf8');

/** `abstract/<parent>.js` import chain of an exchange (aliases extend their parent's API class). */
function abstractChainOf(id: string): string[] {
    const chain: string[] = [];
    let current = id;
    for (let hop = 0; hop < 8 && PLAIN_ID.test(current); hop++) {
        const match = read(current).match(/from\s+'[^']*abstract\/([A-Za-z0-9]+)\.js'/);
        if (match === null || chain.includes(match[1])) break;
        chain.push(match[1]);
        current = match[1];
    }
    return chain;
}

const PRO_SRC = path.join(TS_SRC, 'pro');

const readPro = (id: string): string => readFileSync(path.join(PRO_SRC, `${id}.ts`), 'utf8');

/** The REST exchange id a `ts/src/pro/<id>.ts` module extends (`import <x>Rest from '../<rest>.js'`). */
function proRestId(id: string): string {
    const src = readPro(id);
    const m = src.match(/from\s+'\.\.\/([A-Za-z0-9]+)\.js'/);
    if (m !== null) return m[1];
    // Pro aliases extend `../abstract/pro/<name>.js`, which itself extends an existing pro venue.
    const abs = src.match(/from\s+'\.\.\/abstract\/pro\/([A-Za-z0-9]+)\.js'/);
    if (abs !== null) {
        const absSrc = readFileSync(path.join(TS_SRC, 'abstract', 'pro', `${abs[1]}.ts`), 'utf8');
        const parent = absSrc.match(/from\s+'\.\.\/\.\.\/pro\/([A-Za-z0-9]+)\.js'/);
        if (parent !== null) return parent[1];
    }
    throw new Error(`cangjieTranspiler: pro/${id}.ts has no REST parent import`);
}

/**
 * REST parent exchange id of an alias: `ts/src/<id>.ts` imports `abstract/<alias>.js` and that
 * abstract file imports the sibling venue (`abstract/bequant.ts` -> `../hitbtc.js`). The Cangjie
 * class for the alias extends that parent class, so a scoped transpile must also emit the parent.
 */
function restAliasParentId(id: string): string | undefined {
    if (!existsSync(path.join(TS_SRC, `${id}.ts`))) return undefined;
    const src = read(id);
    const abs = src.match(/from\s+'\.\/abstract\/([A-Za-z0-9]+)\.js'/);
    if (abs === null) return undefined;
    const absPath = path.join(TS_SRC, 'abstract', `${abs[1]}.ts`);
    if (!existsSync(absPath)) return undefined;
    const absSrc = readFileSync(absPath, 'utf8');
    const parent = absSrc.match(/from\s+'\.\.\/([A-Za-z0-9]+)\.js'/);
    if (parent === null) return undefined;
    const parentId = parent[1];
    if (parentId === id || !existsSync(path.join(TS_SRC, `${parentId}.ts`))) return undefined;
    return parentId;
}

/** Pro parent venue id of a pro alias (`../abstract/pro/<id>.js` -> `../../pro/<parent>.js`). */
function proAliasParentId(id: string): string | undefined {
    const src = readPro(id);
    const abs = src.match(/from\s+'\.\.\/abstract\/pro\/([A-Za-z0-9]+)\.js'/);
    if (abs === null) return undefined;
    const absPath = path.join(TS_SRC, 'abstract', 'pro', `${abs[1]}.ts`);
    if (!existsSync(absPath)) return undefined;
    const absSrc = readFileSync(absPath, 'utf8');
    const parent = absSrc.match(/from\s+'\.\.\/\.\.\/pro\/([A-Za-z0-9]+)\.js'/);
    if (parent === null) return undefined;
    return parent[1];
}

function withParentIds(ids: string[], parentOf: (id: string) => string | undefined): string[] {
    const out: string[] = [];
    const seen = new Set<string>();
    const visit = (id: string): void => {
        if (seen.has(id)) return;
        seen.add(id);
        out.push(id);
        const parent = parentOf(id);
        if (parent !== undefined && parent !== id) visit(parent);
    };
    for (const id of ids) visit(id);
    return out;
}

/** Printed superclass of a pro module: `<Parent>Pro` for pro aliases, otherwise `<Rest>`. */
function proSuperClassName(id: string): string {
    const src = readPro(id);
    const abs = src.match(/from\s+'\.\.\/abstract\/pro\/([A-Za-z0-9]+)\.js'/);
    if (abs !== null) {
        const absSrc = readFileSync(path.join(TS_SRC, 'abstract', 'pro', `${abs[1]}.ts`), 'utf8');
        const parent = absSrc.match(/from\s+'\.\.\/\.\.\/pro\/([A-Za-z0-9]+)\.js'/);
        if (parent !== null) {
            const p = parent[1];
            return p.charAt(0).toUpperCase() + p.slice(1) + 'Pro';
        }
    }
    const restId = proRestId(id);
    return restId.charAt(0).toUpperCase() + restId.slice(1);
}

function proExchangeIds(args: string[]): string[] {
    if (args.includes('--all')) {
        return readdirSync(PRO_SRC)
            .filter((f) => f.endsWith('.ts') && !f.startsWith('.'))
            .map((f) => f.slice(0, -3))
            .filter((id) => PLAIN_ID.test(id))
            .sort();
    }
    return args.filter((a) => PLAIN_ID.test(a));
}

function exchangeIds(args: string[]): string[] {
    if (args.includes('--all')) {
        return readdirSync(TS_SRC)
            .filter((f) => f.endsWith('.ts') && !f.startsWith('.'))
            .map((f) => f.slice(0, -3))
            .filter((id) => PLAIN_ID.test(id) && /from\s+'[^']*abstract\//.test(read(id)))
            .sort();
    }
    return args.filter((a) => PLAIN_ID.test(a));
}

/**
 * Hand-written base overloads scraped off the hand-written runtime files: every
 * `func name(params): Ret` line of `exchange_base.cj`, `precise.cj` and `runtime.cj`. Their
 * Cangjie types override the IR call-site types at printed call sites, because cjc resolves the
 * overload the declaration picks (an IR `number` types int or float per call site, an overload's
 * nullability per TS overload pick — the compiled call must agree with the declaration).
 */
function scrapeBaseSigs(): Map<string, CjBaseSig[]> {
    const table = new Map<string, CjBaseSig[]>();
    // `    public open func name(a: T1, b: T2): Ret {` — the runtime keeps one signature per
    // line. The return runs to the body brace (a tuple return contains commas and spaces).
    const sig = /^[ \t]*(?:public |private )?(?:open |static )*(?:open |static )*func\s+`?([A-Za-z_][A-Za-z0-9_]*)`?\s*\(([^)]*)\)\s*:\s*([^{]+?)\s*\{/gm;
    const files = ['exchange_base.cj', 'precise.cj', 'runtime.cj', ...readdirSync(OUT_DIR).filter((f) => f.startsWith('ws_') && f.endsWith('.cj')).sort()];
    for (const file of files) {
        const source = readFileSync(path.join(OUT_DIR, file), 'utf8');
        for (const m of source.matchAll(sig)) {
            const [, name, rawParams, ret] = m;
            const paramCjs = rawParams === '' ? [] : rawParams.split(',').map((p) => p.slice(p.indexOf(':') + 1).trim());
            if (paramCjs.some((c) => c === '')) continue;
            const list = table.get(name) ?? [];
            list.push({ paramCjs, retCj: ret });
            table.set(name, list);
        }
    }
    return table;
}

export function transpileCangjie(argv: string[]): void {
    const proMode = argv.includes('--pro');
    const restArgs = argv.filter((a) => a !== '--pro');
    const ids = proMode ? proExchangeIds(restArgs) : exchangeIds(restArgs);
    if (ids.length === 0) throw new Error('cangjieTranspiler: no exchanges given (pass ids or --all)');
    mkdirSync(OUT_DIR, { recursive: true });

    const proIds = proMode ? withParentIds(ids, proAliasParentId) : ids;
    const baseRestIds = proMode ? [...new Set([...proIds.map((id) => proRestId(id)), ...proIds])] : ids;
    const restIds = withParentIds(baseRestIds, restAliasParentId);
    const abstracts = [...new Set(restIds.flatMap((id) => abstractChainOf(id)))];
    const wsFiles = readdirSync(path.join(TS_SRC, 'base', 'ws'))
        .filter((f) => f.endsWith('.ts'))
        .map((f) => `./ts/src/base/ws/${f}`);
    const files = [
        ...proIds.map((id) => (proMode ? `./ts/src/pro/${id}.ts` : `./ts/src/${id}.ts`)),
        ...restIds.map((id) => `./ts/src/${id}.ts`),
        ...abstracts.map((name) => `./ts/src/abstract/${name}.ts`),
        ...wsFiles,
        './ts/src/base/Exchange.ts',
    ];
    const ctx = createIRProgram([...new Set(files)], process.cwd());

    // Parameter declarations (defaults included) of every callee outside a printed module: the
    // Cangjie `open` signature carries no defaults, so callers materialise them from this table.
    const paramDefaults = new Map<string, IRParam[]>();
    const baseDir = path.join(TS_SRC, 'base');
    const baseSf = ctx.program.getSourceFile(path.join(baseDir, 'Exchange.ts'));
    if (baseSf === undefined) throw new Error('cangjieTranspiler: base Exchange.ts missing from program');
    const marker = baseSf.text.indexOf(BASE_MARKER);
    addModuleParamDefaults(paramDefaults, lowerSourceFile(baseSf, ctx.checker, { strict: false, minStartPos: marker + BASE_MARKER.length }));
    for (const [key, params] of collectHandwrittenParamDefaults(baseSf, 'BaseExchange', marker)) {
        if (!paramDefaults.has(key)) paramDefaults.set(key, params);
    }
    const walkTs = (dir: string): string[] => readdirSync(dir, { withFileTypes: true }).flatMap((d) => (d.isDirectory() ? walkTs(path.join(dir, d.name)) : d.name.endsWith('.ts') ? [path.join(dir, d.name)] : []));
    for (const abs of walkTs(baseDir).sort()) {
        if (abs === path.join(baseDir, 'Exchange.ts')) continue;
        const sf = ctx.program.getSourceFile(abs);
        if (sf === undefined) continue;
        for (const [key, params] of collectHandwrittenParamDefaults(sf, undefined, Number.MAX_SAFE_INTEGER)) {
            if (!paramDefaults.has(key)) paramDefaults.set(key, params);
        }
    }
    // The abstract API classes: their implicit methods carry the `params = {}` defaults every
    // generated call fills in, and aliases reach the parent's methods through these keys.
    for (const name of abstracts) {
        const sf = ctx.program.getSourceFile(path.join(TS_SRC, 'abstract', `${name}.ts`));
        if (sf === undefined) throw new Error(`cangjieTranspiler: abstract/${name}.ts missing from program`);
        addModuleParamDefaults(paramDefaults, lowerSourceFile(sf, ctx.checker, { strict: true }));
    }
    // Lower every module first: pro modules call inherited REST exchange methods whose omitted
    // arguments still need their defaults in the printer's table. Alias parents are in the
    // closure too (`restIds` includes them) so scoped transpiles are self-contained.
    const restLoop = restIds;
    const restMods = new Map<string, IRModule>();
    for (const id of restLoop) {
        const sf = ctx.program.getSourceFile(path.join(TS_SRC, `${id}.ts`));
        if (sf === undefined) throw new Error(`cangjieTranspiler: ${id}.ts missing from program`);
        const mod = lowerSourceFile(sf, ctx.checker, { strict: true });
        restMods.set(id, mod);
        addModuleParamDefaults(paramDefaults, mod);
    }
    const proMods = new Map<string, IRModule>();
    if (proMode) {
        for (const id of proIds) {
            const sf = ctx.program.getSourceFile(path.join(PRO_SRC, `${id}.ts`));
            if (sf === undefined) throw new Error(`cangjieTranspiler: pro/${id}.ts missing from program`);
            const mod = lowerSourceFile(sf, ctx.checker, { strict: true });
            proMods.set(id, mod);
            addModuleParamDefaults(paramDefaults, mod);
        }
    }
    const printer = new CangjiePrinter(paramDefaults, scrapeBaseSigs());

    let lines = 0;
    for (const id of restLoop) {
        const mod = restMods.get(id)!;
        const code = printer.printModule(mod);
        writeFileSync(path.join(OUT_DIR, `${id}.cj`), code);
        lines += code.split('\n').length;
    }
    if (proMode) {
        for (const id of proIds) {
            const mod = proMods.get(id)!;
            const name = id.charAt(0).toUpperCase() + id.slice(1);
            // A pro module's class is the REST class plus the watch* layer: printed as
            // `<Rest>Pro <: <Rest>` so both share one package without colliding on the name.
            const code = printer.printModule(mod, { className: `${name}Pro`, superClassName: proSuperClassName(id), parentModule: restMods.get(id) });
            writeFileSync(path.join(OUT_DIR, `${id}_pro.cj`), code);
            lines += code.split('\n').length;
        }
    }
    for (const name of abstracts) {
        const sf = ctx.program.getSourceFile(path.join(TS_SRC, 'abstract', `${name}.ts`));
        if (sf === undefined) throw new Error(`cangjieTranspiler: abstract/${name}.ts missing from program`);
        const mod = lowerSourceFile(sf, ctx.checker, { strict: true });
        // The abstract module's class is named `Exchange`; printed it becomes `<Name>Api <: Exchange`.
        const code = printer.printModule(mod, { className: `${name}Api`, superClassName: 'Exchange' });
        writeFileSync(path.join(OUT_DIR, `${name}_api.cj`), code);
        lines += code.split('\n').length;
    }
    console.log(`cangjie: ${ids.length} exchanges + ${abstracts.length} api classes -> ${lines} lines in cangjie/src`);
}

if (isMainEntry(import.meta.url)) {
    transpileCangjie(process.argv.slice(2));
}
