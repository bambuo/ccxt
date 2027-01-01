// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// The JS-semantics core: every bridge between the dynamic `Any` world and Cangjie's static types
// the generated exchanges rely on (`CANGJIE_RUNTIME` in build/ir/printers/cangjie/types.ts).

package ccxt

import std.collection.*
import std.time.*
import std.sync.*

// libc snprintf/strtod are used by the minimal-roundtrip number formatter and parser below.
foreign func snprintf(str: CPointer<Byte>, size: UIntNative, format: CString, ...): Int32
foreign func strtod(nptr: CString, endptr: CPointer<CPointer<Byte>>): Float64

/** JS null/undefined travelling through an `Any` slot. */
public let NULL: Any = Option<Any>.None

/** Explicit JS `null` from source / JSON body (distinct from `undefined`/absent for serialization). */
public class JsonNullValue {}

public let JSON_NULL: Any = JsonNullValue()

/**
 * Unified structures print as `Dict`; the couple the IR types as a class because their TS
 * interface carries methods (`OrderBook.copy()`) are aliases of the same shape. The real
 * hand-written base can replace an alias with a class without touching generated code.
 */
public type OrderBook = WsOrderBook

public func IsNull(x: Any): Bool {
    if (x is JsonNullValue) { return true }
    if (x is Option<Any>) { return true }
    if (let Some(opt) <- (x as Option<String>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<Int64>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<Float64>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<Bool>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<Dict>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<Any>>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<String>>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<Dict>>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<Int64>>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<Float64>>)) { return opt.isNone() }
    if (let Some(opt) <- (x as Option<ArrayList<Bool>>)) { return opt.isNone() }
    false
}

/** JS truthiness: 0, NaN, "" and undefined/null are falsy; everything else is truthy. */
public func Truthy(x: Any): Bool {
    // `is` does not narrow in Cangjie: every check binds through `as` instead.
    if (let Some(v) <- (x as Bool)) { return v }
    if (let Some(v) <- (x as Int64)) { return v != 0 }
    if (let Some(v) <- (x as Float64)) { return v != 0.0 && !v.isNaN() }
    if (let Some(v) <- (x as String)) { return v.size > 0 }
    if (IsNull(x)) { return false }
    if (let Some(opt) <- (x as Option<Bool>)) {
        if (let Some(v) <- opt) { return v }
        return false
    }
    if (let Some(opt) <- (x as Option<Int64>)) {
        if (let Some(v) <- opt) { return v != 0 }
        return false
    }
    if (let Some(opt) <- (x as Option<Float64>)) {
        if (let Some(v) <- opt) { return v != 0.0 && !v.isNaN() }
        return false
    }
    if (let Some(opt) <- (x as Option<String>)) {
        if (let Some(v) <- opt) { return v.size > 0 }
        return false
    }
    true
}

/** JS `a === b` on two Any operands: numbers compare numerically across Int64/Float64. */
public func Eq(a: Any, b: Any): Bool {
    if (let Some(l) <- (a as Int64)) {
        if (let Some(r) <- (b as Int64)) { return l == r }
        if (let Some(r) <- (b as Float64)) { return Float64(l) == r }
        return false
    }
    if (let Some(l) <- (a as Float64)) {
        if (let Some(r) <- (b as Float64)) { return l == r }
        if (let Some(r) <- (b as Int64)) { return l == Float64(r) }
        return false
    }
    if (let Some(l) <- (a as String)) {
        if (let Some(r) <- (b as String)) { return l == r }
        return false
    }
    if (let Some(l) <- (a as Bool)) {
        if (let Some(r) <- (b as Bool)) { return l == r }
        return false
    }
    if (a is Option<Any> && b is Option<Any>) { return true } // both undefined/null
    // JS === on objects is reference identity; ccxt compares distinct dicts this way only to
    // detect "the same object", which distinct runtime instances never are here.
    false
}

public func Neq(a: Any, b: Any): Bool {
    !Eq(a, b)
}

// ---------------------------------------------------------------------------
// Numeric coercions (own parsers: nothing in std converts a JS-style number string)
// ---------------------------------------------------------------------------

/** JS `Number(string)`: trimmed, optional sign, digits, fraction, exponent; NaN when malformed.
 *  Syntax is validated here, then libc `strtod` supplies correctly-rounded decimal parsing. */
public func ParseFloat(s: String): Float64 {
    let bytes = s.toArray()
    var i = 0
    let n = bytes.size
    while (i < n && (bytes[i] == b' ' || bytes[i] == b'\t' || bytes[i] == b'\n' || bytes[i] == b'\r')) { i += 1 }
    var end = n
    while (end > i && (bytes[end - 1] == b' ' || bytes[end - 1] == b'\t' || bytes[end - 1] == b'\n' || bytes[end - 1] == b'\r')) { end -= 1 }
    if (i >= end) { return Float64.NaN }
    let start = i
    if (i < end && (bytes[i] == b'+' || bytes[i] == b'-')) {
        i += 1
    }
    var digits = 0
    while (i < end && bytes[i] >= b'0' && bytes[i] <= b'9') {
        i += 1
        digits += 1
    }
    if (i < end && bytes[i] == b'.') {
        i += 1
        while (i < end && bytes[i] >= b'0' && bytes[i] <= b'9') {
            i += 1
            digits += 1
        }
    }
    if (digits == 0) { return Float64.NaN }
    if (i < end && (bytes[i] == b'e' || bytes[i] == b'E')) {
        i += 1
        if (i < end && (bytes[i] == b'+' || bytes[i] == b'-')) {
            i += 1
        }
        var expDigits = 0
        while (i < end && bytes[i] >= b'0' && bytes[i] <= b'9') {
            i += 1
            expDigits += 1
        }
        if (expDigits == 0) { return Float64.NaN }
    }
    if (i != end) { return Float64.NaN }
    let raw = ArrayList<Byte>()
    var j = start
    while (j < end) {
        raw.add(bytes[j])
        j += 1
    }
    let text = String.fromUtf8(raw.toArray())
    var parsed: Float64 = Float64.NaN
    unsafe {
        let c = LibC.mallocCString(text)
        let endPtr = LibC.malloc<CPointer<Byte>>(count: 1)
        parsed = strtod(c, endPtr)
        LibC.free(endPtr)
        LibC.free(c)
    }
    parsed
}

