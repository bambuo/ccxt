// Cangjie statement printer: exhaustive switch over IRStmt.
// JS constructs without a Cangjie counterpart are lowered here: `switch` becomes an else-if chain
// (wrapped in a one-shot loop when a case breaks out of a nested block) and a C-style `for`
// becomes a `while` whose update also runs before `continue`.

import { assertNever, type IRExpr, type IRStmt, type IRType } from '../../types.js';
import type { CangjiePrintContext } from './context.js';
import {
    asDict,
    asString,
    coerce,
    condExpr,
    floatOperand,
    listCjOf,
    listTarget,
    printExpr,
    rangeBounds,
    spreadDictParts,
    spreadListParts,
    tupleElementsCj,
    type ExprResult,
} from './expr.js';
import { CANGJIE_RUNTIME as RT, cjIdent, cjStringLit, cjType, isOptionCj, listElemCj } from './types.js';

const INT: IRType = { kind: 'int' };
const BOOL: IRType = { kind: 'bool' };
const EXCEPTION: IRType = { kind: 'class', name: 'Exception' };
const ANY = 'Any';
const COMPOUND_OPS = { numAdd: '+', sub: '-', mul: '*', div: '/', mod: '%' } as const;

/** Expressions kept only for their effect: as statements just their lifted lines remain. */
const EFFECT_ONLY = new Set(['arrPush', 'arrPop', 'arrShift', 'arrReverse', 'dictSet', 'arrSet', 'propSet', 'dictDelete']);

function indentAll(prefix: string, lines: readonly string[]): string[] {
    return lines.map((line) => `${prefix}${line}`);
}

export function commentLines(ctx: CangjiePrintContext, comments: { leading?: Array<{ text: string }> } | undefined, level: number): string[] {
    const ind = ctx.ind(level);
    const out: string[] = [];
    for (const c of comments?.leading ?? []) {
        // Comment text is the raw source: re-indent every continuation line.
        c.text.split('\n').forEach((line, i) => {
            out.push(`${ind}${i === 0 ? line.trimStart() : line.trim()}`.trimEnd());
        });
    }
    return out;
}

/** Print a statement list at `level`; every statement may lift preludes ahead of itself. */
export function printStmtList(ctx: CangjiePrintContext, stmts: readonly IRStmt[], level: number): string[] {
    const out: string[] = [];
    for (const stmt of stmts) out.push(...printStmt(ctx, stmt, level));
    return out;
}

/** A statement, preceded by whatever its expressions lifted out of themselves. */
export function printStmt(ctx: CangjiePrintContext, stmt: IRStmt, level: number): string[] {
    const ind = ctx.ind(level);
    const out = commentLines(ctx, stmt.comments, level);
    ctx.pushPreludeFrame();
    const lines = printStmtInner(ctx, stmt, level);
    const prelude = ctx.popPreludeFrame();
    out.push(...indentAll(ind, prelude), ...lines);
    return out;
}

/** True when control cannot fall past `stmts` (used to decide on an implicit trailing return). */
export function definitelyExits(stmts: readonly IRStmt[]): boolean {
    const last = stmts[stmts.length - 1];
    if (last === undefined) return false;
    switch (last.kind) {
    case 'returnStmt':
    case 'throwStmt':
    case 'breakStmt':
    case 'continueStmt':
        return true;
    case 'ifStmt':
        return last.elseBody !== undefined && definitelyExits(last.thenBody) && definitelyExits(last.elseBody);
    case 'blockStmt':
        return definitelyExits(last.body);
    case 'tryStmt':
        return definitelyExits(last.tryBody);
    default:
        return false;
    }
}

/** What a function returns when its body ends without a `return` (JS would yield `undefined`). */
export function fallthroughReturn(cj: string): string {
    if (cj === 'Unit') return 'return';
    if (isOptionCj(cj)) return 'return None';
    if (cj === ANY) return `return ${RT.nullValue}`;
    if (cj === 'String') return 'return ""';
    if (cj === 'Int64') return 'return 0';
    if (cj === 'Float64') return 'return 0.0';
    if (cj === 'Bool') return 'return false';
    if (cj === RT.dictType || cj.startsWith('ArrayList<')) return `return ${cj}()`;
    // `Exception(message)` is the one constructor std guarantees for every target type.
    return `throw Exception("fell through without a return")`;
}

