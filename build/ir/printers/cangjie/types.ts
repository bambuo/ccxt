// Cangjie type mapping, identifier/string escaping and the runtime contract for the pure
// exhaustive-switch Cangjie Typed IR printer.
//
// Cangjie facts the mapping relies on (verified with cjc 1.2.1):
// - no async/await: an async TS method becomes a `Future<T>`-returning wrapper that spawns a
//   synchronous `*Core` method; `await e` prints as `e.get()`.
// - function parameters are immutable, so a reassigned parameter is aliased inside the core.
// - `open`, abstract and interface functions cannot declare default parameters (neither named
//   `name!: T = default` nor positional): an overridable method takes the full positional list and
//   callers fill omitted arguments themselves. Convenience overloads (non-`open`) are the public
//   wrapper layer's job, not the printer's.
// - nothing numeric converts implicitly: an integer literal is Int64 everywhere and `x * 2` with
//   `x: Float64` is "invalid binary operator" (the same for arguments, returns, collection
//   literals and `let` declarations). A literal that joins the float domain is re-spelled `2.0`.
// - `e as T` on an `Any` yields `?T`, never throws: `Some` when the value is a `T`, `None` for the
//   boxed None or any other type. `e as ?T` asks for an `Option<T>` and is almost always `None`.
//   `is` does not narrow the type of the tested expression.
// - `Any` cannot hold `None`: JS null/undefined travelling through an `any` slot is the boxed
//   `?Any` None exposed by the runtime as `NULL`.
// - `extend` blocks are only visible inside their own package, which is why every generated
//   exchange lives in the single `ccxt` package next to the hand-written runtime.

import { assertNever, isNullableType, unwrapNullable, type IRType } from '../../types.js';

/** Cangjie keywords. A colliding TS identifier is kept verbatim as a backtick raw identifier. */
export const CANGJIE_KEYWORDS = new Set([
    // type keywords
    'Bool', 'Rune', 'Float16', 'Float32', 'Float64', 'Int8', 'Int16', 'Int32', 'Int64', 'IntNative',
    'UInt8', 'UInt16', 'UInt32', 'UInt64', 'UIntNative', 'VArray', 'Nothing', 'Unit',
    // control flow
    'break', 'case', 'catch', 'continue', 'do', 'else', 'finally', 'for', 'if', 'in', 'is', 'match',
    'return', 'spawn', 'try', 'throw', 'while',
    // declarations
    'as', 'abstract', 'class', 'const', 'enum', 'extend', 'func', 'foreign', 'import', 'init',
    'interface', 'let', 'var', 'macro', 'main', 'mut', 'open', 'operator', 'override', 'package',
    'private', 'prop', 'protected', 'public', 'redef', 'static', 'struct', 'super', 'synchronized',
    'this', 'This', 'type', 'unsafe', 'where',
    // booleans & misc
    'false', 'true', 'quote',
]);

/** Names the printer introduces itself and must never hand out to a user variable. */
const PRINTER_OWNED_NAMES = new Set(['__arg']);

const nullable = (kind: IRType['kind']): IRType => ({ kind: 'nullable', inner: { kind } });
const DICT: IRType = { kind: 'dict', value: { kind: 'any' } };
const NULLABLE_DICT: IRType = { kind: 'nullable', inner: DICT };
const STRING_LIST: IRType = { kind: 'array', elem: { kind: 'string' } };

/**
 * Fields of the hand-written base `Exchange` the generated exchanges read — the declared types the
 * Cangjie base must expose. Reads of `this.<prop>` use these instead of the IR's flow-narrowed
 * type: Cangjie does not narrow, so a narrowed read needs an explicit `getOrThrow` (value
 * positions) or stays an Option (conditions), exactly like the JS guard it came from.
 * Properties the printed class declares itself override these entries.
 */