/** JS `parseInt(string, 10)` without the radix quirks ccxt relies on: leading integer part. */
/** JS parseInt (radix 10): the TS `number` domain — Float64 — with the integer part only. */
public func ParseInt(s: String): Float64 {
    let parsed = ParseFloat(s)
    if (parsed.isNaN()) { return 0.0 }
    Float64(ToInt(parsed))
}

/** JS Number(x) on an Any operand. */
public func Num(x: Any): Float64 {
    if (let Some(v) <- (x as Int64)) { return Float64(v) }
    if (let Some(v) <- (x as Float64)) { return v }
    if (let Some(v) <- (x as String)) { return ParseFloat(v) }
    if (let Some(v) <- (x as Bool)) {
        if (v) { return 1.0 }
        return 0.0
    }
    // Nullable scalars travel as Option<T>; TS Number(undefined) is NaN and Number(value) unwraps.
    if (let Some(opt) <- (x as Option<Int64>)) {
        if (let Some(v) <- opt) { return Float64(v) }
        return Float64.NaN
    }
    if (let Some(opt) <- (x as Option<Float64>)) {
        if (let Some(v) <- opt) { return v }
        return Float64.NaN
    }
    if (let Some(opt) <- (x as Option<String>)) {
        if (let Some(v) <- opt) { return ParseFloat(v) }
        return Float64.NaN
    }
    if (let Some(opt) <- (x as Option<Bool>)) {
        if (let Some(v) <- opt) {
            if (v) { return 1.0 }
            return 0.0
        }
        return Float64.NaN
    }
    Float64.NaN
}

/** JS ToInteger: truncate towards zero; NaN/Infinity map to 0. */
public func ToInt(x: Any): Int64 {
    let v = Num(x)
    if (v.isNaN() || v.isInf()) { return 0 }
    if (v >= 9.2233720368547758e18) { return Int64.Max }
    if (v <= -9.2233720368547758e18) { return Int64.Min }
    if (v >= 0.0) {
        return Int64(v)
    }
    -Int64(-v)
}

// ---------------------------------------------------------------------------
// String rendering (JS Number.prototype.toString semantics, dtoa-lite)
// ---------------------------------------------------------------------------

/** printf-style formatting of one Float64 into a small fixed buffer. */
func FloatSnprintf(x: Float64, fmt: String): String {
    let buf = unsafe { LibC.malloc<Byte>(count: 64) }
    var n: Int32 = 0
    unsafe {
        let fmtC = LibC.mallocCString(fmt)
        n = snprintf(buf, 64, fmtC, x)
        LibC.free(fmtC)
    }
    var out = ""
    if (n > 0) {
        let raw = ArrayList<Byte>()
        var i: Int64 = 0
        while (i < Int64(n)) {
            unsafe { raw.add(buf.read(i)) }
            i += 1
        }
        out = String.fromUtf8(raw.toArray())
    }
    unsafe { LibC.free(buf) }
    out
}

/**
 * Shortest decimal `(digits, exponent)` that parses back to the same Float64 (JS Number#toString
 * digit selection). libc's correctly-rounded `%e` provides the nearest k-digit candidate; the
 * first k whose `ParseFloat` round-trips to `x` is the shortest representation.
 */
func ShortestDecimal(magnitude: Float64): (String, Int64) {
    var k = 0
    while (k <= 16) {
        let cand = FloatSnprintf(magnitude, "%.${k}e")
        if (ParseFloat(cand) == magnitude) {
            let eAt = cand.jsIndexOf("e")
            let mant = cand[0..eAt]
            var exponent: Int64 = 0
            if (eAt >= 0) {
                exponent = ToInt(ParseFloat(cand[(eAt + 1)..cand.size]))
            }
            var digits = ""
            for (b in mant.toArray()) {
                if (b >= b'0' && b <= b'9') {
                    digits = digits + Rune(UInt32(b)).toString()
                }
            }
            while (digits.size > 1 && digits[digits.size - 1] == b'0') {
                digits = digits[0..digits.size - 1]
            }
            return (digits, exponent)
        }
        k += 1
    }
    ("0", 0)
}

/** JS `String(number)`: shortest round-trip digits formatted per ECMA-262 Number::toString. */
public func FloatStr(x: Float64): String {
    if (x.isNaN()) { return "NaN" }
    if (x.isInf()) {
        if (x > 0.0) { return "Infinity" }
        return "-Infinity"
    }
    if (x == 0.0) { return "0" }
    var sign = ""
    var magnitude = x
    if (magnitude < 0.0) {
        sign = "-"
        magnitude = -magnitude
    }
    let (digits, exponent) = ShortestDecimal(magnitude)
    if (digits == "0") { return sign + "0" }
    let k = Int64(digits.size)
    let n = exponent + 1
    if (k <= n && n <= 21) {
        var out = digits
        var i = k
        while (i < n) {
            out = out + "0"
            i += 1
        }
        return sign + out
    }
    if (0 < n && n <= 21) {
        return sign + digits[0..n] + "." + digits[n..digits.size]
    }
    if (-6 < n && n <= 0) {
        var zeros = ""
        var i: Int64 = -n
        while (i > 0) {
            zeros = zeros + "0"
            i -= 1
        }
        return sign + "0." + zeros + digits
    }
    var mantissa = digits
    if (digits.size > 1) {
        mantissa = digits[0..1] + "." + digits[1..digits.size]
    }
    let expValue = n - 1
    let expSign = if (expValue < 0) { "-" } else { "+" }
    let expAbs = if (expValue < 0) { -expValue } else { expValue }
    sign + mantissa + "e" + expSign + expAbs.toString()
}

/** `1.234e-7` style scientific spelling of a positive magnitude. */
func ScientificStr(magnitude: Float64): String {
    let (digits, exponent) = ShortestDecimal(magnitude)
    var mantissa = digits
    if (digits.size > 1) {
        mantissa = digits[0..1] + "." + digits[1..digits.size]
    }
    let expSign = if (exponent < 0) { "-" } else { "+" }
    let expAbs = if (exponent < 0) { -exponent } else { exponent }
    mantissa + "e" + expSign + expAbs.toString()
}

