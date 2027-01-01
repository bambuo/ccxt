// Cangjie expression printer: exhaustive switch over IRExpr.
// Every bridge between the JS dynamic world (`Any`) and Cangjie's static types is made explicit
// here — nothing is left to the target compiler's implicit conversions (Cangjie has none).

import { assertNever, isDictIRType, unwrapNullable, type IRCompareOp, type IRCalleeParamInfo, type IRExpr, type IRResolvedSig, type IRType } from '../../types.js';
import type { CangjiePrintContext, CjBaseSig } from './context.js';
import { printStmtList } from './stmt.js';
import { CANGJIE_RUNTIME as RT, capitalizeCj, cjIdent, cjStringLit, cjType, escapeCjString, isOptionCj, listElemCj } from './types.js';

export interface ExprResult {
    code: string;
    /** Cangjie type this expression actually has (may differ from `cjType(e.type)` after an Any bridge). */
    cjType: string;
    /** Carries its own parentheses or needs none: safe as a member-access base. */
    atomic?: boolean;
    /** Binding strength of the top-level operator (see PREC); absent means atomic. */
    prec?: number;
    /** A bare `undefined`/`null`: rendered per target (`None` for an Option, `NULL` inside Any). */
    isNullLiteral?: boolean;
    /** The source literal was JSON `null` (kept distinct from `undefined` when serialized). */
    explicitNull?: boolean;
    /** An integer literal and its value: Cangjie never converts one to Float64 implicitly. */
    intLit?: { value: number; raw?: string };
    /** A constant integer expression: Cangjie picks the smallest literal type for it in `Any`. */
    intConst?: boolean;
}