export const CANGJIE_BASE_PROPERTIES: Readonly<Record<string, IRType>> = {
    // dictionaries
    options: DICT, exceptions: NULLABLE_DICT, httpExceptions: DICT, timeframes: NULLABLE_DICT, userAgents: DICT,
    headers: DICT,
    urls: DICT, has: DICT, features: NULLABLE_DICT, limits: DICT, fees: DICT, balance: DICT,
    api: { kind: 'any' }, precision: { kind: 'any' },
    accounts: { kind: 'nullable', inner: { kind: 'array', elem: DICT } },
    currencies: DICT, proxyDictionaries: DICT, clients: DICT, streaming: DICT,
    markets: NULLABLE_DICT, markets_by_id: NULLABLE_DICT,
    currencies_by_id: NULLABLE_DICT, baseCurrencies: NULLABLE_DICT, quoteCurrencies: NULLABLE_DICT,
    // strings
    id: { kind: 'string' },
    apiKey: { kind: 'string' }, secret: { kind: 'string' }, uid: { kind: 'string' },
    password: { kind: 'string' }, privateKey: { kind: 'string' }, walletAddress: { kind: 'string' },
    token: { kind: 'string' }, twofa: { kind: 'string' },
    login: { kind: 'string' }, accountId: { kind: 'string' },
    name: nullable('string'), version: nullable('string'), hostname: nullable('string'),
    last_http_response: nullable('string'),
    // numbers & flags
    precisionMode: nullable('int'), paddingMode: nullable('int'), rateLimit: nullable('float'),
    timeout: nullable('int'),
    symbols: STRING_LIST, codes: { kind: 'nullable', inner: STRING_LIST }, ids: { kind: 'nullable', inner: STRING_LIST },
    newUpdates: { kind: 'bool' }, alias: { kind: 'bool' }, sandbox: { kind: 'bool' },
    testnet: { kind: 'bool' }, isSandboxModeEnabled: { kind: 'bool' },
    verbose: { kind: 'bool' }, validateServerSsl: { kind: 'bool' },
    networkAliases: DICT, commonCurrencies: DICT,
    // WS/PRO caches & clients (matching the hand-written Exchange fields)
    orderbooks: DICT, tickers: DICT, fundingRates: DICT, bidsasks: DICT, transactions: DICT,
    ohlcvs: DICT, positionsByType: DICT, trades: DICT,
    orders: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
    triggerOrders: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
    myTrades: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
    positions: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
    liquidations: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
    myLiquidations: { kind: 'nullable', inner: { kind: 'class', name: 'ArrayCache' } },
};

export function cjIdent(name: string): string {
    // Cangjie identifiers cannot contain `$` (not even inside backticks): `$default` -> `_default`.
    // The hand-written base names its parameters through this same rule.
    const clean = name.includes('$') ? name.replaceAll('$', '_') : name;
    if (CANGJIE_KEYWORDS.has(clean) || PRINTER_OWNED_NAMES.has(clean)) {
        return `\`${clean}\``;
    }
    return clean;
}

/** Cangjie class names are upper camel: `paymium` -> `Paymium`, `binanceusdm` -> `Binanceusdm`. */
export function capitalizeCj(name: string): string {
    return name.length === 0 ? name : name.charAt(0).toUpperCase() + name.slice(1);
}

/** Escape a string for a Cangjie double-quoted literal (every such literal is interpolating). */
export function escapeCjString(value: string): string {
    let out = '';
    for (let i = 0; i < value.length; i++) {
        const ch = value[i];
        const code = value.charCodeAt(i);
        if (ch === '\\') out += '\\\\';
        else if (ch === '"') out += '\\"';
        else if (ch === '$' && value[i + 1] === '{') out += '\\$';
        else if (ch === '\n') out += '\\n';
        else if (ch === '\r') out += '\\r';
        else if (ch === '\t') out += '\\t';
        else if (code === 0) out += '\\0';
        else if (code === 0x0c) out += '\\f';
        else if (code === 0x0b) out += '\\v';
        else if (code < 0x20 || code === 0x7f) out += `\\u{${code.toString(16)}}`;
        else out += ch;
    }
    return out;
}