/** JS `String(x)`. */
public func AnyToStr(x: Any): String {
    if (let Some(v) <- (x as String)) { return v }
    if (let Some(v) <- (x as Int64)) { return v.toString() }
    if (let Some(v) <- (x as Float64)) { return FloatStr(v) }
    if (let Some(v) <- (x as Bool)) {
        if (v) { return "true" }
        return "false"
    }
    // Boxed concrete Option<T> values (common when a typed list of nullable scalars reaches
    // AnyToStr through jsJoin): unwrap Some, render None as undefined.
    if (let Some(opt) <- (x as Option<String>)) {
        if (let Some(v) <- opt) { return v }
        return "undefined"
    }
    if (let Some(opt) <- (x as Option<Int64>)) {
        if (let Some(v) <- opt) { return v.toString() }
        return "undefined"
    }
    if (let Some(opt) <- (x as Option<Float64>)) {
        if (let Some(v) <- opt) { return FloatStr(v) }
        return "undefined"
    }
    if (let Some(opt) <- (x as Option<Bool>)) {
        if (let Some(v) <- opt) { return if (v) { "true" } else { "false" } }
        return "undefined"
    }
    if (x is Option<Any>) { return "undefined" }
    if (x is Dict) { return "[object Object]" }
    "undefined"
}

// ---------------------------------------------------------------------------
// Type reflection
// ---------------------------------------------------------------------------

public func TypeOf(x: Any): String {
    if (x is String) { return "string" }
    if (x is Int64 || x is Float64) { return "number" }
    if (x is Bool) { return "boolean" }
    if (x is Option<Any>) { return "undefined" }
    if (x is ArrayList<Any>) { return "object" }
    "object"
}

public func IsArr(x: Any): Bool {
    x is ArrayList<Any> || x is WsArrayLike
}

/**
 * A JSON/body array passed where the TS signature says `Dict` (implicit API endpoints such as
 * OKX `trade/batch-orders` take a list body). It is a `Dict` subclass so every request/sign
 * pipeline keeps its static type, but behaves as an array: `WsArrayLike.items()` feeds `AsArr`
 * and `JsonStringify`, runtime `IsArr` answers true, and `omit`/`isEmpty` preserve the shape.
 */
public class ListParams <: Dict & WsArrayLike {
    private let rawItems: ArrayList<Any>

    public init(items: ArrayList<Any>) {
        super()
        this.rawItems = items
    }

    public func items(): ArrayList<Any> {
        this.rawItems
    }

    public open func jsGet(k: String): Any {
        let own = super.jsGet(k)
        if (!IsNull(own)) { return own }
        let parsed = ParseFloat(k)
        if (!parsed.isNaN() && parsed == Float64(ToInt(parsed))) {
            let idx = ToInt(parsed)
            if (idx >= 0 && idx < this.rawItems.size) { return this.rawItems[idx] }
        }
        NULL
    }
}

/** JS `typeof x === 'object'`: Dict or ArrayList. */
public func IsObj(x: Any): Bool {
    x is Dict || x is ArrayList<Any> || x is WsArrayLike
}

public func IsInteger(x: Any): Bool {
    if (x is Int64) { return true }
    if (let Some(v) <- (x as Float64)) { return v == JsRound(v) }
    false
}

/** `.size` for a container whose static type is only known as Any. */
public func Size(x: Any): Int64 {
    if (let Some(v) <- (x as ArrayList<Any>)) { return v.size }
    if (let Some(v) <- (x as WsArrayLike)) { return v.items().size }
    if (let Some(v) <- (x as Dict)) { return v.keys().size }
    if (let Some(v) <- (x as String)) { return v.size }
    if (let Some(v) <- (x as ArrayList<String>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<Dict>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<Int64>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<Float64>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<Bool>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<ArrayList<String>>)) { return v.size }
    if (let Some(v) <- (x as ArrayList<ArrayList<Any>>)) { return v.size }
    // Nullable containers: generated code often reads `.length` on a `?List` / `?Dict` variable;
    // the Any bridge boxes the Option, so unwrap before measuring.
    if (let Some(opt) <- (x as Option<ArrayList<Any>>)) {
        if (let Some(v) <- opt) { return v.size }
        return 0
    }
    if (let Some(opt) <- (x as Option<ArrayList<String>>)) {
        if (let Some(v) <- opt) { return v.size }
        return 0
    }
    if (let Some(opt) <- (x as Option<ArrayList<Dict>>)) {
        if (let Some(v) <- opt) { return v.size }
        return 0
    }
    if (let Some(opt) <- (x as Option<Dict>)) {
        if (let Some(v) <- opt) { return v.keys().size }
        return 0
    }
    if (let Some(opt) <- (x as Option<String>)) {
        if (let Some(v) <- opt) { return v.size }
        return 0
    }
    0
}

// ---------------------------------------------------------------------------
// Bridges Any -> concrete (throw when the runtime shape does not match)
// ---------------------------------------------------------------------------

/**
 * A missing dict key reads as undefined in TS even when the annotation claims `Dict`
 * (e.g. `const opts: Dict = this.options['fetchMarkets']; if (opts !== undefined)`);
 * such values flow into `AsDict` and behave like an empty object here.
 */
public func AsDict(x: Any): Dict {
    if (IsNull(x)) { return Dict() }
    if (let Some(d) <- (x as Dict)) { return d }
    // A JSON array flowing through a `Dict`-annotated API response slot (ccxt APIs often type
    // list endpoints as Dict): keep the array shape behind the ListParams Dict subclass.
    if (let Some(like) <- (x as WsArrayLike)) { return ListParams(like.items()) }
    if (let Some(list) <- (x as ArrayList<Any>)) { return ListParams(list) }
    if (let Some(list) <- (x as ArrayList<String>)) { return ListParams(AnyList(list)) }
    if (let Some(list) <- (x as ArrayList<Dict>)) { return ListParams(AnyList(list)) }
    (x as Dict).getOrThrow()
}

/** `d[k]` read as a dict: missing key, null or a non-dict value all answer None. */
public func DictGetDict(d: Dict, k: String): ?Dict {
    if (let Some(v) <- d.get(k)) {
        if (let Some(found) <- (v as Dict)) { return Some(found) }
    }
    None
}

/** A list element that may arrive unwrapped (`Dict`) or boxed (`Option<Dict>`). */
public func AsDictOpt(x: Any): ?Dict {
    if (let Some(d) <- (x as Dict)) { return Some(d) }
    if (let Some(o) <- (x as Option<Dict>)) { return o }
    None
}