// ---------------------------------------------------------------------------
// Declaration helpers
// ---------------------------------------------------------------------------

/** `undefined` stored into a slot: `NULL` inside Any, `None` in an Option. */
function nullValueFor(cj: string): string {
    return cj === ANY ? RT.nullValue : 'None';
}

function declare(ctx: CangjiePrintContext, ind: string, target: { name: string; type: IRType }, r: ExprResult, varKeyword = 'let'): string {
    const declCj = cjType(target.type);
    const binding = ctx.declareVar(target.name, target.type);
    const value = r.isNullLiteral ? nullValueFor(declCj, r.explicitNull === true) : coerce(ctx, r, declCj);
    return `${ind}${varKeyword} ${binding.cjName}: ${declCj} = ${value}`;
}

/** `let`/`var`: only a local that is reassigned somewhere needs to be mutable. */
function declKeyword(ctx: CangjiePrintContext, stmt: Extract<IRStmt, { kind: 'varDecl' }>): string {
    return stmt.isConst && !ctx.isReassignedLocal(stmt.name) ? 'let' : 'var';
}

function declareLoopVar(ctx: CangjiePrintContext, name: string, type: IRType = INT): string {
    return ctx.declareVar(name, type).cjName;
}

// ---------------------------------------------------------------------------
// Assignment targets
// ---------------------------------------------------------------------------

type Place =
    | { place: string; cj: string }
    /** A dictionary entry: `src` is the container expression, `key` the printed key. */
    | { dictSet: { src: string; key: string } }
    | { propSet: { obj: string; prop: string; cj: string } };

function placeOf(ctx: CangjiePrintContext, target: IRExpr): Place {
    switch (target.kind) {
    case 'varRef': {
        const binding = ctx.lookupVar(target.name);
        if (binding !== undefined) return { place: binding.cjName, cj: binding.declCj };
        return { place: cjIdent(target.name), cj: cjType(target.type) };
    }
    case 'propGet': {
        const cj = cjType(target.type);
        if (target.target.kind === 'thisRef') return { place: `this.${cjIdent(target.prop)}`, cj };
        // `.key` on a dict is the same entry as `['key']`.
        if (isDictLike(target.target.type)) return { dictSet: { src: asDict(ctx, target.target), key: cjStringLit(target.prop) } };
        const owner = printExpr(ctx, target.target);
        if (owner.cjType === ANY) return { propSet: { obj: owner.code, prop: target.prop, cj } };
        const place = `${owner.atomic ? owner.code : `(${owner.code})`}.${cjIdent(target.prop)}`;
        // Cangjie runtime class fields with concrete types (`Precise.decimals` is Float64).
        if (owner.cjType === 'Precise' && target.prop === 'decimals') {
            return { place, cj: 'Float64' };
        }
        return { place, cj };
    }
    case 'dictGet':
        return { dictSet: { src: asDict(ctx, target.target), key: asString(ctx, target.key) } };
    case 'arrGet': {
        const { src, elemCj } = listTarget(ctx, target);
        return { place: `${src}[${index(ctx, target.index)}]`, cj: elemCj };
    }
    case 'paren':
    case 'cast':
        return placeOf(ctx, target.expr);
    default:
        throw new Error(`CangjiePrinter: unsupported assignment target '${target.kind}'`);
    }
}

function isDictLike(t: IRType): boolean {
    return t.kind === 'dict' || t.kind === 'struct';
}

/** A receiver spelled as a plain name (`d`, `this.request`) is safe to evaluate twice. */
const SIMPLE_RECEIVER = /^[A-Za-z_`][A-Za-z0-9_.`]*$/;

/**
 * The container of a dictionary entry for a read-modify-write: both halves must see one object, so
 * a receiver with side effects is hoisted into a temporary first.
 */
function dictReceiver(ctx: CangjiePrintContext, src: string): string {
    if (SIMPLE_RECEIVER.test(src)) return src;
    if (!ctx.canLiftStatements) {
        throw new Error('CangjiePrinter: compound assignment into a computed dictionary is not allowed in this expression position');
    }
    const temp = ctx.freshTemp('__d');
    ctx.emitPrelude(`let ${temp} = ${src}`);
    return temp;
}