export function cjStringLit(value: string): string {
    return `"${escapeCjString(value)}"`;
}

/** True for types that arrive in Cangjie as the boxed `Any` world (`any`, `null`, `?any`). */
export function isAnyLike(t: IRType): boolean {
    return unwrapNullable(t).kind === 'any' || t.kind === 'null';
}

/** IR type -> Cangjie type. `struct`s are rendered as `Dict` (unified structures stay untyped here). */
export function cjType(t: IRType): string {
    switch (t.kind) {
    case 'string': return 'String';
    case 'int': return 'Int64';
    case 'float': return 'Float64';
    case 'bool': return 'Bool';
    case 'bytes': return 'Array<Byte>';
    case 'void': return 'Unit';
    case 'never': return 'Nothing';
    case 'null': return 'Any';
    // A nullable whose inner type is itself nullable or collapses to `Any` is just that: the boxed
    // None plays undefined (`Str = undefined` arrives from the IR as `string | undefined | undefined`).
    case 'nullable': {
        const inner = cjType(t.inner);
        return inner === 'Any' || isOptionCj(inner) ? inner : `?${inner}`;
    }
    // A list of Futures is collected eagerly (the serial model awaits on insertion): it is an
    // ArrayList<Any> of resolved values, matching what coerce does for a Future into Any.
    case 'array': return `ArrayList<${t.elem.kind === 'promise' ? 'Any' : cjType(t.elem)}>`;
    case 'tuple': return `(${t.elems.map(cjType).join(', ')})`;
    case 'dict':
    case 'struct': return CANGJIE_RUNTIME.dictType;
    case 'class': {
        // Test modules import `ccxt` by namespace; lower types as `ccxt.Exchange`, which is the
        // same Cangjie class as the plain `Exchange` constructor.
        const name = t.name.indexOf('ccxt.') === 0 ? t.name.slice('ccxt.'.length) : t.name;
        return capitalizeCj(name);
    }
    case 'promise': return `Future<${cjType(t.inner)}>`;
    case 'union': {
        const members = t.members.filter((m) => m.kind !== 'null');
        if (members.length === 1) {
            return isNullableType(members[0]) ? cjType(members[0]) : `?${cjType(members[0])}`;
        }
        return 'Any';
    }
    case 'any': return 'Any';
    default:
        return assertNever(t, 'cjType');
    }
}

/** True when the Cangjie spelling is an `Option` (`?T`). */
export function isOptionCj(cj: string): boolean {
    return cj.startsWith('?');
}

/** Cangjie type of the element for a rendered `ArrayList<...>` type, undefined when not a list. */
export function listElemCj(cj: string): string | undefined {
    const prefix = 'ArrayList<';
    return cj.startsWith(prefix) && cj.endsWith('>') ? cj.slice(prefix.length, -1) : undefined;
}

/**
 * Runtime contract the hand-written Cangjie base must satisfy. The printer only ever emits these
 * names; `jsExtensions` lists the `extend` blocks that have to live in the same `ccxt` package.
 */
