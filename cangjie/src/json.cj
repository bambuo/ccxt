// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// JSON for the dynamic `Any` world: `Dict` for objects, `ArrayList<Any>` for arrays, `String`
// / `Float64` / `Bool` for scalars, `NULL` for JSON null. Hand-rolled recursive descent — the
// stdx `encoding.json` binding would drag the whole stdx native stack in for what ccxt needs
// (parse exchange payloads, stringify request bodies).

package ccxt

import std.collection.*

// ---------------------------------------------------------------------------
// JsonParse
// ---------------------------------------------------------------------------

class JsonCursor {
    let bytes: Array<Byte>
    var pos: Int64 = 0

    init(text: String) {
        this.bytes = text.toArray()
    }

    func peek(): Byte {
        this.bytes[this.pos]
    }

    func advance(): Byte {
        let b = this.bytes[this.pos]
        this.pos += 1
        b
    }

    func eat(token: String): Bool {
        let tokenBytes = token.toArray()
        if (this.pos + tokenBytes.size > this.bytes.size) { return false }
        var i = 0
        while (i < tokenBytes.size) {
            if (this.bytes[this.pos + i] != tokenBytes[i]) { return false }
            i += 1
        }
        this.pos += tokenBytes.size
        true
    }

    func skipWs(): Unit {
        while (this.pos < this.bytes.size) {
            let b = this.bytes[this.pos]
            if (b == b' ' || b == b'\t' || b == b'\n' || b == b'\r') {
                this.pos += 1
            } else {
                break
            }
        }
    }

    func atEnd(): Bool {
        this.pos >= this.bytes.size
    }
}

func jsonParseValue(cur: JsonCursor): Any {
    cur.skipWs()
    if (cur.atEnd()) { throw Exception("JsonParse: unexpected end of input") }
    let b = cur.peek()
    if (b == b'{') { return jsonParseObject(cur) }
    if (b == b'[') { return jsonParseArray(cur) }
    if (b == b'"') { return jsonParseString(cur) }
    if (b == b't') {
        if (cur.eat("true")) { return true }
        throw Exception("JsonParse: invalid literal at ${cur.pos.toString()}")
    }
    if (b == b'f') {
        if (cur.eat("false")) { return false }
        throw Exception("JsonParse: invalid literal at ${cur.pos.toString()}")
    }
    if (b == b'n') {
        if (cur.eat("null")) { return NULL }
        throw Exception("JsonParse: invalid literal at ${cur.pos.toString()}")
    }
    jsonParseNumber(cur)
}

func jsonParseObject(cur: JsonCursor): Dict {
    let dict = Dict()
    cur.advance() // '{'
    cur.skipWs()
    if (!cur.atEnd() && cur.peek() == b'}') {
        cur.advance()
        return dict
    }
    while (true) {
        cur.skipWs()
        if (cur.atEnd() || cur.peek() != b'"') { throw Exception("JsonParse: object key expected") }
        let key = jsonParseString(cur)
        cur.skipWs()
        if (cur.atEnd() || cur.advance() != b':') { throw Exception("JsonParse: ':' expected") }
        let value = jsonParseValue(cur)
        dict.add(key, value)
        cur.skipWs()
        if (cur.atEnd()) { throw Exception("JsonParse: unterminated object") }
        let sep = cur.advance()
        if (sep == b'}') { return dict }
        if (sep != b',') { throw Exception("JsonParse: ',' or '}' expected") }
    }
    // unreachable: the loop only exits through `return`
    throw Exception("JsonParse: unterminated object")
}

func jsonParseArray(cur: JsonCursor): ArrayList<Any> {
    let list = ArrayList<Any>()
    cur.advance() // '['
    cur.skipWs()
    if (!cur.atEnd() && cur.peek() == b']') {
        cur.advance()
        return list
    }
    while (true) {
        let value = jsonParseValue(cur)
        list.add(value)
        cur.skipWs()
        if (cur.atEnd()) { throw Exception("JsonParse: unterminated array") }
        let sep = cur.advance()
        if (sep == b']') { return list }
        if (sep != b',') { throw Exception("JsonParse: ',' or ']' expected") }
    }
    // unreachable: the loop only exits through `return`
    throw Exception("JsonParse: unterminated array")
}