function index(ctx: CangjiePrintContext, e: IRExpr): string {
    const r = printExpr(ctx, e);
    return r.cjType === 'Int64' ? r.code : `${RT.toInt}(${r.code})`;
}

function valueFor(ctx: CangjiePrintContext, value: IRExpr, targetCj: string): string {
    const r = printExpr(ctx, value);
    return r.isNullLiteral ? (targetCj === ANY ? nullValueFor(ANY, r.explicitNull === true) : 'None') : coerce(ctx, r, targetCj);
}

function store(ctx: CangjiePrintContext, target: IRExpr, value: IRExpr): string {
    const p = placeOf(ctx, target);
    if ('dictSet' in p) return `${p.dictSet.src}.${RT.dict.set}(${p.dictSet.key}, ${valueFor(ctx, value, ANY)})`;
    if ('place' in p) return `${p.place} = ${valueFor(ctx, value, p.cj)}`;
    return `${RT.setProp}(${p.propSet.obj}, ${cjStringLit(p.propSet.prop)}, ${valueFor(ctx, value, p.propSet.cj)})`;
}

/** `d[k] OP= v`: a dictionary has no assignable subscript, so the read and the write are two calls. */
function dictCompound(ctx: CangjiePrintContext, entry: { src: string; key: string }, op: 'numAdd' | 'strConcat' | 'sub' | 'mul' | 'div' | 'mod', value: IRExpr): string {
    const src = dictReceiver(ctx, entry.src);
    const read = { code: `${src}.${RT.dict.get}(${entry.key})`, cjType: ANY, atomic: true };
    const r = printExpr(ctx, value);
    const v = r.isNullLiteral ? RT.nullValue : coerce(ctx, r, ANY);
    const combined = op === 'strConcat'
        ? `${coerce(ctx, read, 'String')} + ${coerce(ctx, r, 'String')}`
        : op === 'numAdd' ? `${RT.jsAdd}(${read.code}, ${v})` : `${RT.num}(${read.code}) ${COMPOUND_OPS[op]} ${RT.num}(${v})`;
    return `${src}.${RT.dict.set}(${entry.key}, ${combined})`;
}

function compoundStore(ctx: CangjiePrintContext, target: IRExpr, op: 'numAdd' | 'strConcat' | 'sub' | 'mul' | 'div' | 'mod', value: IRExpr): string {
    const p = placeOf(ctx, target);
    if ('dictSet' in p) return dictCompound(ctx, p.dictSet, op, value);
    if (!('place' in p)) {
        throw new Error('CangjiePrinter: compound assignment through an Any-typed property is not supported');
    }
    const r = printExpr(ctx, value);
    const place = p.place;
    if (op === 'strConcat') {
        // `s += x` on a nullable string: the left operand must be a plain String too.
        const lhs = p.cj === 'String' ? place : coerce(ctx, { code: place, cjType: p.cj, atomic: true }, 'String');
        return `${place} = ${lhs} + ${coerce(ctx, r, 'String')}`;
    }
    const sym = COMPOUND_OPS[op];
    const placeIsInt = p.cj === 'Int64';
    const valueIsInt = r.intLit !== undefined || r.cjType === 'Int64';
    if (placeIsInt && valueIsInt) {
        // int op= int stays an int, except `/` which is floating-point division in JS.
        return op === 'div' ? `${place} = Float64(${place}) / ${floatOperand(r)}` : `${place} ${sym}= ${r.code}`;
    }
    if (p.cj === 'Float64') {
        // Integer literals follow the target's domain: `total += 1` prints `total += 1.0`.
        return `${place} ${sym}= ${floatOperand(r)}`;
    }
    if (placeIsInt) {
        // The target is lower-typed int but receives a float write: widen through the runtime.
        const v = floatOperand(r);
        return op === 'div' ? `${place} = ${RT.toInt}(Float64(${place}) / ${v})` : `${place} = ${RT.toInt}(Float64(${place}) ${sym} ${v})`;
    }
    if (p.cj === ANY) {
        const v = r.isNullLiteral ? RT.nullValue : r.code;
        return op === 'numAdd' ? `${place} = ${RT.jsAdd}(${place}, ${v})` : `${place} = ${RT.num}(${place}) ${sym} ${RT.num}(${v})`;
    }
    throw new Error(`CangjiePrinter: compound assignment into a '${p.cj}' is not supported`);
}