export const CANGJIE_RUNTIME = {
    package: 'ccxt',
    dictType: 'Dict',
    listType: 'ArrayList',
    /** Members of the hand-written `Dict`: Cangjie has no indexer setter for classes, so every
     *  read and write goes through a method (`d[k] = v` is "cannot assign to this subscript expression"). */
    dict: {
        get: 'jsGet', // JS `d[k]`: a missing key reads as NULL
        set: 'add', // insert or overwrite
        delete: 'remove',
        has: 'contains', // JS `k in d`
        /** Parameter type of the literal constructor: a tuple-list literal is an `Array`, never an `ArrayList`. */
        literalEntries: 'Array<(String, Any)>', // `Dict([("k", v), ...])`
        /** `Dict(src)` copies; the printer relies on it never aliasing the source. */
        copy: 'init(src: Dict)',
        merge: 'merge', // `target.merge(other)`
    },
    // null/undefined inside the `Any` world
    nullValue: 'NULL',
    jsonNull: 'JSON_NULL',
    isNull: 'IsNull',
    coalesce: 'Coalesce',
    truthy: 'Truthy',
    // Any -> concrete bridges (throw when the runtime shape does not match)
    asDict: 'AsDict',
    asArr: 'AsArr',
    asDictArr: 'AsDictArr',
    asStrArr: 'AsStrArr',
    asStr: 'AsStr',
    asBool: 'AsBool',
    asOrderBook: 'AsOrderBook', // Dict/WsOrderBook -> WsOrderBook for static `OrderBook` slots
    // concrete -> Any: Cangjie generics are invariant, so `ArrayList<T>` must be rebuilt element-wise
    anyList: 'AnyList',
    // numeric coercions
    num: 'Num', // JS Number(x)
    toInt: 'ToInt', // JS ToInteger (truncating)
    floatToAny: 'FloatToAny', // NaN sentinel -> NULL when entering the Any/JSON world
    floatToOpt: 'FloatToOpt', // NaN sentinel -> None when entering a ?Float64 slot
    anyToOptFloat: 'AnyToOptFloat', // Any (Int64/Float64/String) -> ?Float64
    anyToOptInt: 'AnyToOptInt', // Any (Int64/Float64/String) -> ?Int64
    // JS equality on Any operands (strict: same shape, Int64/Float64 compare numerically)
    eq: 'Eq',
    neq: 'Neq',
    // `.size` for a container whose static type is only known as Any
    size: 'Size',
    isInteger: 'IsInteger',
    // JS-compatible text rendering (Cangjie prints Float64 with 6 fixed decimals)
    floatStr: 'FloatStr',
    anyToStr: 'AnyToStr',
    // type reflection
    typeOf: 'TypeOf',
    isArr: 'IsArr',
    isObj: 'IsObj', // JS `typeof x === 'object'`: Dict or ArrayList
    awaitAny: 'AwaitAny', // resolves a Future hidden behind Any, passes anything else through
    awaitAll: 'AwaitAll', // `await Promise.all (xs)`: resolves each Future of a list
    optToAny: 'OptToAny', // `x ?? null` under `is`: an Option widened to Any with no expectation to type the null side
    optListToAny: 'OptListToAny', // Option<ArrayList<T>> widened to Any, normalised to ArrayList<Any>
    dynCall: 'DynCall', // method call on an Any-typed receiver (runtime dispatch to the boxed class)
    dynInvoke: 'DynInvoke', // calling a function value boxed in Any (method.call dispatch tables)
    // builtins without a direct Cangjie equivalent
    jsonParse: 'JsonParse',
    jsonStringify: 'JsonStringify',
    parseInt: 'ParseInt',
    parseFloat: 'ParseFloat',
    jsMod: 'JsMod', // float-domain `%` (Cangjie's is integer-only)
    now: 'Now',
    jsRound: 'JsRound',
    uShr: 'UShr',
    jsAdd: 'JsAdd', // JS `+` on two Any operands (numeric add or string concat)
    prop: 'Prop', // dynamic `.key` read on Any
    setProp: 'SetProp', // dynamic `.key` write on Any
    /** std-type extensions carrying JS semantics; only visible inside the `ccxt` package. */
    jsExtensions: {
        String: ['jsSlice', 'jsIndexOf', 'charAt', 'replaceFirst', 'trim', 'padStartWith', 'padEndWith', 'jsSplit'],
        ArrayList: ['jsSlice', 'jsIndexOf', 'indexOfAny', 'containsAny', 'jsJoin', 'joinAny', 'jsConcat', 'jsPop', 'jsShift'],
    },
} as const;