func jsonParseString(cur: JsonCursor): String {
    cur.advance() // '"'
    let out = ArrayList<Byte>()
    while (!cur.atEnd()) {
        let b = cur.advance()
        if (b == b'"') {
            return String.fromUtf8(out.toArray())
        }
        if (b == b'\\') {
            if (cur.atEnd()) { break }
            let esc = cur.advance()
            if (esc == b'n') { out.add(b'\n') }
            else if (esc == b't') { out.add(b'\t') }
            else if (esc == b'r') { out.add(b'\r') }
            else if (esc == b'b') { out.add(8) }
            else if (esc == b'f') { out.add(12) }
            else if (esc == b'/') { out.add(b'/') }
            else if (esc == b'\\') { out.add(b'\\') }
            else if (esc == b'"') { out.add(b'"') }
            else if (esc == b'u') {
                // \uXXXX — surrogate pairs join into one code point
                var code: UInt32 = 0
                var i = 0
                while (i < 4) {
                    if (cur.atEnd()) { throw Exception("JsonParse: bad \\u escape") }
                    let h = cur.advance()
                    var digit: UInt32 = 0xFFFF
                    if (h >= b'0' && h <= b'9') { digit = UInt32(h - b'0') }
                    else if (h >= b'a' && h <= b'f') { digit = UInt32(h - b'a') + 10 }
                    else if (h >= b'A' && h <= b'F') { digit = UInt32(h - b'A') + 10 }
                    else { throw Exception("JsonParse: bad \\u escape") }
                    code = code * 16 + digit
                    i += 1
                }
                if (code >= 0xD800 && code <= 0xDBFF) {
                    // high surrogate: expect \uDC00-\uDFFF next
                    if (cur.atEnd() || cur.advance() != b'\\' || cur.atEnd() || cur.advance() != b'u') {
                        throw Exception("JsonParse: lone surrogate")
                    }
                    var low: UInt32 = 0
                    var j = 0
                    while (j < 4) {
                        if (cur.atEnd()) { throw Exception("JsonParse: bad \\u escape") }
                        let h2 = cur.advance()
                        var digit2: UInt32 = 0xFFFF
                        if (h2 >= b'0' && h2 <= b'9') { digit2 = UInt32(h2 - b'0') }
                        else if (h2 >= b'a' && h2 <= b'f') { digit2 = UInt32(h2 - b'a') + 10 }
                        else if (h2 >= b'A' && h2 <= b'F') { digit2 = UInt32(h2 - b'A') + 10 }
                        else { throw Exception("JsonParse: bad \\u escape") }
                        low = low * 16 + digit2
                        j += 1
                    }
                    code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00)
                }
                let rune = Rune(code)
                let runeBytes = rune.toString().toArray()
                for (rb in runeBytes) {
                    out.add(rb)
                }
            }
            else { throw Exception("JsonParse: bad escape") }
        } else {
            out.add(b)
        }
    }
    throw Exception("JsonParse: unterminated string")
}

func jsonParseNumber(cur: JsonCursor): Float64 {
    let start = cur.pos
    if (!cur.atEnd() && cur.peek() == b'-') { cur.advance() }
    while (!cur.atEnd()) {
        let b = cur.peek()
        if ((b >= b'0' && b <= b'9') || b == b'.' || b == b'e' || b == b'E' || b == b'+' || b == b'-') {
            cur.advance()
        } else {
            break
        }
    }
    let raw = String.fromUtf8(cur.bytes[start..cur.pos])
    let value = ParseFloat(raw)
    if (value.isNaN()) { throw Exception("JsonParse: invalid number '${raw}'") }
    value
}

/** JSON text → dynamic value (Dict / ArrayList<Any> / String / Float64 / Bool / NULL). */
public func JsonParse(text: String): Any {
    let cur = JsonCursor(text)
    let value = jsonParseValue(cur)
    cur.skipWs()
    if (!cur.atEnd()) { throw Exception("JsonParse: trailing characters") }
    value
}

// ---------------------------------------------------------------------------
// JsonStringify
// ---------------------------------------------------------------------------

func jsonEscape(s: String, out: ArrayList<Byte>): Unit {
    out.add(b'"')
    for (b in s.toArray()) {
        if (b == b'"') {
            out.add(b'\\')
            out.add(b'"')
        } else if (b == b'\\') {
            out.add(b'\\')
            out.add(b'\\')
        } else if (b == b'\n') {
            out.add(b'\\')
            out.add(b'n')
        } else if (b == b'\t') {
            out.add(b'\\')
            out.add(b't')
        } else if (b == b'\r') {
            out.add(b'\\')
            out.add(b'r')
        } else if (Int64(b) < 0x20) {
            // control characters: \u00XX with the hex digits high-to-low
            out.add(b'\\')
            out.add(b'u')
            out.add(b'0')
            out.add(b'0')
            let hex = "0123456789abcdef".toArray()
            let code = Int64(b)
            out.add(hex[code / 16])
            out.add(hex[code % 16])
        } else {
            out.add(b)
        }
    }
    out.add(b'"')
}

func jsonEmit(out: ArrayList<Byte>, text: String): Unit {
    for (b in text.toArray()) {
        out.add(b)
    }
}