// ---------------------------------------------------------------------------
// Loops
// ---------------------------------------------------------------------------

/** Body of a loop: own scope, and `fixup` runs before any `continue` inside it. */
function loopBody(ctx: CangjiePrintContext, body: readonly IRStmt[], level: number, out: string[], fixup: string | null): void {
    ctx.pushContinueFixup(fixup);
    out.push(...printStmtList(ctx, body, level + 1));
    ctx.popContinueFixup();
}

/** The update clause of a lowered C-style `for`; exchange sources only ever use `i++`/`i--`. */
function updateStmt(ctx: CangjiePrintContext, e: IRExpr): string {
    if (e.kind === 'update') {
        const t = printExpr(ctx, e.operand);
        return `${t.code} ${e.op === 'inc' ? '+=' : '-='} ${t.cjType === 'Float64' ? '1.0' : '1'}`;
    }
    throw new Error(`CangjiePrinter: unsupported C-style for update (kind '${e.kind}')`);
}

/** `break` statements owned by a switch case but nested inside an `if`/`try`/block of it. */
function hasNestedBreak(stmts: readonly IRStmt[]): boolean {
    const top = stmts.length > 0 && stmts[stmts.length - 1].kind === 'breakStmt' ? stmts.slice(0, -1) : stmts;
    for (const s of top) {
        switch (s.kind) {
        case 'breakStmt':
            return true;
        case 'ifStmt':
            if (hasNestedBreak(s.thenBody) || (s.elseBody !== undefined && hasNestedBreak(s.elseBody))) return true;
            break;
        case 'blockStmt':
            if (hasNestedBreak(s.body)) return true;
            break;
        case 'tryStmt':
            if (hasNestedBreak(s.tryBody) || (s.catchBody !== undefined && hasNestedBreak(s.catchBody))) return true;
            break;
        default:
            // Nested loops and switches own their own breaks.
            break;
        }
    }
    return false;
}

/** `switch` -> else-if chain over the discriminant; fall-through labels share one branch. */
function switchChain(ctx: CangjiePrintContext, s: Extract<IRStmt, { kind: 'switchStmt' }>, level: number): string[] {
    const ind = ctx.ind(level);
    // Evaluate the discriminant once so case tests compare against the same value.
    let subject: IRExpr = s.discr;
    if (s.discr.kind !== 'varRef' && s.discr.kind !== 'propGet') {
        const temp = ctx.freshTemp('__s');
        const discr = printExpr(ctx, s.discr);
        ctx.emitPrelude(`let ${temp} = ${discr.code}`);
        ctx.declareVar(temp, s.discr.type);
        subject = { kind: 'varRef', name: temp, type: s.discr.type };
    }
    const groups: Array<{ tests: IRExpr[]; body: IRStmt[] }> = [];
    let tests: IRExpr[] = [];
    let body: IRStmt[] = [];
    for (const c of s.cases) {
        if (c.test !== undefined) tests.push(c.test);
        const terminated = c.body.length > 0 && c.body[c.body.length - 1].kind === 'breakStmt';
        body.push(...(terminated ? c.body.slice(0, -1) : c.body));
        if (terminated) {
            groups.push({ tests, body });
            tests = [];
            body = [];
        }
    }
    if (tests.length > 0 || body.length > 0) groups.push({ tests, body });

    const test = (t: IRExpr): string => condExpr(ctx, { kind: 'compare', op: 'eq', left: subject, right: t, leftType: s.discr.type, rightType: t.type, type: BOOL }).code;
    const out: string[] = [];
    const chainLevel = s.cases.some((c) => hasNestedBreak(c.body)) ? level + 1 : level;
    const chainInd = ctx.ind(chainLevel);
    groups.forEach((g, i) => {
        if (i === 0) out.push(`${chainInd}if (${g.tests.map(test).join(' || ')}) {`);
        else if (g.tests.length === 0) out.push(`${chainInd}} else {`);
        else out.push(`${chainInd}} else if (${g.tests.map(test).join(' || ')}) {`);
        ctx.pushScope();
        out.push(...printStmtList(ctx, g.body, chainLevel + 1));
        ctx.popScope();
    });
    out.push(`${chainInd}}`);
    // A case that breaks out of a nested block needs a loop to break out of.
    if (chainLevel !== level) {
        out.unshift(`${ind}while (true) {`);
        out.push(`${ctx.ind(level + 1)}break`, `${ind}}`);
    }
    return out;
}