/** Same leniency as `AsDict`: a missing key annotated as an array reads as an empty array. */
public func AsArr(x: Any): ArrayList<Any> {
    if (IsNull(x)) { return ArrayList<Any>() }
    if (let Some(like) <- (x as WsArrayLike)) { return like.items() }
    if (let Some(list) <- (x as ArrayList<Any>)) { return list }
    // Typed generic lists (`Strings`, `Dict[]`, ...) cannot be cast to ArrayList<Any>
    // because Cangjie generics are invariant; unwrap the common element types.
    if (let Some(list) <- (x as ArrayList<String>)) {
        let out = ArrayList<Any>()
        for (item in list) { out.add(item) }
        return out
    }
    if (let Some(list) <- (x as ArrayList<Dict>)) {
        let out = ArrayList<Any>()
        for (item in list) { out.add(item) }
        return out
    }
    if (let Some(list) <- (x as ArrayList<Int64>)) {
        let out = ArrayList<Any>()
        for (item in list) { out.add(item) }
        return out
    }
    if (let Some(list) <- (x as ArrayList<Float64>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (x as ArrayList<Bool>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (x as ArrayList<ArrayList<String>>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (x as ArrayList<ArrayList<Any>>)) {
        return AnyList(list)
    }
    // A typed nullable list passed straight from a hand-written helper (`?Strings`, `?Dict[]`):
    // unwrap the Option instead of failing the cast to ArrayList<Any>.
    if (let Some(opt) <- (x as Option<ArrayList<Any>>)) {
        if (let Some(list) <- opt) { return list }
        return ArrayList<Any>()
    }
    if (let Some(opt) <- (x as Option<ArrayList<String>>)) {
        if (let Some(list) <- opt) { return AnyList(list) }
        return ArrayList<Any>()
    }
    if (let Some(opt) <- (x as Option<ArrayList<Dict>>)) {
        if (let Some(list) <- opt) { return AnyList(list) }
        return ArrayList<Any>()
    }
    if (let Some(opt) <- (x as Option<ArrayList<Int64>>)) {
        if (let Some(list) <- opt) { return AnyList(list) }
        return ArrayList<Any>()
    }
    if (let Some(opt) <- (x as Option<ArrayList<Float64>>)) {
        if (let Some(list) <- opt) { return AnyList(list) }
        return ArrayList<Any>()
    }
    if (let Some(opt) <- (x as Option<ArrayList<Bool>>)) {
        if (let Some(list) <- opt) { return AnyList(list) }
        return ArrayList<Any>()
    }
    ArrayList<Any>()
}

/** An `any[]` holding dictionaries, read as `Dict[]`. */
public func AsDictArr(x: Any): ArrayList<Dict> {
    let src = AsArr(x)
    let out = ArrayList<Dict>()
    for (e in src) {
        if (let Some(d) <- (e as Dict)) {
            out.add(d)
        } else if (let Some(row) <- (e as ArrayList<Any>)) {
            // An OHLCV row stored in a cache can flow through an object[] slot; wrap it so the
            // row can be read both as a dynamic list (WsArrayLike) and by numeric key.
            out.add(ListParams(row))
        } else if (let Some(like) <- (e as WsArrayLike)) {
            out.add(ListParams(like.items()))
        } else if (let Some(t) <- (e as (?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64))) {
            out.add(ListParams(wsOhlcvRowOf(t)))
        } else {
            out.add(AsDict(e))
        }
    }
    out
}

public func AsStrArr(x: Any): ArrayList<String> {
    let src = AsArr(x)
    let out = ArrayList<String>()
    for (e in src) {
        out.add(AsStr(e))
    }
    out
}

public func AsStr(x: Any): String {
    if (let Some(s) <- (x as String)) { return s }
    if (let Some(opt) <- (x as Option<String>)) {
        if (let Some(s) <- opt) { return s }
        return ""
    }
    (x as String).getOrThrow()
}

public func AsBool(x: Any): Bool {
    if (let Some(b) <- (x as Bool)) { return b }
    if (let Some(opt) <- (x as Option<Bool>)) {
        if (let Some(b) <- opt) { return b }
        return false
    }
    if (IsNull(x)) { return false }
    (x as Bool).getOrThrow()
}

/** Cangjie generics are invariant: rebuild a list element-wise as `ArrayList<Any>`. */
public func AnyList<T>(x: ArrayList<T>): ArrayList<Any> {
    let out = ArrayList<Any>()
    for (e in x) {
        out.add(e)
    }
    out
}

// ---------------------------------------------------------------------------
// Operators JS has and Cangjie does not
// ---------------------------------------------------------------------------

/** JS `+` on two Any operands: string concatenation when either side is a string. */
public func JsAdd(a: Any, b: Any): Any {
    if (a is String || b is String) { return AnyToStr(a) + AnyToStr(b) }
    if ((a is ArrayList<Any>) || (b is ArrayList<Any>)) { return "" }
    if (a is Option<Any> || b is Option<Any>) { return Float64.NaN }
    Float64(Num(a) + Num(b))
}

/** JS Math.round: half rounds towards +Infinity. */
public func JsRound(x: Float64): Float64 {
    if (x.isNaN() || x.isInf()) { return x }
    Float64(Int64(x + 0.5))
}

/** JS `??` where the left side travelled as Any. */
public func Coalesce(a: Any, d: Any): Any {
    if (IsNull(a)) {
        return d
    }
    a
}

/** JS `x >>> n`. */
public func UShr(x: Int64, n: Int64): Int64 {
    Int64(UInt64(x) >> UInt64(n))
}

/** Dynamic `.key` read on Any (a Dict underneath). */
public func Prop(x: Any, k: String): Any {
    if (let Some(d) <- (x as Dict)) { return d.jsGet(k) }
    if (let Some(ex) <- (x as Exchange)) { return ex.getProperty(ex, k, NULL) }
    if (let Some(c) <- (x as ArrayCache)) {
        if (k == "hashmap") { return c.hashmap }
    }
    if (let Some(c) <- (x as ArrayCacheByTimestamp)) {
        if (k == "hashmap") { return c.hashmap }
    }
    NULL
}

public func SetProp(x: Any, k: String, v: Any): Unit {
    if (let Some(d) <- (x as Dict)) {
        d.add(k, v)
        return
    }
    throw BadResponse("SetProp on a non-dict value")
}

/** Resolves a Future hidden behind Any; anything else passes through. */
/** `await Promise.all (xs)`: every element resolved, order preserved. The statement-level lowering
 * calls this as `AwaitAll ([alreadyResolvedList])` — that one wrapping shell is stripped here. */
public func AwaitAll(items: ArrayList<Any>): ArrayList<Any> {
    if (items.size == 1) {
        if (let Some(inner) <- (items[0] as ArrayList<Any>)) {
            return inner
        }
    }
    let out = ArrayList<Any>()
    for (i in 0..items.size) {
        out.add(Await(items[i]))
    }
    out
}

/** An Option widened to Any where `x ?? NULL` cannot stand (no Any expectation around it). */
public func OptToAny<T>(x: ?T): Any {
    if (let Some(v) <- x) {
        return v
    }
    NULL
}

/** `OptToAny` for a nullable typed list: normalise the list to ArrayList<Any> on entry. */
public func OptListToAny<T>(x: ?ArrayList<T>): Any {
    if (let Some(v) <- x) {
        return AnyList(v)
    }
    NULL
}

/** TS `undefined` sentinel in a Float64 slot (safeNumber2/parseNumber missing) -> JSON null/Any. */
public func FloatToAny(x: Float64): Any {
    if (x.isNaN()) { return NULL }
    x
}

/** TS `undefined` sentinel in a Float64 slot -> nullable Cangjie Option (NaN means missing). */
/** Any -> ?Float64 with JS Number() semantics (NULL/NaN -> None). */
public func AnyToOptFloat(x: Any): ?Float64 {
    if (IsNull(x)) { return None }
    let n = Num(x)
    if (n.isNaN()) { return None }
    Some(n)
}

/** Any -> ?Int64 with JS ToInteger semantics (NULL/NaN -> None). */
public func AnyToOptInt(x: Any): ?Int64 {
    if (IsNull(x)) { return None }
    let n = Num(x)
    if (n.isNaN()) { return None }
    Some(ToInt(n))
}

public func FloatToOpt(x: Float64): ?Float64 {
    if (x.isNaN()) { return None }
    Some(x)
}

/** Float-domain `%` (JS remainder semantics: sign of the dividend). */
public func JsMod(a: Float64, b: Float64): Float64 {
    if (b == 0.0 || a.isNaN() || b.isNaN() || a.isInf() || b.isInf()) {
        return Float64.NaN
    }
    a - b * Float64(ToInt(a / b))
}

public func Await<T>(x: T): T {
    x
}

/** `await` on an Any-typed expression: resolves a WebSocket FutureInterface when present. */
public func AwaitAny(x: Any): Any {
    if (let Some(f) <- (x as FutureInterface)) {
        return f.waitResult()
    }
    x
}


// ---------------------------------------------------------------------------
// Query-string encoding (TS functions/encode.ts stringifyWalk)
// ---------------------------------------------------------------------------

/** `numberToString` / JS `Number#toString` scientific-notation expansion (`1e-7` -> `0.0000001`). */
public func ExpandScientificString(input: String): String {
    let text = input.trim()
    var eAt = text.jsIndexOf("e")
    if (eAt < 0) { eAt = text.jsIndexOf("E") }
    if (eAt < 0) { return input }
    let mantissaRaw = text[0..eAt]
    let expText = text[(eAt + 1)..text.size]
    let expValue = ToInt(ParseFloat(expText))
    var negative = false
    var mantissa = mantissaRaw
    if (mantissa.size > 0 && mantissa.toArray()[0] == b'-') {
        negative = true
        mantissa = mantissa[1..mantissa.size]
    } else if (mantissa.size > 0 && mantissa.toArray()[0] == b'+') {
        mantissa = mantissa[1..mantissa.size]
    }
    let dot = mantissa.jsIndexOf(".")
    var digits = mantissa
    var dotPos: Int64 = Int64(mantissa.size)
    if (dot >= 0) {
        dotPos = dot
        digits = mantissa[0..dot] + mantissa[(dot + 1)..mantissa.size]
    }
    let shiftedDot = dotPos + expValue
    var out = ""
    if (shiftedDot <= 0) {
        var zeros = ""
        var i: Int64 = 0
        while (i < -shiftedDot) {
            zeros = zeros + "0"
            i += 1
        }
        out = "0." + zeros + digits
    } else if (shiftedDot >= Int64(digits.size)) {
        var zeros = ""
        var i: Int64 = 0
        while (i < shiftedDot - Int64(digits.size)) {
            zeros = zeros + "0"
            i += 1
        }
        out = digits + zeros
    } else {
        out = digits[0..shiftedDot] + "." + digits[shiftedDot..digits.size]
    }
    if (negative) { out = "-" + out }
    out
}

/** TS `numberToString`: numbers expand scientific notation; strings keep their text. */
public func FormatNumberToString(x: Any): String {
    if (let Some(s) <- (x as String)) { return s }
    if (let Some(i) <- (x as Int64)) { return i.toString() }
    if (let Some(f) <- (x as Float64)) {
        return ExpandScientificString(FloatStr(f))
    }
    AnyToStr(x)
}

/** TS `precisionFromString`: `"0.00010000"` -> 4, `"1e-4"` -> 4, `"1"` -> 0. */
public func PrecisionFromStringValue(s: String): Int64 {
    var exponentIndex = s.jsIndexOf("e")
    if (exponentIndex < 0) { exponentIndex = s.jsIndexOf("E") }
    if (exponentIndex >= 0) {
        return 0 - ToInt(ParseFloat(s[(exponentIndex + 1)..s.size]))
    }
    let bytes = s.toArray()
    let strLength = Int64(bytes.size)
    var dot: Int64 = -1
    var secondDot: Int64 = -1
    var lastNonZero: Int64 = -1
    var i: Int64 = 0
    while (i < strLength) {
        let c = bytes[i]
        if (c != b'0') {
            lastNonZero = i
            if (c == b'.') {
                if (dot < 0) {
                    dot = i
                } else if (secondDot < 0) {
                    secondDot = i
                }
            }
        }
        i += 1
    }
    if (dot < 0) { return 0 }
    let endIdx = if (secondDot < 0) { lastNonZero + 1 } else { secondDot }
    endIdx - dot - 1
}

func DecPow10(n: Int64): Float64 {
    var out = 1.0
    var i: Int64 = 0
    while (i < n) {
        out *= 10.0
        i += 1
    }
    out
}

func DecStripDecimals(value: String): String {
    if (value.jsIndexOf(".") < 0) { return value }
    var end = value.size
    while (end > 0 && value.toArray()[end - 1] == b'0') {
        end -= 1
    }
    if (end > 0 && value.toArray()[end - 1] == b'.') {
        end -= 1
    }
    let stripped = value[0..end]
    if (stripped == "") { return "0" }
    stripped
}

func DecPadDecimals(value: String, places: Int64): String {
    if (places <= 0) {
        let point = value.jsIndexOf(".")
        if (point < 0) { return value }
        return value[0..point]
    }
    let point = value.jsIndexOf(".")
    let whole = if (point < 0) { value } else { value[0..point] }
    let fraction = if (point < 0) { "" } else { value[(point + 1)..value.size] }
    var padded = fraction
    var i = Int64(fraction.size)
    while (i < places) {
        padded = padded + "0"
        i += 1
    }
    if (Int64(padded.size) > places) {
        padded = padded[0..places]
    }
    whole + "." + padded
}

// ---------------------------------------------------------------------------
// Time & JSON
// ---------------------------------------------------------------------------

/** JS Date.now(). */
public func Now(): Int64 {
    DateTime.now().toUnixTimeStamp().toMilliseconds()
}

/** Milliseconds -> ISO8601 UTC with milliseconds, JS `new Date(ms).toISOString()` (TS civil-from-days). */
public func Iso8601(ms: Int64): String {
    let seconds = ms / 1000
    let milliseconds = ms - seconds * 1000
    let timeOfDay = seconds - (seconds / 86400) * 86400
    let day = (seconds - timeOfDay) / 86400
    let z = day + 719468
    let era = z / 146097
    let doe = z - era * 146097
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
    let mp = (5 * doy + 2) / 153
    let dayOfMonth = doy - (153 * mp + 2) / 5 + 1
    let month = if (mp < 10) { mp + 3 } else { mp - 9 }
    let yearExact = yoe + era * 400
    let year = if (month <= 2) { yearExact + 1 } else { yearExact }
    let yearString = if (year > 9999) {
        "+" + year.toString().padStartWith(6, "0")
    } else if (year >= 1000) {
        year.toString()
    } else {
        year.toString().padStartWith(4, "0")
    }
    let hours = timeOfDay / 3600
    let minutesSeconds = timeOfDay - hours * 3600
    let minutes = minutesSeconds / 60
    let secondsOfMinute = minutesSeconds - minutes * 60
    yearString + "-" + month.toString().padStartWith(2, "0") + "-" + dayOfMonth.toString().padStartWith(2, "0") + "T" + hours.toString().padStartWith(2, "0") + ":" + minutes.toString().padStartWith(2, "0") + ":" + secondsOfMinute.toString().padStartWith(2, "0") + "." + milliseconds.toString().padStartWith(3, "0") + "Z"
}

/** ISO8601 -> milliseconds. std's RFC3339 parser takes neither fractional seconds nor a missing
 *  zone, so both are normalised here and the fraction is added back by hand. */
public func Parse8601(s: String): ?Int64 {
    var text = s.trim()
    if (text.size == 0) { return None }
    // Common venue spelling: "2026-04-03 20:07:58.823000" (space instead of T).
    let spaceAt = text.jsIndexOf(" ")
    if (spaceAt > 0) {
        text = text[0..spaceAt] + "T" + text[(spaceAt + 1)..text.size]
    }
    // Split off a fractional-second part (`.123...`) sitting right before an optional zone.
    var fraction: Float64 = 0.0
    let dot = text.jsIndexOf(".")
    if (dot > 0) {
        var end = dot + 1
        while (end < text.size) {
            let c = text.toArray()[end]
            if (c < b'0' || c > b'9') { break }
            end += 1
        }
        if (end > dot + 1) {
            fraction = ParseFloat("0" + text[dot..end])
            text = text[0..dot] + text[end..text.size]
        }
    }
    // Normalize a compact numeric zone at the tail ("+0000"/"-0500") to RFC3339 "+00:00".
    if (text.size >= 5) {
        let bytes = text.toArray()
        let sign = bytes[bytes.size - 5]
        if (sign == b'+' || sign == b'-') {
            var allDigits = true
            for (i in bytes.size - 4..bytes.size) {
                if (bytes[i] < b'0' || bytes[i] > b'9') {
                    allDigits = false
                    break
                }
            }
            if (allDigits) {
                let tail = text[text.size - 5..text.size]
                text = text[0..text.size - 5] + tail[0..3] + ":" + tail[3..5]
            }
        }
    }
    if (text.toArray()[text.size - 1] != b'Z' && text.jsIndexOf("+") < 0) {
        // A trailing `-HH:MM` zone also exists; detect it before defaulting to UTC.
        if (text.size < 6 || text.toArray()[text.size - 6] != b'-') {
            text = text + "Z"
        }
    }
    let parsed: ?Int64 = try {
        let dt = DateTime.parse(text, DateTimeFormat.RFC3339)
        Some(dt.toUnixTimeStamp().toMilliseconds())
    } catch (e: Exception) {
        None
    }
    if (let Some(ms) <- parsed) {
        return Some(ms + ToInt(fraction * 1000.0))
    }
    None
}

/** JSON: pending the stdx.encoding.json dependency decision — the shapes are stubbed out. */
// JsonParse / JsonStringify moved to json.cj (hand-rolled recursive descent).
// Digests (sha256/sha384/sha512/md5) moved to crypto.cj (pure-Cangjie implementations).

/** Fixed-width lowercase hex of the low `width` nibbles of `v`. */
public func HexOf(v: Int64, width: Int64): String {
    let digits = "0123456789abcdef"
    let out = StringBuilder()
    var i = width - 1
    while (i >= 0) {
        out.append(digits.charAt((v >> (i * 4)) & 0xF))
        i -= 1
    }
    out.toString()
}

/** Crypto algorithm identifiers the exchanges pass around as values. */
public let md5Algo: Any = "md5"
public let sha1Algo: Any = "sha1"
public let sha224Algo: Any = "sha224"
public let sha256Algo: Any = "sha256"
public let sha384Algo: Any = "sha384"
public let sha512Algo: Any = "sha512"
public let ripemd160Algo: Any = "ripemd160"
public let keccak: Any = "keccak"
public let ed25519: Any = "ed25519"
public let secp256k1: Any = "secp256k1"

var uuidCounter: Int64 = 0

/**
 * decimalToPrecision: port of ts/src/base/functions/number.ts `_decimalToPrecision`, keeping the
 * exact digit-buffer algorithm (DECIMAL_PLACES / SIGNIFICANT_DIGITS / TICK_SIZE x ROUND / TRUNCATE
 * x NO_PADDING / PAD_WITH_ZERO, negative precision, 36-digit tick quotient path).
 */
public func DecimalToPrecision(x: Any, roundingMode: Int64, precision: Any, countMode: Int64, paddingMode: Int64): ?String {
    if (IsNull(x)) { return Some("0") }
    Some(DecimalToPrecisionCore(x, roundingMode, precision, countMode, paddingMode))
}

func DecimalToPrecisionCore(x: Any, roundingMode: Int64, numPrecisionDigits: Any, countingMode: Int64, paddingMode: Int64): String {
    if (IsNull(numPrecisionDigits)) {
        throw Exception("decimalToPrecision: numPrecisionDigits should not be undefined")
    }
    var numPrecision: Float64 = Float64.NaN
    if (let Some(ps) <- (numPrecisionDigits as String)) {
        numPrecision = ParseFloat(ps)
    } else if (numPrecisionDigits is Int64 || numPrecisionDigits is Float64) {
        numPrecision = Num(numPrecisionDigits)
    } else {
        numPrecision = Num(numPrecisionDigits)
    }
    if (numPrecision.isNaN() || numPrecision.isInf()) {
        throw Exception("decimalToPrecision: numPrecisionDigits has an invalid number")
    }
    if (countingMode == TICK_SIZE) {
        if (!(numPrecision > 0.0)) {
            throw Exception("decimalToPrecision: negative or zero numPrecisionDigits can not be used with TICK_SIZE precisionMode")
        }
    } else if (Float64(ToInt(numPrecision)) != numPrecision) {
        throw Exception("decimalToPrecision: numPrecisionDigits must be an integer with DECIMAL_PLACES or SIGNIFICANT_DIGITS precisionMode")
    }
    if (!(roundingMode == ROUND || roundingMode == TRUNCATE)) {
        throw Exception("decimalToPrecision: invalid roundingMode provided")
    }
    if (!(countingMode == DECIMAL_PLACES || countingMode == SIGNIFICANT_DIGITS || countingMode == TICK_SIZE)) {
        throw Exception("decimalToPrecision: invalid countingMode provided")
    }
    if (!(paddingMode == NO_PADDING || paddingMode == PAD_WITH_ZERO)) {
        throw Exception("decimalToPrecision: invalid paddingMode provided")
    }
    if (numPrecision < 0.0) {
        let toNearest = DecPow10(-ToInt(numPrecision))
        if (roundingMode == ROUND) {
            let inner = ParseFloat(DecimalToPrecisionCore(Num(x) / toNearest, roundingMode, Int64(0), countingMode, paddingMode))
            return FloatStr(toNearest * inner)
        }
        if (roundingMode == TRUNCATE) {
            let xv = Num(x)
            return FloatStr(xv - JsMod(xv, toNearest))
        }
    }
    if (countingMode == TICK_SIZE) {
        let precisionDigitsString = DecimalToPrecisionCore(numPrecision, ROUND, Int64(22), DECIMAL_PLACES, NO_PADDING)
        let newNumPrecisionDigits = PrecisionFromStringValue(precisionDigitsString)
        if (roundingMode == TRUNCATE) {
            let tickString = ExpandScientificString(FloatStr(numPrecision))
            let xString = FormatNumberToString(x)
            let quotient = Precise.stringDiv(Option<String>.Some(xString), Option<String>.Some(tickString), 36)
            if (quotient.isNone()) { return "0" }
            let q = quotient.getOrThrow()
            let point = q.jsIndexOf(".")
            var ticks = if (point < 0) { q } else { q[0..point] }
            if (ticks == "" || ticks == "-") { ticks = "0" }
            var result = Precise.stringMul(Option<String>.Some(ticks), Option<String>.Some(tickString)) ?? "0"
            if (paddingMode == PAD_WITH_ZERO) {
                result = DecPadDecimals(result, newNumPrecisionDigits)
            } else {
                result = DecStripDecimals(result)
            }
            if (result == "-0") { return "0" }
            return result
        }
        var xv: Any = x
        let xNumber = Num(x)
        var missing = JsMod(xNumber, numPrecision)
        missing = ParseFloat(DecimalToPrecisionCore(missing, ROUND, Int64(8), DECIMAL_PLACES, NO_PADDING))
        let fpDigits: Int64 = if (newNumPrecisionDigits > 8) { newNumPrecisionDigits } else { 8 }
        let fpError = DecimalToPrecisionCore(missing / numPrecision, ROUND, fpDigits, DECIMAL_PLACES, NO_PADDING)
        if (PrecisionFromStringValue(fpError) != 0) {
            if (roundingMode == ROUND) {
                if (xNumber > 0.0) {
                    if (missing >= numPrecision / 2.0) {
                        xv = xNumber - missing + numPrecision
                    } else {
                        xv = xNumber - missing
                    }
                } else {
                    if (missing >= numPrecision / 2.0) {
                        xv = xNumber - missing
                    } else {
                        xv = xNumber - missing - numPrecision
                    }
                }
            }
        }
        return DecimalToPrecisionCore(xv, ROUND, newNumPrecisionDigits, DECIMAL_PLACES, paddingMode)
    }
    let str = ExpandScientificString(FormatNumberToString(x))
    let raw = str.toArray()
    let isNegative = raw.size > 0 && raw[0] == b'-'
    let strStart: Int64 = if (isNegative) { 1 } else { 0 }
    let strEnd = Int64(raw.size)
    var strDot: Int64 = 0
    while (strDot < strEnd) {
        if (raw[strDot] == b'.') { break }
        strDot += 1
    }
    let hasDot = strDot < strEnd
    let DOT = Int64(b'.')
    let ZERO = Int64(b'0')
    let ONE = ZERO + 1
    let FIVE = ZERO + 5
    let NINE = ZERO + 9
    let charsLen = (strEnd - strStart) + (if (hasDot) { 0 } else { 1 })
    let chars = ArrayList<Int64>()
    var ci0: Int64 = 0
    while (ci0 < charsLen) {
        chars.add(0)
        ci0 += 1
    }
    chars[0] = ZERO
    var afterDot = charsLen
    var digitsStart: Int64 = -1
    var digitsEnd: Int64 = -1
    var i: Int64 = 1
    var j: Int64 = strStart
    while (j < strEnd) {
        let c = Int64(raw[j])
        if (c == DOT) {
            afterDot = i
            i -= 1
        } else if (c < ZERO || c > NINE) {
            throw Exception("${str}: invalid number (contains an illegal character)")
        } else {
            chars[i] = c
            if (c != ZERO && digitsStart < 0) { digitsStart = i }
        }
        i += 1
        j += 1
    }
    if (digitsStart < 0) { digitsStart = 1 }
    var precisionStart: Int64 = if (countingMode == DECIMAL_PLACES) { afterDot } else { digitsStart }
    let pInt = Int64(numPrecision)
    var precisionEnd: Int64 = precisionStart + pInt
    digitsEnd = -1
    var allZeros = true
    var signNeeded = isNegative
    var memo: Int64 = 0
    var index: Int64 = charsLen - 1
    while (index >= 0) {
        var c = chars[index]
        if (index != 0) {
            c += memo
            if (index >= precisionStart + pInt) {
                let ceil = (roundingMode == ROUND) && (c >= FIVE) && !((c == FIVE) && (memo != 0))
                c = if (ceil) { NINE + 1 } else { ZERO }
            }
            if (c > NINE) {
                c = ZERO
                memo = 1
            } else {
                memo = 0
            }
        } else if (memo != 0) {
            c = ONE
        }
        chars[index] = c
        if (c != ZERO) {
            allZeros = false
            digitsStart = index
            if (digitsEnd < 0) { digitsEnd = index + 1 }
        }
        index -= 1
    }
    if (countingMode == SIGNIFICANT_DIGITS) {
        precisionStart = digitsStart
        precisionEnd = precisionStart + pInt
    }
    if (allZeros) { signNeeded = false }
    let readStart: Int64 = if ((digitsStart >= afterDot) || allZeros) { afterDot - 1 } else { digitsStart }
    let readEnd: Int64 = if (digitsEnd < afterDot) { afterDot } else { digitsEnd }
    let nSign: Int64 = if (signNeeded) { 1 } else { 0 }
    let nBeforeDot: Int64 = nSign + (afterDot - readStart)
    let nAfterDot: Int64 = if (readEnd - afterDot > 0) { readEnd - afterDot } else { 0 }
    let actualLength = readEnd - readStart
    let desiredLength = if (paddingMode == NO_PADDING) { actualLength } else { precisionEnd - readStart }
    let pad: Int64 = if (desiredLength - actualLength > 0) { desiredLength - actualLength } else { 0 }
    let padStart = nBeforeDot + 1 + nAfterDot
    let padEnd = padStart + pad
    let isInteger = (nAfterDot + pad) == 0
    let out = ArrayList<Byte>()
    if (signNeeded) { out.add(b'-') }
    var i1: Int64 = nSign
    var j1: Int64 = readStart
    while (i1 < nBeforeDot) {
        out.add(UInt8(chars[j1]))
        i1 += 1
        j1 += 1
    }
    if (!isInteger) { out.add(b'.') }
    i1 = nBeforeDot + 1
    j1 = afterDot
    while (i1 < padStart) {
        out.add(UInt8(chars[j1]))
        i1 += 1
        j1 += 1
    }
    i1 = padStart
    while (i1 < padEnd) {
        out.add(b'0')
        i1 += 1
    }
    let textOut = String.fromUtf8(out.toArray())
    if (textOut == "" || textOut == "-") { return "0" }
    textOut
}

// ---------------------------------------------------------------------------
// Rate limiter (TS ts/src/base/functions/throttle.ts, synchronous leaky bucket +
// optional rolling window; Mutex-protected because exchange methods run on spawn cores)
// ---------------------------------------------------------------------------

public class Throttler {
    private let lock = Mutex()
    public var rateLimit: Float64 = 2000.0
    public var rollingWindowSize: Float64 = 0.0
    public var algorithm: String = "leakyBucket"
    private var tokens: Float64 = 0.0
    private var lastTimestamp: Int64 = 0
    private var windowTimestamps: ArrayList<Int64> = ArrayList<Int64>()
    private var windowCosts: ArrayList<Float64> = ArrayList<Float64>()
    private var totalCost: Float64 = 0.0

    public init(rateLimit: Float64, rollingWindowSize: Float64, algorithm: String) {
        this.rateLimit = rateLimit
        this.rollingWindowSize = rollingWindowSize
        this.algorithm = algorithm
        this.lastTimestamp = Now()
    }

    /** No-op for rateLimit <= 0; otherwise block until the bucket admits `cost`. */
    public func throttle(cost: Float64): Unit {
        if (this.rateLimit <= 0.0) { return }
        var effectiveCost = cost
        if (effectiveCost.isNaN() || effectiveCost < 0.0) { effectiveCost = 1.0 }
        if (this.algorithm == "rollingWindow" && this.rollingWindowSize > 0.0) {
            this.throttleRollingWindow(effectiveCost)
            return
        }
        this.throttleLeakyBucket(effectiveCost)
    }

    private func throttleLeakyBucket(cost: Float64): Unit {
        synchronized(this.lock) {
            let refillPerMs = 1.0 / this.rateLimit
            var nowMs = Now()
            var elapsed = nowMs - this.lastTimestamp
            if (elapsed < 0) { elapsed = 0 }
            this.lastTimestamp = nowMs
            this.tokens = this.tokens + refillPerMs * Float64(elapsed)
            if (this.tokens > 1.0) { this.tokens = 1.0 }
            while (this.tokens < 0.0) {
                var waitMs = ToInt(-this.tokens / refillPerMs) + 1
                if (waitMs <= 0) { waitMs = 1 }
                sleep(Duration.millisecond * waitMs)
                nowMs = Now()
                elapsed = nowMs - this.lastTimestamp
                if (elapsed < 0) { elapsed = 0 }
                this.lastTimestamp = nowMs
                this.tokens = this.tokens + refillPerMs * Float64(elapsed)
                if (this.tokens > 1.0) { this.tokens = 1.0 }
            }
            this.tokens = this.tokens - cost
        }
    }

    private func throttleRollingWindow(cost: Float64): Unit {
        synchronized(this.lock) {
            let maxWeight = this.rollingWindowSize / this.rateLimit
            var nowMs = Now()
            while (true) {
                let cutOff = nowMs - Int64(this.rollingWindowSize)
                while (this.windowTimestamps.size > 0 && this.windowTimestamps[0] <= cutOff) {
                    this.windowTimestamps.remove(at: 0)
                    let oldCost = this.windowCosts[0]
                    this.windowCosts.remove(at: 0)
                    this.totalCost -= oldCost
                }
                if (this.windowTimestamps.size == 0) { this.totalCost = 0.0 }
                if (this.totalCost + cost <= maxWeight || this.windowTimestamps.size == 0) {
                    this.windowTimestamps.add(nowMs)
                    this.windowCosts.add(cost)
                    this.totalCost += cost
                    return
                }
                let earliest = this.windowTimestamps[0]
                let waitTime = (earliest + Int64(this.rollingWindowSize)) - nowMs
                if (waitTime > 0) {
                    sleep(Duration.millisecond * waitTime)
                }
                nowMs = Now()
            }
        }
    }
}