const ANY = 'Any';
const FUTURE_PREFIX = 'Future<';
const CMP: Record<IRCompareOp, string> = { eq: '==', neq: '!=', lt: '<', lte: '<=', gt: '>', gte: '>=' };
const ARITH: Record<string, string> = {
    sub: '-', mul: '*', div: '/', mod: '%', bitAnd: '&', bitOr: '|', bitXor: '^', shl: '<<', shr: '>>',
};
/** Cangjie binding strengths, loosest first. */
const PREC = { if: 0, coalesce: 1, or: 2, and: 3, cmp: 4, add: 5, mul: 6, unary: 7, atom: 100 } as const;
const ARITH_PREC: Record<string, number> = { '+': PREC.add, '-': PREC.add, '*': PREC.mul, '/': PREC.mul, '%': PREC.mul };
const BITWISE = new Set(['bitAnd', 'bitOr', 'bitXor', 'bitNot', 'shl', 'shr', 'ushr']);
/** Member-access / index / call chains and literals bind tighter than every operator. */
const TIGHT = /^[`A-Za-z0-9_.\]\)"']+$/;
/** Methods of `Option` itself: a receiver stays wrapped for these and is unwrapped for all else. */
const OPTION_METHODS = new Set(['isSome', 'isNone', 'getOrThrow', 'getOrElse', 'map', 'orElse']);

/**
 * Digest factory names that travel as values (`this.hmac (q, k, sha256)`): the value position
 * maps onto the runtime's `*Algo` id constant. `ed25519` / `secp256k1` need no entry — the
 * runtime already spells those constants the same as the function names.
 */
const CRYPTO_ALGO_CONSTS: Record<string, string> = {
    md5: 'md5Algo',
    sha1: 'sha1Algo',
    sha224: 'sha224Algo',
    sha256: 'sha256Algo',
    sha384: 'sha384Algo',
    sha512: 'sha512Algo',
    ripemd160: 'ripemd160Algo',
};
/** Base methods the IR cannot resolve a signature for (field aliases of variadic functions,
 * `extend = extend`) whose TS source is `(...args)` — call sites still gather into one list. */
const REST_METHOD_FALLBACK = new Set(['extend', 'deepExtend']);

/** Class names that collide with std.core on the Cangjie side. */
const CJ_CLASS_RENAMES: Record<string, string> = {
    Error: 'CcxtError',
};

function bool(code: string, prec: number = PREC.atom): ExprResult {
    return { code, cjType: 'Bool', atomic: prec === PREC.atom, prec };
}

/** Parenthesize an operand that binds more loosely than the operator it sits under. */
function op(code: string, r: { prec?: number } | undefined, minPrec: number): string {
    return (r?.prec ?? PREC.atom) < minPrec ? `(${code})` : code;
}

/** Parenthesize for member access unless the base is atomic. */
function base(code: string, r: ExprResult): string {
    return r.atomic ? code : `(${code})`;
}

function isFuture(cj: string): boolean {
    return cj.startsWith(FUTURE_PREFIX) && cj.endsWith('>');
}

function isNumericCj(cj: string): boolean {
    return cj === 'Int64' || cj === 'Float64';
}

function isListCj(cj: string): boolean {
    return cj.startsWith('ArrayList<') && cj.endsWith('>');
}

// ---------------------------------------------------------------------------
// Bridging
// ---------------------------------------------------------------------------

function fromAny(code: string, target: string): string {
    if (target === 'String') return `${RT.asStr}(${code})`;
    if (target === 'Int64') return `${RT.toInt}(${code})`;
    if (target === 'Float64') return `${RT.num}(${code})`;
    if (target === 'Bool') return `${RT.asBool}(${code})`;
    if (target === RT.dictType) return `${RT.asDict}(${code})`;
    const elem = listElemCj(target);
    if (elem !== undefined) {
        if (elem === ANY) return `${RT.asArr}(${code})`;
        if (elem === RT.dictType) return `${RT.asDictArr}(${code})`;
        if (elem === 'String') return `${RT.asStrArr}(${code})`;
        // Any other element type (Option elements, nested lists, numerics): convert element-wise.
        return `${RT.asArr}(${code}).map({ __e => ${fromAny('__e', elem)} })`;
    }
    // `as` binds to the else block of an `if` expression, so group the operand first.
    // Numeric option slots accept either Int64 or Float64 runtime values (JS has one number
    // type), so bridge numerically instead of a same-type cast that rejects Int64->Float64.
    if (isOptionCj(target)) {
        const inner = target.slice(1);
        if (inner === 'Float64') return `${RT.anyToOptFloat}(${code})`;
        if (inner === 'Int64') return `${RT.anyToOptInt}(${code})`;
        return `((${code}) as ${inner})`;
    }
    return `(((${code}) as ${target}).getOrThrow())`;
}

/** `undefined` stored into a slot: `NULL` inside Any, `None` in an Option; explicit `null` keeps a marker inside Any. */
export function nullValueFor(targetCj: string, explicitNull = false): string {
    if (targetCj !== ANY) return 'None';
    return explicitNull ? RT.jsonNull : RT.nullValue;
}

/**
 * An `ArrayList<T>` normalised to the `ArrayList<Any>` the dynamic world expects. Option
 * elements are unwrapped on entry: an `Option<Dict>` boxed into Any is unreachable as a `Dict`
 * (`as Dict` answers None), so a `promises` list of `?Dict[]` must lose the Some wrapper first.
 */
export function anyListOf(code: string, listCj: string): string {
    const elem = listElemCj(listCj);
    if (elem !== undefined && isOptionCj(elem)) {
        return `${RT.anyList}((${code}).map({ __e => ${RT.optToAny}(__e) }))`;
    }
    return `${RT.anyList}(${code})`;
}

/**
 * Render an already-printed expression as a value of `targetCj`. With `asBase` the result is
 * always safe as a member-access base (atomic or parenthesized).
 */
export function coerce(ctx: CangjiePrintContext, r: ExprResult, targetCj: string, asBase = false): string {
    if (r.isNullLiteral) return nullValueFor(targetCj, r.explicitNull === true);
    const from = r.cjType;
    const pass = (x: ExprResult): string => (asBase ? base(x.code, x) : x.code);
    // A container expression rebuilt element-wise must be evaluated once: the per-slot reads
    // repeat its code, and duplicating an await/call would run it once per slot.
    const singleUse = (code: string): string => {
        if (!ctx.canLiftStatements || /^[`A-Za-z_][`A-Za-z0-9_]*$/.test(code)) return code;
        const temp = ctx.freshTemp('__t');
        ctx.emitPrelude(`let ${temp} = ${code}`);
        return temp;
    };
    if (from === targetCj) return pass(r);
    // Cangjie generics are invariant: a list whose element type changes is rebuilt element-wise.
    if (isListCj(from) && isListCj(targetCj)) {
        const fromElem = listElemCj(from)!;
        const toElem = listElemCj(targetCj)!;
        if (toElem === ANY) return anyListOf(base(r.code, r), from);
        // Dynamic lists flowing into a typed `Dict[]` slot may hold arrays (order-book rows):
        // AsDictArr wraps list rows as ListParams instead of throwing on AsDict(row).
        if (fromElem === ANY && toElem === RT.dictType) return `${RT.asDictArr}(${singleUse(base(r.code, r))})`;
        const item: ExprResult = { code: '__x', cjType: fromElem, atomic: true };
        // Into an Option element the lambda must answer an Option: an implicit widening does not count.
        const mapped = fromElem === ANY || !isOptionCj(toElem)
            ? coerce(ctx, item, toElem)
            : `Some(${coerce(ctx, item, toElem.slice(1))})`;
        return `${base(r.code, r)}.map({ __x => ${mapped} })`;
    }
    if (targetCj === ANY) {
        if (isOptionCj(from)) {
            if (isListCj(from.slice(1))) return `${RT.optListToAny}(${base(r.code, r)})`;
            return `${RT.optToAny}(${base(r.code, r)})`;
        }
        // A Future widened into an Any slot (`promises.push (f)` collecting for a later
        // `await Promise.all`) would be boxed unreachable — Cangjie generics are reified,
        // `as Future<Any>` never matches — so the strictly-serial model resolves it on the
        // spot: awaiting now equals awaiting later.
        if (isFuture(from)) {
            const got = `${base(r.code, r)}.get()`;
            const inner = from.slice('Future<'.length, -1);
            return isListCj(inner) ? anyListOf(got, inner) : got;
        }
        // Cangjie generics are reified: an `ArrayList<T>` stored in `Any` stays an
        // `ArrayList<T>` and can never be cast back to `ArrayList<Any>`. Normalise lists to
        // `ArrayList<Any>` on entry (the fromAny bridges all read `ArrayList<Any>`).
        if (isListCj(from)) return anyListOf(base(r.code, r), from);
        // NaN is the TS-undefined sentinel for a missing Float64 (parseNumber/safeNumber2):
        // JSON/structures store undefined as null, never a numeric NaN.
        if (from === 'Float64') return `${RT.floatToAny}(${base(r.code, r)})`;
        // Every other reference type already is an `Any`.
        return pass(r);
    }
    // A tuple target receiving a list (an `await Promise.all` lowered to ArrayList): rebuild the
    // tuple element-wise.
    const tupleTarget = tupleElementsCj(targetCj);
    if (tupleTarget !== undefined && (isListCj(from) || from === ANY)) {
        const single = singleUse(base(r.code, r));
        const wrapped = from === ANY ? `${RT.asArr}(${single})` : single;
        const elemFrom = from === ANY ? ANY : (listElemCj(from) ?? ANY);
        const access = (i: number): string => (elemFrom === ANY ? `${wrapped}.jsGet(${i})` : `${wrapped}[${i}]`);
        const items = tupleTarget.map((t, i) => coerce(ctx, { code: access(i), cjType: elemFrom, atomic: true }, t));
        return `(${items.join(', ')})`;
    }
    if (from === ANY) {
        // A list slot whose element is a tuple (OHLCV rows returned as dynamic arrays): rebuild
        // each row through the tuple coercion instead of a same-type cast that rejects lists.
        const anyListElem = listElemCj(targetCj);
        const anyTuple = anyListElem !== undefined ? tupleElementsCj(anyListElem) : undefined;
        if (anyListElem !== undefined && anyTuple !== undefined) {
            const items = anyTuple.map((t, i) => coerce(ctx, { code: `${RT.asArr}(__e).jsGet(${i})`, cjType: ANY, atomic: true }, t));
            return `${RT.asArr}(${singleUse(base(r.code, r))}).map({ __e => (${items.join(', ')}) })`;
        }
        return fromAny(r.code, targetCj);
    }
    // Unwrap an Option before the container bridges below: `?List<X>` reaching a `List<X>` slot is
    // an IR-nullable whose value is known present (otherwise the AsArr/AsDict bridge would erase
    // the element type of an already-typed list).
    if (isOptionCj(from)) {
        const inner = from.slice(1);
        if (isOptionCj(targetCj)) {
            const targetInner = targetCj.slice(1);
            if (targetInner === inner) return pass(r);
            const mapped = inner === 'Nothing' ? targetInner : coerce(ctx, { code: '__x', cjType: inner, atomic: true }, targetInner);
            return `(${base(r.code, r)}.map({ __x => ${mapped} }))`;
        }
        if (inner === 'Nothing') return pass(r);
        // A nullable number landing in a bare Float64 slot keeps TS's undefined value as the
        // Float64 NaN sentinel (FloatToAny / comparisons already treat NaN as undefined) instead
        // of throwing when the source is a safeNumber/parseNumber miss.
        if (inner === 'Float64' && targetCj === 'Float64') {
            return `(${base(r.code, r)} ?? Float64.NaN)`;
        }
        return coerce(ctx, { code: `${base(r.code, r)}.getOrThrow()`, cjType: inner, atomic: true }, targetCj, asBase);
    }
    // A tuple reaching a list slot (OHLCV rows passed to a List[] helper): rebuild the list
    // element-wise instead of AsArr, which only understands runtime list/dict shapes.
    const tupleFrom = tupleElementsCj(from);
    if (tupleFrom !== undefined && isListCj(targetCj)) {
        const elem = listElemCj(targetCj) ?? ANY;
        const wrapped = singleUse(base(r.code, r));
        const items = tupleFrom.map((t, i) => coerce(ctx, { code: `${wrapped}[${i}]`, cjType: t, atomic: true }, elem));
        return `ArrayList<${elem}>([${items.join(', ')}])`;
    }
    // An IR-typed dict reaching a list parameter (or the reverse): the TS value was `any`, so the
    // runtime shape decides — the bridge throws where JS would hit "not a function"/"not iterable".
    if (isListCj(targetCj) && !isListCj(from)) {
        const elem = listElemCj(targetCj) ?? ANY;
        if (elem === RT.dictType) return `${RT.asDictArr}(${base(r.code, r)})`;
        if (elem === 'String') return `${RT.asStrArr}(${base(r.code, r)})`;
        return `${RT.asArr}(${base(r.code, r)})`;
    }
    if (targetCj === RT.dictType && isListCj(from)) return `ListParams(${anyListOf(base(r.code, r), from)})`;
    if (targetCj === '?Float64' && from === 'Float64') return `${RT.floatToOpt}(${base(r.code, r)})`;
    if (isOptionCj(targetCj)) return coerce(ctx, r, targetCj.slice(1), asBase);
    if (from === 'Int64' && targetCj === 'Float64') return floatOperand(r);
    if (from === 'Float64' && targetCj === 'Int64') return `${RT.toInt}(${r.code})`;
    if (from === 'String' && targetCj === 'Int64') return `${RT.toInt}(${r.code})`;
    if (from === 'String' && targetCj === 'Float64') return `${RT.num}(${r.code})`;
    if (targetCj === 'String' && (from === 'Int64' || from === 'Float64')) return `${RT.anyToStr}(${base(r.code, r)})`;
    // An `OrderBook` (or `WsOrderBook`) value coming out of a `Dict` slot: the runtime value is
    // usually a WsOrderBook already; plain dicts are converted on the fly.
    if ((targetCj === 'OrderBook' || targetCj === 'WsOrderBook') && (from === RT.dictType || from === ANY)) {
        return `${RT.asOrderBook}(${base(r.code, r)})`;
    }
    return pass(r);
}

/**
 * An already-printed operand as a Float64. Cangjie converts nothing implicitly — not even an
 * integer literal next to a Float64 (`x * 2` is "invalid binary operator") — so the literal is
 * re-spelled (`2` -> `2.0`).
 */
export function floatOperand(r: ExprResult): string {
    if (r.intLit !== undefined) return formatCjFloat(r.intLit.value, r.intLit.raw);
    if (r.cjType === 'Float64') return r.code;
    if (r.cjType === 'Int64') return `Float64(${r.code})`;
    return `${RT.num}(${r.code})`;
}

// ---------------------------------------------------------------------------
// Numeric domains
// ---------------------------------------------------------------------------

type Domain = 'int' | 'float';

/**
 * Where a JS numeric operation runs. JS has one number type; the IR keeps `int` where it can,
 * so an operation stays integral only when both IR types *and* both Cangjie operands are ints.
 */
function numericDomain(opName: string, l: ExprResult | undefined, r: ExprResult | undefined, lt: IRType, rt?: IRType): Domain {
    if (opName === 'div' || opName === 'pow') return 'float';
    if (BITWISE.has(opName)) return 'int';
    const lk = unwrapNullable(lt).kind;
    const rk = rt === undefined ? lk : unwrapNullable(rt).kind;
    const intOperands = (l === undefined || l.cjType === 'Int64' || l.intLit !== undefined) && (r === undefined || r.cjType === 'Int64' || r.intLit !== undefined);
    return lk === 'int' && rk === 'int' && intOperands ? 'int' : 'float';
}

/**
 * The value a numeric operation yields. A float-domain result stays Float64 even when the IR
 * typed it `int` (the IR only saw `int` operands; a widened Cangjie operand says otherwise) —
 * `integral` marks operations whose result is a whole number by construction.
 */
function domainResult(code: string, domain: Domain, resultType: IRType, prec: number, integral = false): ExprResult {
    const rk = unwrapNullable(resultType).kind;
    if (domain === 'float') {
        return rk === 'int' && integral ? { code: `Int64(${code})`, cjType: 'Int64', atomic: true } : { code, cjType: 'Float64', prec };
    }
    return rk === 'float' ? { code: `Float64(${code})`, cjType: 'Float64', atomic: true } : { code, cjType: 'Int64', prec };
}

/** A printed operand moved into a numeric domain (always atomic afterwards). */
function intoDomain(r: ExprResult, domain: Domain): ExprResult {
    if (domain === 'float') return { code: floatOperand(r), cjType: 'Float64', atomic: true };
    if (r.intLit !== undefined || r.cjType === 'Int64') return { ...r, atomic: true };
    return { code: `${RT.toInt}(${r.code})`, cjType: 'Int64', atomic: true };
}

/** `a OP b` with only the parentheses the grammar requires (`+`/`*` associate, `-`/`/`/`%` do not). */
function binary(sym: string, a: ExprResult, b: ExprResult, resultType: IRType, domain: Domain, prec?: number): ExprResult {
    const p = prec ?? ARITH_PREC[sym] ?? PREC.add;
    const right = sym === '+' || sym === '*' ? p : p + 1;
    return domainResult(`${op(a.code, a, p)} ${sym} ${op(b.code, b, right)}`, domain, resultType, p);
}

/** `left OP right` on IR operands: both are printed, moved into the common domain and combined. */
function numericBinary(ctx: CangjiePrintContext, sym: string, left: IRExpr, right: IRExpr, resultType: IRType, opName = sym): ExprResult {
    const l = printExpr(ctx, left);
    const r = printExpr(ctx, right);
    const domain = numericDomain(opName, l, r, left.type, right.type);
    // Cangjie `%` only operates on integers: the float-domain remainder goes through the runtime.
    if (sym === '%' && domain === 'float') {
        return { code: `${RT.jsMod}(${intoDomain(l, 'float').code}, ${intoDomain(r, 'float').code})`, cjType: 'Float64', atomic: true };
    }
    const out = binary(sym, intoDomain(l, domain), intoDomain(r, domain), resultType, domain);
    if (domain === 'int') {
        const lc = l.intLit !== undefined || l.intConst === true;
        const rc = r.intLit !== undefined || r.intConst === true;
        if (lc && rc && out.cjType === 'Int64') {
            // Constant arithmetic in an untyped slot: Cangjie would infer the smallest integer
            // type for it (`48 * 60` becomes Int8 * Int8 and overflows). Pin it to Int64.
            return { code: `Int64(${out.code})`, cjType: 'Int64', intConst: true, atomic: true };
        }
        return { ...out, intConst: lc && rc };
    }
    return out;
}

/** Index / length / range bound: must be Int64. */
export function indexOperand(ctx: CangjiePrintContext, e: IRExpr): string {
    const r = printExpr(ctx, e);
    return e.kind === 'intLit' || r.cjType === 'Int64' ? r.code : `${RT.toInt}(${r.code})`;
}

/** Range bound: `..` binds tighter than arithmetic, but looser than member access and calls. */
function rangeBound(ctx: CangjiePrintContext, e: IRExpr): string {
    const code = indexOperand(ctx, e);
    return TIGHT.test(code) ? code : `(${code})`;
}

export function asString(ctx: CangjiePrintContext, e: IRExpr): string {
    return coerce(ctx, printExpr(ctx, e), 'String', true);
}

export function asDict(ctx: CangjiePrintContext, e: IRExpr): string {
    return coerce(ctx, printExpr(ctx, e), RT.dictType, true);
}

/** Cangjie list type for an IR array type; anything dynamically typed becomes `ArrayList<Any>`. */
export function listCjOf(t: IRType): string {
    return t.kind === 'array' ? cjType(t) : `ArrayList<${ANY}>`;
}

/** Split a printed Cangjie tuple type `(A, B, ...)` into its element types; undefined when not a tuple. */
export function tupleElementsCj(cj: string): string[] | undefined {
    const s = cj.trim();
    if (!s.startsWith('(') || !s.endsWith(')')) return undefined;
    const inner = s.slice(1, s.length - 1);
    const out: string[] = [];
    let depth = 0;
    let start = 0;
    for (let i = 0; i < inner.length; i++) {
        const ch = inner[i]!;
        if (ch === '(' || ch === '<' || ch === '[') depth++;
        else if (ch === ')' || ch === '>' || ch === ']') depth--;
        else if (ch === ',' && depth === 0) {
            out.push(inner.slice(start, i).trim());
            start = i + 1;
        }
    }
    out.push(inner.slice(start).trim());
    return out;
}

/** The receiver of an array operation: its Cangjie source plus element type. */
export function listTarget(ctx: CangjiePrintContext, e: { target: IRExpr }): { src: string; listCj: string; elemCj: string } {
    const listCj = listCjOf(e.target.type);
    // Mutating array ops (push/pop/shift/reverse/set) must target the variable's storage, not
    // the element-wise mapped copy coerce builds when the read type differs from the binding.
    if (e.target.kind === 'varRef') {
        const binding = ctx.lookupVar(e.target.name);
        if (binding !== undefined && isListCj(binding.declCj)) {
            return { src: binding.cjName, listCj: binding.declCj, elemCj: listElemCj(binding.declCj) ?? ANY };
        }
        if (binding !== undefined && isOptionCj(binding.declCj) && isListCj(binding.declCj.slice(1))) {
            const innerList = binding.declCj.slice(1);
            return { src: `${binding.cjName}.getOrThrow()`, listCj: innerList, elemCj: listElemCj(innerList) ?? ANY };
        }
    }
    const src = coerce(ctx, printExpr(ctx, e.target), listCj, true);
    return { src, listCj, elemCj: listElemCj(listCj) ?? ANY };
}

/** Range bounds and step of a `forRange`, parenthesized where needed and coerced to Int64. */
export function rangeBounds(ctx: CangjiePrintContext, start: IRExpr, end: IRExpr, step: IRExpr): [string, string, string] {
    return [rangeBound(ctx, start), rangeBound(ctx, end), rangeBound(ctx, step)];
}

// ---------------------------------------------------------------------------
// Conditions (JS truthiness)
// ---------------------------------------------------------------------------

/**
 * The value a variable holds before any narrowing the IR applied to its reads. Checks and
 * conditions must look at the real box: a narrowed read would be coerced and could throw.
 */
function rawRead(ctx: CangjiePrintContext, e: IRExpr): ExprResult {
    if (e.kind === 'varRef') {
        const binding = ctx.lookupVar(e.name);
        if (binding !== undefined) return { code: binding.cjName, cjType: binding.declCj, atomic: true };
    }
    return printExpr(ctx, e);
}

function truthy(r: ExprResult): ExprResult {
    if (r.cjType === 'Bool') return { ...r, cjType: 'Bool' };
    if (r.cjType === 'String') return bool(`${base(r.code, r)}.size > 0`, PREC.cmp);
    if (r.cjType === 'Int64') return bool(`${base(r.code, r)} != 0`, PREC.cmp);
    // JS truthiness of an absent value is false: an Option reads as `x ?? NULL`.
    if (isOptionCj(r.cjType)) return bool(`${RT.truthy}(${r.code} ?? ${RT.nullValue})`);
    return bool(`${RT.truthy}(${base(r.code, r)})`);
}

/** Render an IR expression as a Cangjie `Bool` condition. */
export function condExpr(ctx: CangjiePrintContext, e: IRExpr): ExprResult {
    if (e.kind === 'logical') {
        // Cangjie `&&`/`||` only operate on Bool: a nullable or dynamic operand keeps JS
        // truthiness semantics through Truthy().
        const asBoolOperand = (x: ExprResult): ExprResult => (x.cjType === 'Bool' ? x : truthy(x));
        if (e.op === 'not') {
            const inner = asBoolOperand(condExpr(ctx, e.left));
            return bool(`!${op(inner.code, inner, PREC.unary)}`, PREC.unary);
        }
        const prec = e.op === 'and' ? PREC.and : PREC.or;
        const l = asBoolOperand(condExpr(ctx, e.left));
        const r = asBoolOperand(condExpr(ctx, e.right!));
        return bool(`${op(l.code, l, prec)} ${e.op === 'and' ? '&&' : '||'} ${op(r.code, r, prec)}`, prec);
    }
    return truthy(rawRead(ctx, e));
}

// ---------------------------------------------------------------------------
// Comparisons
// ---------------------------------------------------------------------------

function compareExpr(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'compare' }>): ExprResult {
    const { op: cmpOp, left, right } = e;
    if (left.kind === 'nullLit' || right.kind === 'nullLit') {
        const r = printExpr(ctx, left.kind === 'nullLit' ? right : left);
        const isEq = cmpOp === 'eq';
        if (isOptionCj(r.cjType)) return bool(`${base(r.code, r)}.${isEq ? 'isNone()' : 'isSome()'}`);
        // safeNumber2/parseNumber answer Float64 with NaN as the TS `undefined` sentinel for a
        // missing value (Cangjie cannot carry a bare `undefined` in a Float64 slot).
        if (r.cjType === 'Float64') return bool(isEq ? `${base(r.code, r)}.isNaN()` : `!${base(r.code, r)}.isNaN()`);
        if (r.cjType === ANY) return bool(`${isEq ? '' : '!'}${RT.isNull}(${r.code})`);
        return bool(isEq ? 'false' : 'true');
    }
    const l = printExpr(ctx, left);
    const r = printExpr(ctx, right);
    const lk = unwrapNullable(left.type).kind;
    const rk = unwrapNullable(right.type).kind;
    const numeric = (lk === 'int' || lk === 'float') && (rk === 'int' || rk === 'float');
    const samePrimitive = lk === rk && (lk === 'string' || lk === 'bool');
    if ((numeric || samePrimitive) && l.cjType !== ANY && r.cjType !== ANY) {
        // Two integer operands compare as integers even when the IR typed them `float` (TS has one
        // number type): no Float64 round trip for `s.indexOf(x) < 0`.
        const intOperands = (l.intLit !== undefined || l.cjType === 'Int64') && (r.intLit !== undefined || r.cjType === 'Int64');
        const domain: Domain = intOperands ? 'int' : 'float';
        let lf = numeric ? intoDomain(l, domain) : l;
        let rf = numeric ? intoDomain(r, domain) : r;
        // Cangjie equality needs both sides the same type: a nullable read next to a bare one
        // boxes the bare side (`Some (x) == opt`).
        const lOpt = isOptionCj(lf.cjType);
        const rOpt = isOptionCj(rf.cjType);
        if (lOpt !== rOpt) {
            if (lOpt) {
                rf = { code: `Option<${lf.cjType.slice(1)}>.Some(${rf.code})`, cjType: lf.cjType, atomic: true };
            } else {
                lf = { code: `Option<${rf.cjType.slice(1)}>.Some(${lf.code})`, cjType: rf.cjType, atomic: true };
            }
        }
        return bool(`${op(lf.code, lf, PREC.cmp + 1)} ${CMP[cmpOp]} ${op(rf.code, rf, PREC.cmp + 1)}`, PREC.cmp);
    }
    // Any on either side: JS strict equality / relational semantics live in the runtime.
    if (cmpOp === 'eq' || cmpOp === 'neq') {
        const lAny = coerce(ctx, l, ANY);
        const rAny = coerce(ctx, r, ANY);
        return bool(`${cmpOp === 'eq' ? RT.eq : RT.neq}(${lAny}, ${rAny})`);
    }
    const lf = intoDomain(l, 'float');
    const rf = intoDomain(r, 'float');
    return bool(`${lf.code} ${CMP[cmpOp]} ${rf.code}`, PREC.cmp);
}

// ---------------------------------------------------------------------------
// String rendering (JS-compatible)
// ---------------------------------------------------------------------------

/** A Cangjie class value (e.g. `Precise`): it carries its own `toString()` override. */
const CJ_SCALAR_TYPES = new Set(['Any', 'String', 'Int64', 'Float64', 'Bool', 'Unit', 'Dict']);
function isClassCjValue(cj: string): boolean {
    return /^[A-Z][A-Za-z0-9_]*$/.test(cj) && !CJ_SCALAR_TYPES.has(cj);
}

/**
 * `String(x)` with JS formatting, ready to drop into a `${}` slot. Cangjie's own Float64 ToString
 * prints six fixed decimals, and `Option` has no ToString at all (JS renders `undefined`).
 */
function toStringCode(ctx: CangjiePrintContext, target: IRExpr, radix?: IRExpr): string {
    const r = printExpr(ctx, target);
    const optional = isOptionCj(r.cjType);
    switch (unwrapNullable(target.type).kind) {
    case 'string': return asString(ctx, target);
    case 'int': return radix === undefined
        ? (optional ? `${RT.anyToStr}(${r.code} ?? ${RT.nullValue})` : r.code)
        : `${base(r.code, r)}.toString(radix: ${indexOperand(ctx, radix)})`;
    case 'float': return r.cjType === 'Int64' ? r.code : `${RT.floatStr}(${r.code})`;
    case 'bool': return optional ? `${RT.anyToStr}(${r.code} ?? ${RT.nullValue})` : r.code;
    default:
        if (!optional && isClassCjValue(r.cjType)) return `${base(r.code, r)}.toString()`;
        return `${RT.anyToStr}(${r.code})`;
    }
}

/** Cangjie float literal spelling (`1e-7` -> `1.0e-7`, `100` -> `100.0`). */
export function formatCjFloat(value: number, raw?: string): string {
    if (Number.isNaN(value)) return 'Float64.NaN';
    if (!Number.isFinite(value)) return value > 0 ? 'Float64.Inf' : 'Float64.InfNeg';
    let text = raw ?? '';
    if (text === '' || /[xXoObB_]/.test(text) || Number(text) !== value) text = String(value);
    if (/[eE]/.test(text)) {
        const [mantissa, exponent] = text.split(/[eE]/);
        return `${mantissa.includes('.') ? mantissa : `${mantissa}.0`}e${exponent!.replace('+', '')}`;
    }
    if (!text.includes('.')) text = `${text}.0`;
    if (text.startsWith('.')) text = `0${text}`;
    if (text.endsWith('.')) text = `${text}0`;
    return text;
}

/**
 * `String(x)` as a value that really is a `String`. Interpolation (`toStringCode`) may spell an
 * Int64 or a Bool bare because `${}` accepts them; a `String` slot does not.
 */
function toStringExpr(ctx: CangjiePrintContext, target: IRExpr, radix?: IRExpr): ExprResult {
    const r = printExpr(ctx, target);
    const optional = isOptionCj(r.cjType);
    switch (unwrapNullable(target.type).kind) {
    case 'string': return { code: coerce(ctx, r, 'String', true), cjType: 'String', atomic: true };
    case 'int':
        if (radix !== undefined) return { code: `${base(r.code, r)}.toString(radix: ${indexOperand(ctx, radix)})`, cjType: 'String', atomic: true };
        return optional
            ? { code: `${RT.anyToStr}(${r.code} ?? ${RT.nullValue})`, cjType: 'String', atomic: true }
            : { code: `${base(r.code, r)}.toString()`, cjType: 'String', atomic: true };
    case 'float':
        if (r.cjType === 'Int64') return { code: `${base(r.code, r)}.toString()`, cjType: 'String', atomic: true };
        return { code: `${RT.floatStr}(${r.code})`, cjType: 'String', atomic: true };
    case 'bool':
        return optional
            ? { code: `${RT.anyToStr}(${r.code} ?? ${RT.nullValue})`, cjType: 'String', atomic: true }
            : { code: `${base(r.code, r)}.toString()`, cjType: 'String', atomic: true };
    default:
        if (!optional && isClassCjValue(r.cjType)) return { code: `${base(r.code, r)}.toString()`, cjType: 'String', atomic: true };
        return { code: `${RT.anyToStr}(${r.code})`, cjType: 'String', atomic: true };
    }
}

function concatParts(e: IRExpr, out: IRExpr[]): void {
    if (e.kind === 'strConcat') {
        concatParts(e.left, out);
        concatParts(e.right, out);
        return;
    }
    out.push(e);
}

/** Fold a strConcat chain back into one interpolated Cangjie string literal. */
function concatExpr(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'strConcat' }>): ExprResult {
    const parts: IRExpr[] = [];
    concatParts(e, parts);
    let out = '';
    for (const part of parts) {
        if (part.kind === 'strLit') {
            out += escapeCjString(part.value);
        } else if (part.kind === 'toString') {
            out += '${' + toStringCode(ctx, part.target, part.radix) + '}';
        } else {
            out += '${' + asString(ctx, part) + '}';
        }
    }
    return { code: `"${out}"`, cjType: 'String', atomic: true };
}

// ---------------------------------------------------------------------------
// Container literals
// ---------------------------------------------------------------------------

function listElemIr(e: Extract<IRExpr, { kind: 'arrayLit' }>, hint?: IRType): IRType {
    if (hint !== undefined && hint.kind === 'array') return hint.elem;
    // A list landing in the Any world must be `ArrayList<Any>` (invariant generics).
    if (hint !== undefined && (hint.kind === 'any' || hint.kind === 'null')) return hint;
    if (e.type.kind === 'array') return e.type.elem;
    return { kind: 'any' };
}

/** One element of an array literal, coerced to the list's element type. */
function listItem(ctx: CangjiePrintContext, x: IRExpr, elemIr: IRType, elemCj: string): string {
    const r = printExpr(ctx, x, elemIr);
    return r.isNullLiteral ? nullValueFor(elemCj, r.explicitNull === true) : coerce(ctx, r, elemCj);
}

/**
 * `ArrayList<T>([...])` for a literal. cjc 1.2.1 cannot infer a literal of Options as a
 * Collection in argument position ("no matching constructor"); `[...].toArray()` is an `Array<T>`
 * and matches, so Option elements go through it.
 */
function listCtor(listCj: string, items: string): string {
    const elem = listElemCj(listCj);
    return `${listCj}([${items}]${elem !== undefined && isOptionCj(elem) ? '.toArray()' : ''})`;
}

function arrayLitExpr(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'arrayLit' }>, hint?: IRType): ExprResult {
    ctx.useImport('std.collection');
    // A literal that lands in a tuple slot (an `OHLCV` row) is a tuple, one expression per element.
    if (hint?.kind === 'tuple' && !e.elements.some((x) => x.spread) && e.elements.length === hint.elems.length) {
        const items = e.elements.map((x, i) => {
            const elemCj = cjType(hint.elems[i]);
            const r = printExpr(ctx, x.expr, hint.elems[i]);
            return r.isNullLiteral ? nullValueFor(elemCj, r.explicitNull === true) : coerce(ctx, r, elemCj);
        });
        const tupleCj = cjType(hint);
        return { code: `(${items.join(', ')})`, cjType: tupleCj, atomic: true };
    }
    const elemIr = listElemIr(e, hint);
    // A list of Futures is collected eagerly as values (see cjType for `array`).
    const elemCj = elemIr.kind === 'promise' ? ANY : cjType(elemIr);
    const listCj = `ArrayList<${elemCj}>`;
    const item = (x: IRExpr): string => (elemIr.kind === 'promise'
        ? coerce(ctx, printExpr(ctx, x), ANY)
        : listItem(ctx, x, elemIr, elemCj));
    if (!e.elements.some((x) => x.spread)) {
        if (elemIr.kind === 'promise') {
            const items = e.elements.map((x) => item(x.expr));
            return { code: items.length === 0 ? `${listCj}()` : listCtor(listCj, items.join(', ')), cjType: listCj, atomic: true };
        }
        const printed = e.elements.map((x) => printExpr(ctx, x.expr, elemIr));
        let common: string | undefined;
        let mixed = false;
        const compatible = (a: string, b: string): boolean =>
            a === b || a === ANY || b === ANY || a === `?${b}` || b === `?${a}` || (isNumericCj(a) && isNumericCj(b));
        for (const p of printed) {
            if (p.isNullLiteral) continue;
            if (common === undefined) common = p.cjType;
            else if (!compatible(common, p.cjType)) { mixed = true; break; }
        }
        if (mixed) {
            // Heterogeneous literal (`[id, bool, ...]` typed as number[] by the IR): an Any list
            // accepts every element.
            const items = printed.map((p) => (p.isNullLiteral ? nullValueFor(ANY, p.explicitNull === true) : coerce(ctx, p, ANY)));
            return { code: items.length === 0 ? `ArrayList<${ANY}>()` : `ArrayList<${ANY}>([${items.join(', ')}])`, cjType: `ArrayList<${ANY}>`, atomic: true };
        }
        const items = printed.map((p) => {
            if (p.isNullLiteral) return nullValueFor(elemCj, p.explicitNull === true);
            const code = coerce(ctx, p, elemCj);
            // Into an Option element slot a bare value must be boxed explicitly: the literal's
            // array type has to be `Array<?T>` to feed the `ArrayList<?T>` constructor.
            if (isOptionCj(elemCj) && !isOptionCj(p.cjType) && p.cjType !== ANY) {
                // Float64->?Float64 already went through FloatToOpt (NaN sentinel -> None).
                if (elemCj === '?Float64' && p.cjType === 'Float64') return code;
                return `Option<${elemCj.slice(1)}>.Some(${code})`;
            }
            return code;
        });
        return { code: items.length === 0 ? `${listCj}()` : listCtor(listCj, items.join(', ')), cjType: listCj, atomic: true };
    }
    const first = e.elements[0];
    // Leading spread followed by plain elements stays a single expression.
    if (first.spread && !e.elements.slice(1).some((x) => x.spread)) {
        const seed = coerce(ctx, printExpr(ctx, first.expr), listCj);
        const rest = e.elements.slice(1).map((x) => item(x.expr));
        return { code: `${seed}.jsConcat(${listCtor(listCj, rest.join(', '))})`, cjType: listCj, atomic: true };
    }
    if (!ctx.canLiftStatements) {
        throw new Error('CangjiePrinter: array spread is not allowed in this expression position');
    }
    const temp = ctx.freshTemp('__l');
    const parts = spreadListParts(ctx, e, temp, listCj, elemIr, elemCj);
    ctx.emitPrelude(`let ${temp} = ${parts.seed}`);
    for (const line of parts.after) ctx.emitPrelude(line);
    return { code: temp, cjType: listCj, atomic: true };
}

/**
 * An array literal with spreads, built into `target`: the seed expression for the declaration
 * plus the statements that append the remaining elements in source order.
 */
export function spreadListParts(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'arrayLit' }>, target: string, listCj: string, elemIr: IRType, elemCj: string): { seed: string; after: string[] } {
    let seed: string | undefined;
    const after: string[] = [];
    for (const x of e.elements) {
        if (x.spread) {
            const src = coerce(ctx, printExpr(ctx, x.expr), listCj);
            if (seed === undefined) seed = `${listCj}(${src})`;
            else after.push(`${target}.add(all: ${src})`);
            continue;
        }
        if (seed === undefined) seed = `${listCj}()`;
        after.push(`${target}.add(${listItem(ctx, x.expr, elemIr, elemCj)})`);
    }
    return { seed: seed ?? `${listCj}()`, after };
}

/** An already-printed value on its way into a dictionary slot (the `Any` world). */
function dictSlot(ctx: CangjiePrintContext, r: ExprResult): string {
    return r.isNullLiteral ? nullValueFor(ANY, r.explicitNull === true) : coerce(ctx, r, ANY);
}

function dictKey(ctx: CangjiePrintContext, key: IRExpr, computed?: boolean): string {
    return computed ? asString(ctx, key) : key.kind === 'strLit' ? cjStringLit(key.value) : asString(ctx, key);
}

function dictValue(ctx: CangjiePrintContext, value: IRExpr): string {
    return dictSlot(ctx, printExpr(ctx, value, { kind: 'any' }));
}

function dictLitExpr(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'dictLit' }>): ExprResult {
    if (!e.entries.some((x) => x.spread)) {
        const items = e.entries.map((x) => `(${dictKey(ctx, x.key, x.computed)}, ${dictValue(ctx, x.value)})`);
        return { code: items.length === 0 ? `${RT.dictType}()` : `${RT.dictType}([${items.join(', ')}])`, cjType: RT.dictType, atomic: true };
    }
    if (!ctx.canLiftStatements) {
        throw new Error('CangjiePrinter: dict spread is not allowed in this expression position');
    }
    const temp = ctx.freshTemp('__d');
    const parts = spreadDictParts(ctx, e, temp);
    ctx.emitPrelude(`let ${temp} = ${parts.seed}`);
    for (const line of parts.after) ctx.emitPrelude(line);
    return { code: temp, cjType: RT.dictType, atomic: true };
}

/** A dict literal with spreads, built into `target`: seed expression plus the remaining entries. */
export function spreadDictParts(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'dictLit' }>, target: string): { seed: string; after: string[] } {
    let seed: string | undefined;
    const after: string[] = [];
    for (const x of e.entries) {
        if (x.spread) {
            // `{...d}` copies: never alias the spread source.
            const src = `${RT.dictType}(${asDict(ctx, x.value)})`;
            if (seed === undefined) seed = src;
            else after.push(`${target}.${RT.dict.merge}(${src})`);
            continue;
        }
        if (seed === undefined) seed = `${RT.dictType}()`;
        after.push(`${target}.add(${dictKey(ctx, x.key, x.computed)}, ${dictValue(ctx, x.value)})`);
    }
    return { seed: seed ?? `${RT.dictType}()`, after };
}

export function hasSpread(e: IRExpr): boolean {
    if (e.kind === 'arrayLit') return e.elements.some((x) => x.spread);
    return e.kind === 'dictLit' && e.entries.some((x) => x.spread);
}

// ---------------------------------------------------------------------------
// Calls
// ---------------------------------------------------------------------------

/** Cangjie type an argument must arrive in for callee parameter `p`. */
function paramTargetCj(p: IRCalleeParamInfo): string {
    let target = cjType(p.type);
    if (p.isOptional && !p.hasDefault && !isOptionCj(target) && target !== ANY) target = `?${target}`;
    return target;
}

function calleeName(declaringClass: string | undefined, method: string): string {
    return declaringClass === undefined ? method : `${declaringClass}.${method}`;
}

/**
 * A default/initialiser expression: must be self-contained (nothing may be lifted out of it),
 * rendered as a value of `targetCj` (defaults to the Cangjie type of `type`).
 */
export function plainExpr(ctx: CangjiePrintContext, e: IRExpr, type: IRType, targetCj: string = cjType(type)): string {
    ctx.pushPreludeFrame();
    const r = printExpr(ctx, e, type);
    const lifted = ctx.popPreludeFrame();
    if (lifted.length > 0) {
        throw new Error('CangjiePrinter: default values must be plain expressions');
    }
    return r.isNullLiteral ? (isOptionCj(targetCj) ? 'None' : RT.nullValue) : coerce(ctx, r, targetCj);
}

/** Argument expressions that may be repeated inside a later default without changing behaviour. */
const SIDE_EFFECT_FREE = new Set(['varRef', 'intLit', 'floatLit', 'strLit', 'boolLit', 'nullLit', 'thisRef']);

function isSideEffectFree(e: IRExpr): boolean {
    if (SIDE_EFFECT_FREE.has(e.kind)) return true;
    if (e.kind === 'paren' || e.kind === 'cast') return isSideEffectFree(e.expr);
    return false;
}

/**
 * `e` with every reference to a parameter in `refs` replaced by that parameter's argument
 * expression (`direction = descending ? -1 : 1` filled with the caller's own `descending`).
 * Lambdas keep their scope; nothing is mutated. Only a parameter the default really names may
 * not have a side-effecting argument — it would be evaluated twice.
 */
function withArgumentRefs(e: IRExpr, refs: ReadonlyMap<string, IRExpr>, who: string): IRExpr {
    const named = new Set<string>();
    const walk = (node: unknown, collect: boolean): unknown => {
        if (Array.isArray(node)) return collect ? node.map((x) => walk(x, true)) : node.map((x) => walk(x, false));
        if (node === null || typeof node !== 'object') return node;
        const n = node as IRExpr;
        if (n.kind === 'varRef') return collect ? (named.add(n.name), node) : (refs.get(n.name) ?? node);
        if (n.kind === 'lambda') return node;
        let changed = false;
        const out: Record<string, unknown> = {};
        for (const [k, v] of Object.entries(node as Record<string, unknown>)) {
            const next = walk(v, collect);
            if (next !== v) changed = true;
            out[k] = next;
        }
        return changed ? out : node;
    };
    walk(e, true);
    for (const name of named) {
        const arg = refs.get(name);
        if (arg !== undefined && !isSideEffectFree(arg)) {
            throw new Error(`CangjiePrinter: default of ${who} reads parameter '${name}', whose argument has side effects and cannot be repeated`);
        }
    }
    return walk(e, false) as IRExpr;
}

/**
 * The value handed to optional parameter `i` the caller left out (or passed `undefined` for):
 * the declared default when the printer knows it, `None` for an optional without one.
 */
function omittedArg(ctx: CangjiePrintContext, sig: IRResolvedSig, method: string, i: number, args: readonly IRExpr[], pickedParamCj?: string): string {
    const p = sig.params[i];
    const who = calleeName(sig.declaringClass, method);
    if (p === undefined || !(p.isOptional || p.hasDefault)) {
        throw new Error(`CangjiePrinter: argument ${i} of ${who} is required`);
    }
    if (p.isRest) return `${restTargetCj(p)}()`;
    // A hand-written overload's slot type wins (the materialised default must land where cjc
    // expects it); without one the IR declaration types the slot.
    const target = pickedParamCj ?? paramTargetCj(p);
    if (!p.hasDefault) return nullValueFor(target);
    const decl = ctx.resolveCalleeParams(sig.declaringClass, method, sig.params.length)?.[i];
    if (decl?.defaultValue === undefined) {
        // An overloaded method's `second?: T` / `= undefined` declaration carries no real
        // initializer; TS treats that omitted optional as undefined -> None / NULL.
        if (p.undefinedDefault === true) return nullValueFor(target);
        throw new Error(`CangjiePrinter: missing default value for ${who}[${i}] (${p.name}); pass the callee's parameters through the printer's paramDefaults`);
    }
    // Earlier parameters as the caller supplied them (or as their own defaults fill them).
    const refs = new Map<string, IRExpr>();
    for (let j = 0; j < i; j++) {
        const pj = sig.params[j];
        const aj = args[j];
        if (pj === undefined) continue;
        const omitted = aj === undefined || (pj.isOptional && aj.kind === 'nullLit');
        refs.set(pj.name, omitted ? (ctx.resolveCalleeParams(sig.declaringClass, method, sig.params.length)?.[j]?.defaultValue ?? aj ?? { kind: 'nullLit', type: { kind: 'null' } }) : aj);
    }
    // A literal default into a nullable hand-written slot wraps explicitly: a bare literal
    // would flip cjc onto the bare-parameter overload, disagreeing with the picked one.
    if (pickedParamCj !== undefined && pickedParamCj.startsWith('?') && decl.defaultValue.kind !== 'nullLit') {
        const inner = pickedParamCj.slice(1);
        return `Option<${inner}>.Some(${plainExpr(ctx, withArgumentRefs(decl.defaultValue, refs, who), decl.type, inner)})`;
    }
    return plainExpr(ctx, withArgumentRefs(decl.defaultValue, refs, who), decl.type, target);
}

/** The Cangjie parameter a TS `...args` rest parameter maps to: one list, elements coerced. */
function restTargetCj(p: IRCalleeParamInfo): string {
    return p.type.kind === 'array' ? `ArrayList<${cjType(p.type.elem)}>` : `${RT.listType}<${ANY}>`;
}

/**
 * Arguments of a call. Cangjie `open` functions cannot declare defaults, so the callee takes every
 * parameter positionally and an omitted optional argument is materialised here. A rest parameter
 * (`...args`) has no Cangjie equivalent: the callee receives one list and the remaining arguments
 * are gathered into it, element-wise coerced.
 */
function printArgs(ctx: CangjiePrintContext, args: readonly IRExpr[], sig: IRResolvedSig | undefined, method: string, picked?: CjBaseSig): string {
    if (sig === undefined) {
        // Base methods declared as field aliases of variadic functions (`extend = extend`) have no
        // method declaration the IR can read, but their TS source is `(...args)`: the call still
        // gathers into one list, like the resolved-rest path below.
        if (REST_METHOD_FALLBACK.has(method)) {
            ctx.useImport('std.collection');
            const items = args.map((a) => {
                const r = printExpr(ctx, a);
                return r.isNullLiteral ? nullValueFor(ANY) : coerce(ctx, r, ANY);
            });
            return listCtor(`${RT.listType}<${ANY}>`, items.join(', '));
        }
        return args.map((a) => printExpr(ctx, a).code).join(', ');
    }
    ctx.useImport('std.collection');
    const restIndex = sig.params.findIndex((p) => p.isRest);
    const out: string[] = [];
    // With a rest parameter everything from its index on is gathered into one list, emitted after
    // the fixed arguments; otherwise every declared parameter is a slot, filled or defaulted.
    const fixed = restIndex >= 0 ? restIndex : Math.max(args.length, sig.params.length);
    for (let i = 0; i < fixed; i++) {
        const a = args[i];
        const p = sig.params[i];
        // `f(a, undefined)` for an optional parameter means "leave it out".
        if (a !== undefined && p !== undefined && p.isOptional && a.kind === 'nullLit') {
            out.push(omittedArg(ctx, sig, method, i, args, picked?.paramCjs[i]));
            continue;
        }
        if (a === undefined) {
            out.push(omittedArg(ctx, sig, method, i, args, picked?.paramCjs[i]));
            continue;
        }
        const r = printExpr(ctx, a, p?.type);
        // The hand-written base declares the overload cjc really resolves — its parameter type
        // wins over the IR call-site type (an IR `number` types int or float per call site);
        // a method the module declares itself answers with its printed signature.
        const targetCj = picked?.paramCjs[i] ?? ctx.alignedMethodParamCj(method, i) ?? ctx.ownMethodParamCj(method, i) ?? (p === undefined ? undefined : paramTargetCj(p));
        if (targetCj === undefined) {
            out.push(r.code);
            continue;
        }
        // A bare value into a nullable *hand-written* slot wraps explicitly: left bare it would
        // flip cjc onto the bare-parameter overload, disagreeing with the picked one (an IR-typed
        // parameter keeps the implicit boxing — it has no overload to flip). The fully-qualified
        // constructor carries the type — cjc cannot infer `Some(x)` from a backticked identifier.
        const fromPicked = picked !== undefined && picked.paramCjs[i] === targetCj;
        out.push(fromPicked && targetCj.startsWith('?') && !isOptionCj(r.cjType) && r.cjType !== ANY && !r.isNullLiteral
            ? `Option<${targetCj.slice(1)}>.Some(${coerce(ctx, r, targetCj.slice(1))})`
            : coerce(ctx, r, targetCj));
    }
    if (restIndex >= 0) {
        const p = sig.params[restIndex];
        const rest = args.slice(restIndex);
        if (rest.length === 0) {
            out.push(`${restTargetCj(p)}()`);
        } else {
            const elemCj = restTargetCj(p) === `${RT.listType}<${ANY}>` ? ANY : restTargetCj(p).slice(`ArrayList<`.length, -1);
            const items = rest.map((a) => {
                const r = printExpr(ctx, a);
                return r.isNullLiteral ? nullValueFor(elemCj) : coerce(ctx, r, elemCj);
            });
            out.push(listCtor(restTargetCj(p), items.join(', ')));
        }
    }
    return out.join(', ');
}

function classRef(name: string): string {
    return CJ_CLASS_RENAMES[name] ?? capitalizeCj(name);
}

function calleeCjType(e: IRExpr, sig: IRResolvedSig | undefined): string {
    if (sig !== undefined) {
        return sig.returnType.kind === 'promise' ? `Future<${cjType(sig.returnType.inner)}>` : cjType(sig.returnType);
    }
    return e.type.kind === 'promise' ? `Future<${cjType(e.type.inner)}>` : cjType(e.type);
}

/** The hand-written overload this call resolves to: argument Cangjie types, omitted slots undefined. */
function pickBaseSigFor(ctx: CangjiePrintContext, method: string, args: readonly IRExpr[], sig: IRResolvedSig | undefined, viaSuper = false): CjBaseSig | undefined {
    // The printed class's own declaration wins — an override is not the base overload. `super.f()`
    // targets the base method even when the class redefines the name (possibly with another shape).
    if (!viaSuper && ctx.hasOwnOrParentMethod(method)) return undefined;
    const restIndex = sig === undefined ? -1 : sig.params.findIndex((p) => p.isRest);
    const argc = restIndex >= 0 ? restIndex + 1 : Math.max(args.length, sig?.params.length ?? 0);
    const argCjs: Array<string | undefined> = new Array(argc);
    for (let i = 0; i < argc; i++) {
        if (restIndex >= 0 && i === restIndex) {
            // The handwritten base declares the gathered rest arguments as one list.
            argCjs[i] = `ArrayList<${ANY}>`;
            continue;
        }
        if (args[i] !== undefined) {
            const arg = args[i];
            // A TS cast from a nullable value to a non-nullable type is erased at runtime: `x as string`
            // still holds undefined when x is undefined. Choose the hand-written overload by the
            // underlying nullable type so a call like `safeString (m, k, x as string)` lands on the
            // nullable overload instead of unwrapping the Option with `getOrThrow()`.
            if (arg.kind === 'cast' && arg.type.kind !== 'nullable' && arg.expr.type.kind === 'nullable') {
                argCjs[i] = cjType(arg.expr.type);
                continue;
            }
            argCjs[i] = cjType(arg.type);
            continue;
        }
        // Omitted slot: a literal default materialises bare (cjc picks the bare-parameter
        // overload); an absent or `= undefined` default prints None and needs the nullable slot.
        const dv = ctx.resolveCalleeParams(sig?.declaringClass, method, sig?.params.length)?.[i]?.defaultValue;
        argCjs[i] = dv !== undefined && dv.kind !== 'nullLit' ? cjType(dv.type) : 'Nothing';
    }
    return ctx.pickBaseSig(method, argCjs);
}

const CJ_TYPES: Record<'isString' | 'isNumber' | 'isBool', string[]> = {
    isString: ['String'],
    isNumber: ['Int64', 'Float64'],
    isBool: ['Bool'],
};

function typeCheckExpr(ctx: CangjiePrintContext, e: Extract<IRExpr, { kind: 'typeCheck' }>): ExprResult {
    const r = rawRead(ctx, e.target);
    if (e.type.kind === 'string') {
        return { code: `${RT.typeOf}(${r.code})`, cjType: 'String', atomic: true };
    }
    let check: string;
    if (e.check === 'isNull') {
        if (isOptionCj(r.cjType)) check = `${base(r.code, r)}.isNone()`;
        else if (r.cjType === ANY) check = `${RT.isNull}(${r.code})`;
        else check = 'false';
    } else if (e.check === 'instanceOf') {
        const name = classRef(e.className!);
        if (r.cjType === ANY) {
            check = `((${r.code}) is ${name})`;
        } else if (r.cjType === name) {
            check = 'true';
        } else if (isClassCjValue(r.cjType) || isOptionCj(r.cjType)) {
            // A catch parameter is statically typed as the base `Exception`; the runtime subtype
            // check is still required (`error instanceof OrderNotFound`). Cangjie `as` always yields
            // an Option, so `(x as Any) is Cls` would test the Option wrapper (always false): an
            // Option widens through the helper, a class operand is used bare (cjc accepts `is`
            // against an unrelated class and answers false at runtime).
            const operand = isOptionCj(r.cjType) ? `${RT.optToAny}(${r.code})` : `(${r.code})`;
            check = `(${operand} is ${name})`;
        } else {
            check = 'false';
        }
    } else if (e.check === 'isArray') {
        // A Dict-typed value may be a ListParams runtime array (implicit API list bodies /
        // `params` in sign(), where TS annotations say Dict but runtime values can be lists).
        if (isOptionCj(r.cjType) && isListCj(r.cjType.slice(1))) {
            check = `${base(r.code, r)}.isSome()`;
        } else {
            check = r.cjType === ANY ? `${RT.isArr}(${r.code})` : (isListCj(r.cjType) ? 'true' : (r.cjType === RT.dictType ? `${RT.isArr}(${r.code})` : 'false'));
        }
    } else {
        // Cangjie `is` needs an Any operand; a statically known type answers without a check.
        // An Option widens through a function — `x ?? NULL` directly under `is` has no Any
        // expectation to type the NULL side and does not compile.
        let dynamic: string | undefined;
        if (r.cjType === ANY) dynamic = r.code;
        else if (isOptionCj(r.cjType)) dynamic = `${RT.optToAny}(${r.code})`;
        if (e.check === 'isDict') {
            // JS `typeof x === 'object'` is true for arrays too.
            check = dynamic === undefined
                ? (r.cjType === RT.dictType || isListCj(r.cjType) ? 'true' : 'false')
                : `${RT.isObj}(${dynamic})`;
        } else {
            const types = CJ_TYPES[e.check];
            check = dynamic === undefined
                ? (types.includes(r.cjType) ? 'true' : 'false')
                : types.map((t) => `${dynamic} is ${t}`).join(' || ');
        }
    }
    return bool(e.negated ? `!(${check})` : check);
}

/** Evaluate one `Promise.all` element into its result, starting the future before awaiting. */
function awaitedFuture(ctx: CangjiePrintContext, e: IRExpr, wholeList = false): ExprResult {
    const r = printExpr(ctx, e);
    if (isFuture(r.cjType)) {
        const temp = ctx.freshTemp('__f');
        ctx.emitPrelude(`let ${temp} = ${r.code}`);
        return { code: `${temp}.get()`, cjType: r.cjType.slice(FUTURE_PREFIX.length, -1), atomic: true };
    }
    if (wholeList && isListCj(r.cjType)) {
        // A list of futures stored in a variable: await each element in order.
        const list = ctx.freshTemp('__fs');
        const out = ctx.freshTemp('__rs');
        const item = ctx.freshTemp('__p');
        ctx.emitPrelude(`let ${list} = ${r.code}`);
        ctx.emitPrelude(`let ${out} = ArrayList<${ANY}>()`);
        ctx.emitPrelude(`for (${item} in ${list}) {`);
        ctx.emitPrelude(`    ${out}.add(${RT.awaitAny}(${item}))`);
        ctx.emitPrelude('}');
        return { code: out, cjType: `ArrayList<${ANY}>`, atomic: true };
    }
    return { code: r.code, cjType: r.cjType, atomic: r.atomic };
}

// ---------------------------------------------------------------------------
// Main switch
// ---------------------------------------------------------------------------

/** Print one IR expression. `hint` is the expected IR type, used to type container literals. */
export function printExpr(ctx: CangjiePrintContext, e: IRExpr, hint?: IRType): ExprResult {
    switch (e.kind) {
    // Literals & references
    case 'strLit':
        return { code: cjStringLit(e.value), cjType: 'String', atomic: true };
    case 'intLit':
        return { code: e.raw ?? String(e.value), cjType: 'Int64', atomic: true, intLit: { value: e.value, raw: e.raw }, intConst: true };
    case 'floatLit':
        return { code: formatCjFloat(e.value, e.raw), cjType: 'Float64', atomic: true };
    case 'boolLit':
        return { code: e.value ? 'true' : 'false', cjType: 'Bool', atomic: true };
    case 'nullLit':
        return { code: 'None', cjType: '?Any', atomic: true, isNullLiteral: true, explicitNull: e.explicitNull === true };
    case 'arrayLit':
        return arrayLitExpr(ctx, e, hint);
    case 'dictLit':
        return dictLitExpr(ctx, e);
    case 'varRef': {
        const binding = ctx.lookupVar(e.name);
        if (binding !== undefined && ctx.forcedCjTypeOf(e.name) !== undefined) {
            return { code: binding.cjName, cjType: binding.declCj, atomic: true };
        }
        const readCj = cjType(e.type);
        if (binding === undefined) {
            // A class name used as a value (`describe()`'s `exceptions` dict holds error classes):
            // a Cangjie class name is not a value, so it travels as a string the hand-written base
            // resolves through its error registry.
            if (e.type.kind === 'class') return { code: cjStringLit(classRef(e.type.name)), cjType: 'String', atomic: true };
            // A digest factory passed as the `alg` argument (`this.hmac (q, k, sha256)`): the value
            // position carries the runtime's algorithm-id constant; a call (`sha256 (x)`) goes
            // through the funcCall branch and keeps naming the digest function itself.
            const algoConst = CRYPTO_ALGO_CONSTS[e.name];
            if (algoConst !== undefined) return { code: algoConst, cjType: 'Any', atomic: true };
            // Imported constant, error class or another module-level name.
            return { code: cjIdent(e.name), cjType: readCj, atomic: true };
        }
        // A local widened int->float keeps its widened type: the IR's narrow `int` read must not
        // coerce it back (Cangjie would reject the float writes that caused the widening).
        if (binding.declCj === readCj || (isNumericCj(binding.declCj) && isNumericCj(readCj))) {
            return { code: binding.cjName, cjType: binding.declCj, atomic: true };
        }
        // Reading an Option-typed TS slot (`Bool` = boolean | undefined) from a bare Cangjie
        // binding: the value is not actually boxed, so keep the binding's own type.
        if (readCj === `?${binding.declCj}`) {
            return { code: binding.cjName, cjType: binding.declCj, atomic: true };
        }
        // An `await Promise.all` result is bound as the dynamic `ArrayList<Any>` (see stmt.ts):
        // the IR's element type may be a mistyped promise annotation, so the read stays dynamic
        // instead of mapping `AsDict`/`AsStr` over values whose runtime shape is unknown.
        if (binding.declCj === 'ArrayList<Any>' && readCj.startsWith('ArrayList<') && readCj !== binding.declCj) {
            return { code: binding.cjName, cjType: binding.declCj, atomic: true };
        }
        if (isOptionCj(binding.declCj) && binding.declCj.slice(1) === 'ArrayList<Any>' && readCj.startsWith('ArrayList<') && readCj !== 'ArrayList<Any>') {
            return { code: `${binding.cjName}.getOrThrow()`, cjType: 'ArrayList<Any>', atomic: true };
        }
        return { code: coerce(ctx, { code: binding.cjName, cjType: binding.declCj, atomic: true }, readCj), cjType: readCj, atomic: true };
    }
    case 'thisRef':
        return { code: 'this', cjType: ctx.className, atomic: true };
    case 'propGet': {
        const cj = cjType(e.type);
        if (e.target.kind === 'thisRef') {
            // Cangjie does not flow-narrow: the read carries the *declared* field type and the
            // consumers coerce (a narrowed value position gets `getOrThrow` via coerce).
            const declared = ctx.declaredPropType(e.prop);
            const readCj = declared === undefined ? cj : cjType(declared);
            return { code: `this.${cjIdent(e.prop)}`, cjType: readCj, atomic: true };
        }
        // A `.key` read on a dict is the same as `['key']`.
        if (isDictIRType(e.target.type)) {
            return { code: `${asDict(ctx, e.target)}.${RT.dict.get}(${cjStringLit(e.prop)})`, cjType: ANY, atomic: true };
        }
        const t = printExpr(ctx, e.target);
        if (t.cjType === ANY) {
            return { code: `${RT.prop}(${t.code}, ${cjStringLit(e.prop)})`, cjType: cj, atomic: true };
        }
        // A field read on an Option-typed value (TS narrowed it via a preceding guard that
        // Cangjie does not apply): unwrap before the member access.
        if (isOptionCj(t.cjType)) {
            return { code: `${base(t.code, t)}.getOrThrow().${cjIdent(e.prop)}`, cjType: cj, atomic: true };
        }
        // An external `Exchange` variable (test helpers) reads the declared field type: TS flow
        // narrowing may have made the IR property non-nullable, but the Cangjie field stays an
        // Option and consumers must unwrap (e.g. `exchange.markets.keys()`).
        let readCj = t.cjType === 'Precise' && e.prop === 'decimals' ? 'Float64' : cj;
        if (t.cjType === 'Exchange' || t.cjType === 'PredictionExchange') {
            const declared = ctx.declaredPropType(e.prop);
            if (declared !== undefined) readCj = cjType(declared);
        }
        return { code: `${base(t.code, t)}.${cjIdent(e.prop)}`, cjType: readCj, atomic: true };
    }
    case 'propSet': {
        const v = printExpr(ctx, e.value);
        if (e.target.kind === 'thisRef') {
            const declared = ctx.declaredPropType(e.prop);
            const target = declared === undefined ? cjType(e.type) : cjType(declared);
            ctx.emitPrelude(`this.${cjIdent(e.prop)} = ${v.isNullLiteral ? nullValueFor(target) : coerce(ctx, v, target)}`);
        } else if (isDictIRType(e.target.type)) {
            // `.key = v` on a dict is the same entry write as `['key'] = v`.
            ctx.emitPrelude(`${asDict(ctx, e.target)}.${RT.dict.set}(${cjStringLit(e.prop)}, ${dictSlot(ctx, v)})`);
        } else {
            const t = printExpr(ctx, e.target);
            const fieldCj = t.cjType === 'Precise' && e.prop === 'decimals' ? 'Float64' : cjType(e.type);
            ctx.emitPrelude(t.cjType === ANY
                ? `${RT.setProp}(${t.code}, ${cjStringLit(e.prop)}, ${coerce(ctx, v, ANY)})`
                : `${base(t.code, t)}.${cjIdent(e.prop)} = ${coerce(ctx, v, fieldCj)}`);
        }
        return v;
    }

    // Resolved addition / concatenation
    case 'strConcat':
        return concatExpr(ctx, e);
    case 'numAdd':
        return numericBinary(ctx, '+', e.left, e.right, e.type, 'add');
    case 'arith': {
        if (e.op === 'ushr') {
            return { code: `${RT.uShr}(${intoDomain(printExpr(ctx, e.left), 'int').code}, ${intoDomain(printExpr(ctx, e.right!), 'int').code})`, cjType: 'Int64', atomic: true };
        }
        if (e.op === 'pow') {
            const lr = intoDomain(printExpr(ctx, e.left), 'float');
            const rr = intoDomain(printExpr(ctx, e.right!), 'float');
            return domainResult(`(${lr.code}) ** (${rr.code})`, 'float', e.type, PREC.unary);
        }
        if (e.right === undefined) {
            const r = printExpr(ctx, e.left);
            const domain = numericDomain(e.op, r, undefined, e.left.type);
            const a = intoDomain(r, domain);
            if (e.op === 'neg') return domainResult(`-${op(a.code, a, PREC.unary)}`, domain, e.type, PREC.unary, true);
            if (e.op === 'bitNot') return domainResult(`!(${a.code})`, domain, e.type, PREC.unary);
            return { ...a, cjType: domainResult(a.code, domain, e.type, PREC.unary).cjType };
        }
        if (BITWISE.has(e.op)) {
            const a = intoDomain(printExpr(ctx, e.left), 'int');
            const b = intoDomain(printExpr(ctx, e.right), 'int');
            // Shifts and bitwise ops bind loosely in Cangjie: keep every operand simple.
            return domainResult(`${a.code} ${ARITH[e.op]} ${b.code}`, 'int', e.type, 0);
        }
        return numericBinary(ctx, ARITH[e.op], e.left, e.right, e.type, e.op);
    }

    // Resolved lengths
    case 'strLen':
    case 'arrLen':
    case 'dictLen':
    case 'bytesLen': {
        const t = printExpr(ctx, e.target);
        const sized = t.cjType === 'String' || isListCj(t.cjType) || t.cjType === RT.dictType || t.cjType.startsWith('Array<');
        return { code: sized ? `${base(t.code, t)}.size` : `${RT.size}(${t.code})`, cjType: 'Int64', atomic: true };
    }

    // Resolved slices
    case 'strSlice': {
        const range = e.end === undefined ? indexOperand(ctx, e.start) : `${indexOperand(ctx, e.start)}, ${indexOperand(ctx, e.end)}`;
        return { code: `${asString(ctx, e.target)}.jsSlice(${range})`, cjType: 'String', atomic: true };
    }
    case 'arrSlice': {
        const listCj = listCjOf(e.type);
        const src = coerce(ctx, printExpr(ctx, e.target), listCj);
        const range = e.end === undefined ? indexOperand(ctx, e.start) : `${indexOperand(ctx, e.start)}, ${indexOperand(ctx, e.end)}`;
        return { code: `${src}.jsSlice(${range})`, cjType: listCj, atomic: true };
    }
    case 'bytesSlice': {
        const t = printExpr(ctx, e.target);
        const end = e.end === undefined ? `${base(t.code, t)}.size` : indexOperand(ctx, e.end);
        return { code: `${base(t.code, t)}[${indexOperand(ctx, e.start)}..${end}]`, cjType: 'Array<Byte>', atomic: true };
    }

    // Resolved element indexing & writes
    case 'dictGet':
        // Missing keys read as undefined: the JS-semantics `jsGet` answers inside the Any world.
        return { code: `${asDict(ctx, e.target)}.${RT.dict.get}(${asString(ctx, e.key)})`, cjType: ANY, atomic: true };
    case 'arrGet': {
        const printedTarget = printExpr(ctx, e.target);
        const tupleElems = tupleElementsCj(printedTarget.cjType);
        // A compile-time index on a Cangjie tuple (`handleOptionStringAndParams(...)[0]`) uses
        // tuple subscript syntax with the statically known element type.
        if (tupleElems !== undefined && e.index.kind === 'intLit') {
            const i = e.index.value;
            const elemCj = i >= 0 && i < tupleElems.length ? tupleElems[i] : ANY;
            return { code: `${base(printedTarget.code, printedTarget)}[${i}]`, cjType: elemCj, atomic: true };
        }
        const { src, elemCj } = listTarget(ctx, e);
        const index = indexOperand(ctx, e.index);
        if (elemCj === ANY) return { code: `${src}.jsGet(${index})`, cjType: ANY, atomic: true };
        return { code: `${src}[${index}]`, cjType: elemCj, atomic: true };
    }
    case 'strGet':
        return { code: `${asString(ctx, e.target)}.charAt(${indexOperand(ctx, e.index)})`, cjType: 'String', atomic: true };
    case 'dictSet': {
        const v = printExpr(ctx, e.value, { kind: 'any' });
        ctx.emitPrelude(`${asDict(ctx, e.target)}.${RT.dict.set}(${asString(ctx, e.key)}, ${dictSlot(ctx, v)})`);
        return v;
    }
    case 'arrSet': {
        const { src, elemCj } = listTarget(ctx, e);
        const v = printExpr(ctx, e.value);
        ctx.emitPrelude(`${src}[${indexOperand(ctx, e.index)}] = ${v.isNullLiteral ? nullValueFor(elemCj) : coerce(ctx, v, elemCj)}`);
        return v;
    }

    // Resolved containment & search
    case 'strIncludes':
        return bool(`${asString(ctx, e.target)}.contains(${asString(ctx, e.search)})`);
    case 'arrIncludes': {
        const { src, elemCj } = listTarget(ctx, e);
        const item = printExpr(ctx, e.item);
        return bool(elemCj === ANY ? `${src}.containsAny(${item.code})` : `${src}.contains(${coerce(ctx, item, elemCj)})`);
    }
    case 'dictHasKey':
        return bool(`${asDict(ctx, e.target)}.${RT.dict.has}(${asString(ctx, e.key)})`);
    case 'strIndexOf':
        return { code: `${asString(ctx, e.target)}.jsIndexOf(${asString(ctx, e.search)})`, cjType: 'Int64', atomic: true };
    case 'arrIndexOf': {
        const { src, elemCj } = listTarget(ctx, e);
        const item = printExpr(ctx, e.item);
        return { code: elemCj === ANY ? `${src}.indexOfAny(${item.code})` : `${src}.jsIndexOf(${coerce(ctx, item, elemCj)})`, cjType: 'Int64', atomic: true };
    }

    // Resolved string operations
    case 'strSplit':
        return { code: `${asString(ctx, e.target)}.jsSplit(${asString(ctx, e.sep)})`, cjType: 'ArrayList<String>', atomic: true };
    case 'arrJoin': {
        const { src, elemCj } = listTarget(ctx, e);
        return { code: `${src}.${elemCj === ANY ? 'joinAny' : 'jsJoin'}(${asString(ctx, e.sep)})`, cjType: 'String', atomic: true };
    }
    case 'strReplace':
        return { code: `${asString(ctx, e.target)}.replaceFirst(${asString(ctx, e.search)}, ${asString(ctx, e.replacement)})`, cjType: 'String', atomic: true };
    case 'strReplaceAll':
        return { code: `${asString(ctx, e.target)}.replace(${asString(ctx, e.search)}, ${asString(ctx, e.replacement)})`, cjType: 'String', atomic: true };
    case 'strTrim':
        return { code: `${asString(ctx, e.target)}.trim()`, cjType: 'String', atomic: true };
    case 'strToLower':
        return { code: `${asString(ctx, e.target)}.toAsciiLower()`, cjType: 'String', atomic: true };
    case 'strToUpper':
        return { code: `${asString(ctx, e.target)}.toAsciiUpper()`, cjType: 'String', atomic: true };
    case 'strStartsWith':
        return bool(`${asString(ctx, e.target)}.startsWith(${asString(ctx, e.prefix)})`);
    case 'strEndsWith':
        return bool(`${asString(ctx, e.target)}.endsWith(${asString(ctx, e.suffix)})`);
    case 'strPadStart':
        return { code: `${asString(ctx, e.target)}.padStartWith(${indexOperand(ctx, e.length)}, ${asString(ctx, e.padChar)})`, cjType: 'String', atomic: true };
    case 'strPadEnd':
        return { code: `${asString(ctx, e.target)}.padEndWith(${indexOperand(ctx, e.length)}, ${asString(ctx, e.padChar)})`, cjType: 'String', atomic: true };
    case 'toString':
        return toStringExpr(ctx, e.target, e.radix);

    // Resolved array mutations & combinators
    case 'arrPush': {
        const { src, elemCj } = listTarget(ctx, e);
        // A tuple element slot takes the element IR type as the hint so a `[a, b]` literal
        // becomes a tuple rather than an ArrayList.
        const elemHint = e.target.type.kind === 'array' ? e.target.type.elem : undefined;
        const item = printExpr(ctx, e.item, elemHint);
        ctx.emitPrelude(`${src}.add(${item.isNullLiteral ? nullValueFor(elemCj) : coerce(ctx, item, elemCj)})`);
        return { code: `${src}.size`, cjType: 'Int64', atomic: true };
    }
    case 'arrPop': {
        const { src, elemCj } = listTarget(ctx, e);
        return { code: `${src}.jsPop()`, cjType: elemCj, atomic: true };
    }
    case 'arrShift': {
        const { src, elemCj } = listTarget(ctx, e);
        return { code: `${src}.jsShift()`, cjType: elemCj, atomic: true };
    }
    case 'arrReverse': {
        const { src, listCj } = listTarget(ctx, e);
        ctx.emitPrelude(`${src}.reverse()`);
        return { code: src, cjType: listCj, atomic: true };
    }
    case 'arrConcat': {
        const { src, listCj } = listTarget(ctx, e);
        return { code: `${src}.jsConcat(${coerce(ctx, printExpr(ctx, e.other), listCj)})`, cjType: listCj, atomic: true };
    }

    // Resolved dict operations
    case 'dictKeys':
        return { code: `${asDict(ctx, e.target)}.keys()`, cjType: 'ArrayList<String>', atomic: true };
    case 'dictValues':
        return { code: `${asDict(ctx, e.target)}.values()`, cjType: `ArrayList<${ANY}>`, atomic: true };
    case 'dictDelete':
        ctx.emitPrelude(`${asDict(ctx, e.target)}.${RT.dict.delete}(${asString(ctx, e.key)})`);
        return bool('true');

    // Standard builtins
    case 'jsonParse':
        return { code: `${RT.jsonParse}(${printExpr(ctx, e.arg).code})`, cjType: ANY, atomic: true };
    case 'jsonStringify':
        return { code: `${RT.jsonStringify}(${printExpr(ctx, e.arg).code})`, cjType: 'String', atomic: true };
    case 'promiseAll': {
        // `await Promise.all([...])`: start every future first, then collect the results in order.
        if (!ctx.canLiftStatements) {
            throw new Error('CangjiePrinter: Promise.all is not allowed in this expression position');
        }
        const awaited = e.arg.kind === 'arrayLit' && !e.arg.elements.some((x) => x.spread)
            ? e.arg.elements.map((x) => awaitedFuture(ctx, x.expr))
            : [awaitedFuture(ctx, e.arg, true)];
        // Each resolved value enters the dynamic `ArrayList<Any>`: normalise list results
        // (unwrap Option elements, see `anyListOf`) so consumers can cast them back.
        const results = awaited.map((r) => coerce(ctx, r, ANY));
        ctx.useImport('std.collection');
        return { code: `ArrayList<${ANY}>([${results.join(', ')}])`, cjType: `ArrayList<${ANY}>`, atomic: true };
    }
    case 'mathUnary': {
        const arg = intoDomain(printExpr(ctx, e.arg), 'float').code;
        ctx.useImport('std.math');
        // floor/ceil/round/trunc yield whole numbers; abs/log/sqrt do not.
        const integral = e.op !== 'abs' && e.op !== 'log' && e.op !== 'sqrt';
        return domainResult(e.op === 'round' ? `${RT.jsRound}(${arg})` : `${e.op}(${arg})`, 'float', e.type, PREC.unary, integral);
    }
    case 'mathBinary': {
        const lr = intoDomain(printExpr(ctx, e.left), 'float');
        const rr = intoDomain(printExpr(ctx, e.right), 'float');
        const a = lr.code;
        const b = rr.code;
        ctx.useImport('std.math');
        return domainResult(e.op === 'pow' ? `(${a}) ** (${b})` : `${e.op}(${a}, ${b})`, 'float', e.type, PREC.unary);
    }
    case 'parseInt': {
        const radix = e.radix === undefined ? '' : `, ${indexOperand(ctx, e.radix)}`;
        return { code: `${RT.parseInt}(${asString(ctx, e.arg)}${radix})`, cjType: 'Float64', atomic: true };
    }
    case 'parseFloat':
        return { code: `${RT.parseFloat}(${asString(ctx, e.arg)})`, cjType: 'Float64', atomic: true };
    case 'dateNow':
        return { code: `${RT.now}()`, cjType: 'Int64', atomic: true };
    case 'numberIsInteger':
        return bool(`${RT.isInteger}(${printExpr(ctx, e.arg).code})`);

    // Type checks, comparisons, arithmetic, logic
    case 'typeCheck':
        return typeCheckExpr(ctx, e);
    case 'compare':
        return compareExpr(ctx, e);
    case 'update': {
        // `++`/`--` used as a value; as a statement the caller prints `x += 1` directly.
        if (!ctx.canLiftStatements) {
            throw new Error('CangjiePrinter: ++/-- as a value is not allowed in this expression position');
        }
        const t = printExpr(ctx, e.operand);
        const one = t.cjType === 'Float64' ? '1.0' : '1';
        const step = `${t.code} = ${t.code} ${e.op === 'inc' ? '+' : '-'} ${one}`;
        if (e.prefix) {
            ctx.emitPrelude(step);
            return { ...t };
        }
        const old = ctx.freshTemp('__old');
        ctx.emitPrelude(`let ${old} = ${t.code}`);
        ctx.emitPrelude(step);
        return { code: old, cjType: t.cjType, atomic: true };
    }
    case 'logical':
        return condExpr(ctx, e);
    case 'truthy':
        return truthy(rawRead(ctx, e.expr));
    case 'nullishCoalesce': {
        const l = rawRead(ctx, e.left);
        if (isOptionCj(l.cjType)) {
            const inner = l.cjType.slice(1);
            const r = printExpr(ctx, e.right);
            return { code: `${op(l.code, l, PREC.coalesce)} ?? ${op(r.code, r, PREC.coalesce + 1)}`, cjType: inner, prec: PREC.coalesce };
        }
        if (l.cjType === ANY) {
            return { code: `${RT.coalesce}(${l.code}, ${printExpr(ctx, e.right).code})`, cjType: ANY, atomic: true };
        }
        return l;
    }

    // Calls, construction, async, control, casts
    case 'methodCall': {
        // `this.spawn(this.someMethod, args...)`: invoke the resolved target directly inside the
        // spawned block instead of boxing a method reference into Any and dispatching by
        // signature at runtime (method references have exact parameter types Cangjie cannot
        // downcast from function values reliably).
        if (e.receiver.kind === 'thisRef' && e.method === 'spawn' && e.args.length >= 2) {
            const fnRef = e.args[0];
            if (fnRef.kind === 'propGet' && fnRef.target.kind === 'thisRef' && fnRef.isMethodRef) {
                const fnName = fnRef.prop;
                const restArgs = e.args.slice(1);
                const baseSig = ctx.baseSigOf(fnName, restArgs.length);
                const callArgs = restArgs.map((a, i) => {
                    const r = printExpr(ctx, a);
                    const target = ctx.ownMethodParamCj(fnName, i) ?? baseSig?.paramCjs[i];
                    return target === undefined ? coerce(ctx, r, ANY) : coerce(ctx, r, target);
                });
                return { code: `spawn {\n${ctx.ind(2)}this.${cjIdent(fnName)}(${callArgs.join(', ')})\n${ctx.ind(2)}NULL\n${ctx.ind(1)}}`, cjType: 'Future<Any>', atomic: true };
            }
        }
        let recv = 'this';
        if (e.receiver.kind !== 'thisRef') {
            const owner = printExpr(ctx, e.receiver);
            // A method call on a value whose static type is only `Any` (e.g. a future pulled out
            // of `client.futures[messageHash]`): Cangjie has no dynamic dispatch, so route it
            // through the runtime's `DynCall` dispatcher.
            if (owner.cjType === ANY) {
                ctx.useImport('std.collection');
                const items = e.args.map((a) => {
                    const r = printExpr(ctx, a);
                    return r.isNullLiteral ? nullValueFor(ANY) : coerce(ctx, r, ANY);
                });
                return { code: `${RT.dynCall}(${base(owner.code, owner)}, ${cjStringLit(e.method)}, ArrayList<${ANY}>([${items.join(', ')}]))`, cjType: ANY, atomic: true };
            }
            // A call on an Option receiver is an IR-narrowed read (a JS guard precedes it);
            // Cangjie does not narrow, so unwrap — except for Option's own methods.
            recv = isOptionCj(owner.cjType) && !OPTION_METHODS.has(e.method) ? `${base(owner.code, owner)}.getOrThrow()` : base(owner.code, owner);
        }
        const picked = pickBaseSigFor(ctx, e.method, e.args, e.calleeSig);
        const args = printArgs(ctx, e.args, e.calleeSig, e.method, picked);
        // A hand-written base overload also fixes the return type the compiled call carries; an
        // aligned override declaration fixes it for the class's own methods.
        const aligned = e.receiver.kind === 'thisRef' ? ctx.alignedReturns.get(e.method) : undefined;
        const callType = aligned !== undefined ? aligned : (picked !== undefined ? picked.retCj : calleeCjType(e, e.calleeSig));
        return { code: `${recv}.${cjIdent(e.method)}(${args})`, cjType: callType, atomic: true };
    }
    case 'superCall': {
        const picked = pickBaseSigFor(ctx, e.method, e.args, e.calleeSig, true);
        return { code: `super.${cjIdent(e.method)}(${printArgs(ctx, e.args, e.calleeSig, e.method, picked)})`, cjType: picked !== undefined ? picked.retCj : calleeCjType(e, e.calleeSig), atomic: true };
    }
    case 'staticCall': {
        const picked = pickBaseSigFor(ctx, e.method, e.args, e.calleeSig);
        return { code: `${classRef(e.className)}.${cjIdent(e.method)}(${printArgs(ctx, e.args, e.calleeSig, e.method, picked)})`, cjType: picked !== undefined ? picked.retCj : calleeCjType(e, e.calleeSig), atomic: true };
    }
    case 'funcCall': {
        const picked = pickBaseSigFor(ctx, e.name, e.args, e.calleeSig);
        return { code: `${cjIdent(e.name)}(${printArgs(ctx, e.args, e.calleeSig, e.name, picked)})`, cjType: picked !== undefined ? picked.retCj : cjType(e.type), atomic: true };
    }
    case 'dynamicCall': {
        const callee = printExpr(ctx, e.callee);
        // A function value / method stored in the dynamic world (`const method = methods[event];
        // method.call (this, client, message)`): Cangjie cannot invoke an Any, so dispatch by the
        // runtime function type.
        if (callee.cjType === ANY) {
            ctx.useImport('std.collection');
            const items = e.args.map((a) => {
                const r = printExpr(ctx, a);
                return r.isNullLiteral ? nullValueFor(ANY) : coerce(ctx, r, ANY);
            });
            return { code: `${RT.dynInvoke}(${base(callee.code, callee)}, ArrayList<${ANY}>([${items.join(', ')}]))`, cjType: ANY, atomic: true };
        }
        // `this.extend(a, b)` lowers as a dynamic call on the field alias (`extend = extend`),
        // not a methodCall — the variadic methods still gather their arguments into one list.
        const calleeName = e.callee.kind === 'propGet' ? e.callee.prop : (e.callee.kind === 'varRef' ? e.callee.name : undefined);
        if (calleeName !== undefined && REST_METHOD_FALLBACK.has(calleeName)) {
            ctx.useImport('std.collection');
            const items = e.args.map((a) => {
                const r = printExpr(ctx, a);
                return r.isNullLiteral ? nullValueFor(ANY) : coerce(ctx, r, ANY);
            });
            return { code: `${base(callee.code, callee)}(${listCtor(`${RT.listType}<${ANY}>`, items.join(', '))})`, cjType: cjType(e.type), atomic: true };
        }
        // No signature travels with a dynamic call; the parameter table still types the slots.
        const decls = calleeName === undefined ? undefined : ctx.resolveCalleeParams(undefined, calleeName);
        const args = e.args.map((a, i) => {
            const r = printExpr(ctx, a);
            const p = decls?.[i];
            return p === undefined ? r.code : coerce(ctx, r, paramTargetCj(p as unknown as IRCalleeParamInfo));
        }).join(', ');
        return { code: `${base(callee.code, callee)}(${args})`, cjType: cjType(e.type), atomic: true };
    }
    case 'newExpr': {
        const rawClassName = e.className.indexOf('ccxt.') === 0 ? e.className.slice('ccxt.'.length) : e.className;
        const name = e.restExchangeId !== undefined ? capitalizeCj(e.restExchangeId) : classRef(rawClassName);
        let owner = '';
        if (e.targetExpr !== undefined) {
            const t = printExpr(ctx, e.targetExpr);
            owner = `${base(t.code, t)}.`;
        }
        const args = e.args.map((a) => {
            const r = printExpr(ctx, a);
            // Runtime/error constructors take concrete scalar parameters; an Option reaching a
            // constructor argument is an IR-narrowed value, unwrap it like any value sink.
            return isOptionCj(r.cjType) ? coerce(ctx, r, r.cjType.slice(1)) : r.code;
        }).join(', ');
        return { code: `${owner}${name}(${args})`, cjType: name, atomic: true };
    }
    case 'awaitExpr': {
        const inner = printExpr(ctx, e.expr);
        if (isFuture(inner.cjType)) {
            return { code: `${base(inner.code, inner)}.get()`, cjType: inner.cjType.slice(FUTURE_PREFIX.length, -1), atomic: true };
        }
        // `await Promise.all (xs)` types as a list: resolve element-wise.
        if (isListCj(inner.cjType)) {
            return { code: `${RT.awaitAll}(${inner.code})`, cjType: inner.cjType, atomic: true };
        }
        // WebSocket futures (`client.future` / `client.reusableFuture`): the custom runtime
        // FutureInterface blocks in `waitResult()`.
        if (inner.cjType === 'FutureInterface') {
            return { code: `${base(inner.code, inner)}.waitResult()`, cjType: cjType(e.type), atomic: true };
        }
        // Without a resolved signature the future is hidden behind Any; the runtime resolves it.
        return { code: `${RT.awaitAny}(${inner.code})`, cjType: cjType(e.type), atomic: true };
    }
    case 'ternary': {
        // A hint (declared slot type) beats the IR's own type: a ternary whose branches are
        // `T` and `T | undefined` lowers to `Any` in the IR and must still coerce to the slot.
        const target = hint !== undefined && hint.kind !== 'any' && hint.kind !== 'null' ? cjType(hint) : cjType(e.type);
        const c = condExpr(ctx, e.cond);
        if (isOptionCj(target)) {
            // Cangjie cannot infer a bare `None` branch without a concrete expected type: spell
            // both branches as `Option<T>` explicitly.
            const inner = target.slice(1);
            const branch = (b: IRExpr): string => {
                if (b.kind === 'nullLit') return `Option<${inner}>.None`;
                const rb = printExpr(ctx, b);
                if (isOptionCj(rb.cjType)) return coerce(ctx, rb, target);
                return `Option<${inner}>.Some(${coerce(ctx, rb, inner)})`;
            };
            return { code: `if (${c.code}) { ${branch(e.thenExpr)} } else { ${branch(e.elseExpr)} }`, cjType: target, prec: PREC.if };
        }
        return { code: `if (${c.code}) { ${coerce(ctx, printExpr(ctx, e.thenExpr), target)} } else { ${coerce(ctx, printExpr(ctx, e.elseExpr), target)} }`, cjType: target, prec: PREC.if };
    }
    case 'cast': {
        const target = cjType(e.targetType);
        const inner = printExpr(ctx, e.expr);
        // A TS `x as T` assertion is compile-time only: when x is a nullable value the runtime
        // value may still be undefined. Keep the Option so an `Any` sink receives NULL (e.g.
        // `safeString (statuses, status as string, status)`), while value positions unwrap via
        // coerce's normal getOrThrow bridge.
        if (isOptionCj(inner.cjType) && !isOptionCj(target)) {
            return { code: base(inner.code, inner), cjType: inner.cjType, atomic: true };
        }
        // `T` printed into a `?T` target is a no-op (Cangjie boxes implicitly): the value keeps
        // its own type, so report that instead of claiming an Option.
        const actual = isOptionCj(target) && inner.cjType === target.slice(1) ? inner.cjType : target;
        return { code: coerce(ctx, inner, target), cjType: actual, atomic: true };
    }
    case 'paren': {
        const inner = printExpr(ctx, e.expr);
        return { ...inner, code: base(inner.code, inner), atomic: true };
    }
    case 'lambda': {
        const params = e.params.map((p) => `${cjIdent(p.name)}: ${cjType(p.type)}`).join(', ');
        if (Array.isArray(e.body)) {
            const body = printStmtList(ctx, e.body, 1).join('\n');
            return { code: `{ ${params} =>\n${body}\n}`, cjType: cjType(e.type), atomic: true };
        }
        return { code: `{ ${params} => ${printExpr(ctx, e.body).code} }`, cjType: cjType(e.type), atomic: true };
    }
    default:
        return assertNever(e, 'CangjiePrinter.printExpr');
    }
}