// ---------------------------------------------------------------------------
// Main switch
// ---------------------------------------------------------------------------

function printStmtInner(ctx: CangjiePrintContext, stmt: IRStmt, level: number): string[] {
    const ind = ctx.ind(level);
    switch (stmt.kind) {
    case 'varDecl': {
        const declared = ctx.resolveVarType(stmt.name, stmt.varType);
        const declCj = cjType(declared);
        const keyword = declKeyword(ctx, stmt);
        if (stmt.init === undefined) {
            const name = ctx.declareVar(stmt.name, declared).cjName;
            return [`${ind}${keyword} ${name}: ${declCj}`];
        }
        const init = stmt.init;
        if (init.kind === 'dictLit' && init.entries.some((x) => x.spread)) {
            // A spread initialiser keeps the declared variable as its own accumulator.
            const name = cjIdent(stmt.name);
            ctx.declareVar(stmt.name, declared);
            const parts = spreadDictParts(ctx, init, name);
            return [`${ind}${keyword} ${name}: ${declCj} = ${parts.seed}`, ...parts.after.map((line) => `${ind}${line}`)];
        }
        if (init.kind === 'arrayLit' && init.elements.some((x) => x.spread)) {
            const first = init.elements[0];
            if (!(first.spread && !init.elements.slice(1).some((x) => x.spread))) {
                const name = cjIdent(stmt.name);
                ctx.declareVar(stmt.name, declared);
                const elemIr = declared.kind === 'array' ? declared.elem : { kind: 'any' } as IRType;
                const elemCj = cjType(elemIr);
                const parts = spreadListParts(ctx, init, name, declCj, elemIr, elemCj);
                return [`${ind}${keyword} ${name}: ${declCj} = ${parts.seed}`, ...parts.after.map((line) => `${ind}${line}`)];
            }
        }
        const r = printExpr(ctx, init, stmt.varType);
        // `await Promise.all` over a mistyped promise array (`Promise<Dict>[]` holding `Dict[]`,
        // which TS lets slide) stays in the dynamic world: mapping `AsDict` over the results
        // would throw when the resolved elements are arrays. Keep the printed `ArrayList<Any>`.
        if (init.kind === 'awaitExpr' && r.cjType === `ArrayList<${ANY}>` && declCj !== r.cjType && declCj.startsWith('ArrayList<')) {
            const binding = ctx.declareVarCj(stmt.name, r.cjType);
            return [`${ind}${keyword} ${binding.cjName}: ${r.cjType} = ${r.code}`];
        }
        const forcedBigString = init.kind === 'methodCall'
            && (init.method === 'convertToBigInt' || init.method === 'modPow') && r.cjType === 'String';
        const effectiveDeclCj = forcedBigString ? 'String' : declCj;
        const binding = ctx.declareVar(stmt.name, declared, forcedBigString ? 'String' : undefined);
        if (forcedBigString) ctx.markForcedCjType(stmt.name, 'String');
        const value = r.isNullLiteral ? (isOptionCj(effectiveDeclCj) ? 'None' : RT.nullValue) : coerce(ctx, r, effectiveDeclCj);
        const declLine = `${ind}${keyword} ${binding.cjName}: ${effectiveDeclCj} = ${value}`;
        // The generated exchange classes keep describe() lazy (open constructors cannot call
        // instance methods). TS base tests construct `new ccxt.Exchange(...)` and immediately read
        // described fields, which the TS constructor has already folded: call ensureDescribed()
        // right after construction in classless (test) modules.
        if (ctx.mod.classes.length === 0 && init.kind === 'newExpr'
            && (init.className === 'Exchange' || init.className === 'ccxt.Exchange'
                || init.className === 'PredictionExchange' || init.className === 'ccxt.PredictionExchange'
                || init.restExchangeId !== undefined)) {
            return [declLine, `${ind}${binding.cjName}.ensureDescribed()`];
        }
        return [declLine];
    }

    case 'arrayDestructure': {
        const targets = stmt.targets;
        const init = stmt.init;
        const bind = (target: { name: string; type: IRType } | null, r: ExprResult): string[] => {
            if (target === null) return [];
            if (ctx.lookupVar(target.name) !== undefined) {
                const binding = ctx.lookupVar(target.name)!;
                return [`${ind}${binding.cjName} = ${coerce(ctx, r, binding.declCj)}`];
            }
            return [declare(ctx, ind, target, r)];
        };
        // A literal of plain elements binds each element directly.
        if (init.kind === 'arrayLit' && !init.elements.some((x) => x.spread)) {
            return targets.flatMap((target, i) => bind(target, printExpr(ctx, init.elements[i].expr, target?.type)));
        }
        const source = printExpr(ctx, init);
        if (init.type.kind === 'tuple') {
            // The printed expression's Cangjie type wins: the call resolves the hand-written
            // overload cjc sees, which may differ from the TS-level tuple type.
            const actualElems = tupleElementsCj(source.cjType);
            const tsTuple = init.kind === 'methodCall' && init.calleeSig?.returnType.kind === 'tuple'
                ? init.calleeSig.returnType
                : init.type;
            const tsElems = tsTuple.kind === 'tuple' ? tupleElementsCj(cjType(tsTuple)) : undefined;
            const elems = actualElems !== undefined && actualElems.length >= targets.length
                ? actualElems
                : (tsElems ?? targets.map((t) => t === null ? ANY : cjType(t.type)));
            if (actualElems === undefined || targets.length === 1) {
                // Not a Cangjie tuple at runtime (e.g. `await Promise.all` lowers to a list), or a
                // one-element pattern Cangjie rejects: bind the container and index per slot.
                const temp = ctx.freshTemp('__d');
                const out = [`${ind}let ${temp} = ${source.code}`];
                const containerElem = actualElems !== undefined
                    ? actualElems[0]
                    : (listElemCj(source.cjType) ?? ANY);
                targets.forEach((t, i) => {
                    if (t === null) { return }
                    const elemCj = elems[i] ?? ANY;
                    const r: ExprResult = source.cjType === ANY
                        ? { code: `${RT.asArr}(${temp}).jsGet(${i})`, cjType: ANY, atomic: true }
                        : { code: `${temp}[${i}]`, cjType: containerElem, atomic: true };
                    const existing = ctx.lookupVar(t.name);
                    if (existing !== undefined) {
                        out.push(`${ind}${existing.cjName} = ${coerce(ctx, r, existing.declCj)}`);
                    } else {
                        const binding = ctx.declareVarCj(t.name, elemCj);
                        out.push(`${ind}let ${binding.cjName}: ${elemCj} = ${coerce(ctx, r, elemCj)}`);
                    }
                });
                return out;
            }
            if (targets.every((t) => t === null || ctx.lookupVar(t.name) !== undefined)) {
                // Destructuring *assignment* (the slots were pre-declared — TS `let x; let y;
                // [x, y] = f()`): a second `let` would redefine them. Cangjie tuples are
                // invariant, so an annotated temp tuple could not accept the call's return
                // without guessing the overload — bind the whole tuple unannotated and store
                // per slot through index access instead.
                const whole = ctx.freshTemp('__d');
                const out = [`${ind}let ${whole} = ${source.code}`];
                targets.forEach((t, i) => {
                    if (t === null) { return }
                    const binding = ctx.lookupVar(t.name)!;
                    out.push(`${ind}${binding.cjName} = ${coerce(ctx, { code: `${whole}[${i}]`, cjType: elems[i], atomic: true }, binding.declCj)}`);
                });
                return out;
            }
            // The declared type of each slot is the *tuple element* type, not the (possibly
            // null-guard-narrowed) target type: the printed `let (a, b) = ...` has no annotation,
            // so the slot infers the callee's tuple type — a narrowed later read then unwraps
            // through `getOrThrow` in the var-read coercion instead of compiling a bare access.
            const names = targets.map((t, i) => t === null ? '_' : ctx.declareVarCj(t.name, elems[i] ?? cjType(t.type)).cjName);
            return [`${ind}let (${names.join(', ')}) = ${source.code}`];
        }
        const temp = ctx.freshTemp('__t');
        const listCj = listCjOf(init.type) === ANY ? `ArrayList<${ANY}>` : listCjOf(init.type);
        const elemCj = listElemCj(listCj) ?? ANY;
        const src = coerce(ctx, source, listCj);
        return [
            `${ind}let ${temp} = ${src}`,
            ...targets.flatMap((target, i) => bind(target, { code: elemCj === ANY ? `${temp}.jsGet(${i})` : `${temp}[${i}]`, cjType: elemCj, atomic: true })),
        ];
    }

    case 'objectDestructure': {
        const source = asDict(ctx, stmt.init);
        return stmt.targets.map((target) => declare(ctx, ind, target, { code: `${source}.jsGet(${cjStringLit(target.key)})`, cjType: ANY, atomic: true }));
    }

    case 'assign':
        return [`${ind}${store(ctx, stmt.target, stmt.value)}`];

    case 'compoundAssign':
        return [`${ind}${compoundStore(ctx, stmt.target, stmt.op, stmt.value)}`];

    case 'exprStmt': {
        const expr = stmt.expr;
        if (expr.kind === 'update') {
            return [`${ind}${updateStmt(ctx, expr)}`];
        }
        const r = printExpr(ctx, expr);
        return EFFECT_ONLY.has(expr.kind) ? [] : [`${ind}${r.code}`];
    }

    case 'returnStmt': {
        if (stmt.value === undefined) return [`${ind}return`];
        const target = ctx.current?.cjReturnType ?? ANY;
        // The declared return type reaches the expression as a hint (a tuple slot wants a tuple).
        const r = printExpr(ctx, stmt.value, ctx.current?.returnType);
        if (r.isNullLiteral && (target === 'Unit' || target === 'Nothing')) {
            return [`${ind}return`];
        }
        // Inside a core, returning a promise means returning its awaited value — the awaited
        // value still coerces to the declared return type (`Any` -> `ArrayList<...>` etc.).
        if (r.cjType.startsWith('Future<') && !target.startsWith('Future<')) {
            const unwrapped: ExprResult = { code: `${r.atomic ? r.code : `(${r.code})`}.get()`, cjType: r.cjType.slice('Future<'.length, -1), atomic: true };
            return [`${ind}return ${unwrapped.isNullLiteral === true ? (target === ANY ? RT.nullValue : 'None') : coerce(ctx, unwrapped, target)}`];
        }
        return [`${ind}return ${r.isNullLiteral ? (target === ANY ? RT.nullValue : 'None') : coerce(ctx, r, target)}`];
    }

    case 'throwStmt':
        return [`${ind}throw ${printExpr(ctx, stmt.expr).code}`];

    case 'ifStmt': {
        const out = [`${ind}if (${condExpr(ctx, stmt.cond).code}) {`];
        ctx.pushScope();
        out.push(...printStmtList(ctx, stmt.thenBody, level + 1));
        ctx.popScope();
        let elseBody = stmt.elseBody;
        // Collapse `else { if (...) ... }` ladders into `else if`.
        while (elseBody !== undefined && elseBody.length === 1 && elseBody[0].kind === 'ifStmt' && elseBody[0].comments?.leading === undefined) {
            const nested = elseBody[0];
            out.push(`${ind}} else if (${condExpr(ctx, nested.cond).code}) {`);
            ctx.pushScope();
            out.push(...printStmtList(ctx, nested.thenBody, level + 1));
            ctx.popScope();
            elseBody = nested.elseBody;
        }
        if (elseBody !== undefined) {
            out.push(`${ind}} else {`);
            ctx.pushScope();
            out.push(...printStmtList(ctx, elseBody, level + 1));
            ctx.popScope();
        }
        out.push(`${ind}}`);
        return out;
    }

    case 'forRange': {
        const [start, end, step] = rangeBounds(ctx, stmt.start, stmt.end, stmt.step);
        const unitStep = stmt.direction === 'up' && stmt.step.kind === 'intLit' && stmt.step.value === 1;
        const stepSuffix = unitStep ? '' : ` : ${stmt.direction === 'down' ? '-' : ''}${step}`;
        const range = `${start}${stmt.inclusive ? '..=' : '..'}${end}${stepSuffix}`;
        ctx.pushScope();
        const out = [`${ind}for (${declareLoopVar(ctx, stmt.varName)} in ${range}) {`];
        loopBody(ctx, stmt.body, level, out, null);
        ctx.popScope();
        out.push(`${ind}}`);
        return out;
    }

    case 'forOf': {
        const iterable = printExpr(ctx, stmt.iterable);
        const source = iterable.cjType.startsWith('ArrayList<') ? iterable.code : coerce(ctx, iterable, `ArrayList<${ANY}>`);
        ctx.pushScope();
        const out = [`${ind}for (${declareLoopVar(ctx, stmt.varName, stmt.varType)} in ${source}) {`];
        loopBody(ctx, stmt.body, level, out, null);
        ctx.popScope();
        out.push(`${ind}}`);
        return out;
    }

    case 'forIn': {
        ctx.pushScope();
        const out = [`${ind}for (${declareLoopVar(ctx, stmt.varName)} in ${asDict(ctx, stmt.object)}.keys()) {`];
        loopBody(ctx, stmt.body, level, out, null);
        ctx.popScope();
        out.push(`${ind}}`);
        return out;
    }

    case 'forLoop': {
        // C-style `for`: the update clause must also run before `continue`.
        ctx.pushScope();
        const out: string[] = [];
        if (stmt.init !== undefined) out.push(...printStmt(ctx, stmt.init, level));
        out.push(`${ind}while (${stmt.cond === undefined ? 'true' : condExpr(ctx, stmt.cond).code}) {`);
        const update = stmt.update === undefined ? null : updateStmt(ctx, stmt.update);
        loopBody(ctx, stmt.body, level, out, update);
        if (update !== null) out.push(`${ctx.ind(level + 1)}${update}`);
        out.push(`${ind}}`);
        ctx.popScope();
        return out;
    }

    case 'whileStmt': {
        const out = [`${ind}while (${condExpr(ctx, stmt.cond).code}) {`];
        loopBody(ctx, stmt.body, level, out, null);
        out.push(`${ind}}`);
        return out;
    }

    case 'switchStmt':
        return switchChain(ctx, stmt, level);

    case 'tryStmt': {
        const out = [`${ind}try {`];
        ctx.pushScope();
        out.push(...printStmtList(ctx, stmt.tryBody, level + 1));
        ctx.popScope();
        if (stmt.catchBody !== undefined) {
            ctx.pushScope();
            const name = stmt.catchVar === undefined ? '_' : ctx.declareVar(stmt.catchVar, EXCEPTION).cjName;
            out.push(`${ind}} catch (${name}: Exception) {`);
            out.push(...printStmtList(ctx, stmt.catchBody, level + 1));
            ctx.popScope();
        }
        if (stmt.finallyBody !== undefined) {
            out.push(`${ind}} finally {`);
            out.push(...printStmtList(ctx, stmt.finallyBody, level + 1));
        }
        out.push(`${ind}}`);
        return out;
    }

    case 'breakStmt':
        return [`${ind}break`];

    case 'continueStmt': {
        const fixup = ctx.currentContinueFixup();
        return fixup === null ? [`${ind}continue`] : [`${ind}${fixup}`, `${ind}continue`];
    }

    case 'blockStmt': {
        const out = [`${ind}{`];
        ctx.pushScope();
        out.push(...printStmtList(ctx, stmt.body, level + 1));
        ctx.popScope();
        out.push(`${ind}}`);
        return out;
    }

    case 'commentStmt':
        // The comment text is attached to this statement and was already emitted by `printStmt`.
        return [];

    default:
        return assertNever(stmt, 'CangjiePrinter.printStmt');
    }
}