func jsonStringifyValue(value: Any, out: ArrayList<Byte>, includeNulls: Bool): Unit {
    if (IsNull(value)) {
        jsonEmit(out, "null")
        return
    }
    if (let Some(bv) <- (value as Bool)) {
        if (bv) { jsonEmit(out, "true") } else { jsonEmit(out, "false") }
        return
    }
    if (let Some(n) <- (value as Int64)) {
        jsonEmit(out, n.toString())
        return
    }
    if (let Some(f) <- (value as Float64)) {
        jsonEmit(out, FloatStr(f))
        return
    }
    if (let Some(s) <- (value as String)) {
        jsonEscape(s, out)
        return
    }
    if (let Some(list) <- (value as ArrayList<Any>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(like) <- (value as WsArrayLike)) {
        let list = like.items()
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<Float64>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<Int64>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<String>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<Bool>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<Dict>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<ArrayList<Float64>>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(list) <- (value as ArrayList<ArrayList<Dict>>)) {
        out.add(b'[')
        for (i in 0..list.size) {
            if (i > 0) { out.add(b',') }
            jsonStringifyValue(list[i], out, includeNulls)
        }
        out.add(b']')
        return
    }
    if (let Some(dict) <- (value as Dict)) {
        out.add(b'{')
        var first = true
        for (k in dict.keys()) {
            let item = dict.jsGet(k)
            if (IsNull(item) && !(item is JsonNullValue) && !includeNulls) { continue }
            if (!first) { out.add(b',') }
            first = false
            jsonEscape(k, out)
            out.add(b':')
            jsonStringifyValue(item, out, includeNulls)
        }
        out.add(b'}')
        return
    }
    throw Exception("JsonStringify: unsupported value type ${TypeOf(value)}")
}

/** Dynamic value -> JSON text (TS JSON.stringify: NULL object properties are omitted). */
public func JsonStringify(value: Any, params: Any): String {
    let out = ArrayList<Byte>()
    jsonStringifyValue(value, out, false)
    String.fromUtf8(out.toArray())
}

/** Dynamic value -> JSON text keeping NULL as explicit `null` (TS jsonStringifyWithNull). */
public func JsonStringifyWithNull(value: Any): String {
    let out = ArrayList<Byte>()
    jsonStringifyValue(value, out, true)
    String.fromUtf8(out.toArray())
}

/** True when the parsed tree contains a float beyond JS Number.MAX_SAFE_INTEGER. */
public func HasUnsafeJsonInteger(value: Any): Bool {
    if (let Some(f) <- (value as Float64)) {
        return f > 9007199254740991.0 || f < -9007199254740991.0
    }
    if (let Some(d) <- (value as Dict)) {
        for (k in d.keys()) {
            if (HasUnsafeJsonInteger(d.jsGet(k))) { return true }
        }
        return false
    }
    if (let Some(l) <- (value as ArrayList<Any>)) {
        for (item in l) {
            if (HasUnsafeJsonInteger(item)) { return true }
        }
    }
    false
}

/**
 * Port of TS `onJsonResponse`: wraps JSON number tokens after a key's colon (`:"123...,`) in
 * quotes so a reparse preserves their exact source digits (double parsing would round >2^53).
 */
public func QuoteJsonNumbers(text: String): String {
    let b = text.toArray()
    let n = b.size
    let out = ArrayList<Byte>()
    var i: Int64 = 0
    while (i < n) {
        if (i + 1 < n && b[i] == b'"' && b[i + 1] == b':') {
            var j = i + 2
            var seen = false
            while (j < n) {
                let c = b[j]
                if ((c >= b'0' && c <= b'9') || c == b'+' || c == b'-' || c == b'.' || c == b'e' || c == b'E') {
                    j += 1
                    seen = true
                } else {
                    break
                }
            }
            if (seen && j < n && (b[j] == b',' || b[j] == b'}')) {
                out.add(b'"')
                out.add(b':')
                out.add(b'"')
                var k = i + 2
                while (k < j) {
                    out.add(b[k])
                    k += 1
                }
                out.add(b'"')
                i = j
                continue
            }
        }
        out.add(b[i])
        i += 1
    }
    String.fromUtf8(out.toArray())
}

/**
 * TS `parseJson` with `quoteJsonNumbers`: plain parse first; only a payload carrying a number
 * beyond 2^53 takes the slow requote-and-reparse path.
 */
public func ParseJsonPrecise(text: String): Any {
    let parsed = JsonParse(text)
    if (HasUnsafeJsonInteger(parsed)) {
        return JsonParse(QuoteJsonNumbers(text))
    }
    parsed
}

/** TS WS Client `message.replace(/:(\d{15,}),/g, ':"$1",')`: quote long integer values only. */
public func QuoteWsLongIntegers(text: String): String {
    let b = text.toArray()
    let n = b.size
    let out = ArrayList<Byte>()
    var i: Int64 = 0
    while (i < n) {
        if (b[i] == b':') {
            var j = i + 1
            var digits: Int64 = 0
            while (j < n && b[j] >= b'0' && b[j] <= b'9') {
                j += 1
                digits += 1
            }
            if (digits >= 15 && j < n && b[j] == b',') {
                out.add(b':')
                out.add(b'"')
                var k = i + 1
                while (k < j) {
                    out.add(b[k])
                    k += 1
                }
                out.add(b'"')
                out.add(b',')
                i = j + 1
                continue
            }
        }
        out.add(b[i])
        i += 1
    }
    String.fromUtf8(out.toArray())
}
