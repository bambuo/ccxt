// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// EVM ABI encoder + EIP-712 TypedDataEncoder, ported from ts/src/base/functions/ethabi.ts so
// Exchange.ethAbiEncode / ethEncodeStructuredData match the TS/noble output byte for byte.

package ccxt

import std.collection.*
import std.math.numeric.BigInt

let ETH_BIG_ZERO: BigInt = BigInt.parse("0", radix: 10)
let ETH_BIG_ONE: BigInt = BigInt.parse("1", radix: 10)
let ETH_TWO_256: BigInt = ETH_BIG_ONE << 256

// ---------------------------------------------------------------------------
// String / scalar helpers
// ---------------------------------------------------------------------------

func ethIsSpaceByte(c: Byte): Bool {
    (c == b' ') || (c == b'\t') || (c == b'\n') || (c == b'\r')
}

func ethTrim(s: String): String {
    let b = s.toArray()
    var start: Int64 = 0
    var end: Int64 = b.size
    while (start < end && ethIsSpaceByte(b[start])) {
        start += 1
    }
    while (end > start && ethIsSpaceByte(b[end - 1])) {
        end -= 1
    }
    String.fromUtf8(b[start..end])
}

func ethIsDigits(s: String): Bool {
    if (s.size == 0) { return false }
    for (c in s.toArray()) {
        if (c < b'0' || c > b'9') { return false }
    }
    true
}

func ethIsHex(s: String): Bool {
    for (c in s.toArray()) {
        let ok = (c >= b'0' && c <= b'9') || (c >= b'a' && c <= b'f') || (c >= b'A' && c <= b'F')
        if (!ok) { return false }
    }
    true
}

func ethParseDecimal(s: String): Int64 {
    if (!ethIsDigits(s)) {
        throw Exception("ethabi: invalid number: " + s)
    }
    var v: Int64 = 0
    for (c in s.toArray()) {
        v = v * 10 + Int64(c - b'0')
    }
    v
}

func ethLastIndexOfByte(s: String, ch: Byte): Int64 {
    let b = s.toArray()
    var i = b.size - 1
    while (i >= 0) {
        if (b[i] == ch) { return i }
        i -= 1
    }
    -1
}

func ethBigFromHex(hex0: String): BigInt {
    var hex = hex0
    var i: Int64 = 0
    while (i < hex.size - 1 && hex.toArray()[i] == b'0') {
        i += 1
    }
    hex = hex[i..hex.size]
    if (hex.size == 0) { return ETH_BIG_ZERO }
    BigInt.parse(hex, radix: 16)
}

func ethBigFromDecimal(s0: String): BigInt {
    var s = s0
    var i: Int64 = 0
    while (i < s.size - 1 && s.toArray()[i] == b'0') {
        i += 1
    }
    s = s[i..s.size]
    if (s.size == 0) { return ETH_BIG_ZERO }
    BigInt.parse(s, radix: 10)
}

func ethToBigInt(v: Any, name: String): BigInt {
    if (let Some(b) <- (v as BigInt)) { return b }
    if (let Some(n) <- (v as Int64)) { return BigInt.parse(n.toString(), radix: 10) }
    if (let Some(f) <- (v as Float64)) {
        if (f.isNaN() || f.isInf()) {
            throw Exception("overflow (argument=\"" + name + "\")")
        }
        if (f != Float64(Int64(f))) {
            throw Exception("overflow (argument=\"" + name + "\")")
        }
        return BigInt.parse(Int64(f).toString(), radix: 10)
    }
    if (let Some(s0) <- (v as String)) {
        var s = ethTrim(s0)
        var negative = false
        if (s.startsWith("-")) {
            negative = true
            s = s[1..s.size]
        }
        var value: BigInt
        if (s.startsWith("0x") || s.startsWith("0X")) {
            let h = s[2..s.size]
            if (h.size == 0 || !ethIsHex(h)) {
                throw Exception("invalid BigNumberish value (argument=\"" + name + "\")")
            }
            value = ethBigFromHex(h)
        } else if (ethIsDigits(s)) {
            value = ethBigFromDecimal(s)
        } else {
            throw Exception("invalid BigNumberish value (argument=\"" + name + "\")")
        }
        if (negative) { return ETH_BIG_ZERO - value }
        return value
    }
    if (let Some(b) <- (v as Array<Byte>)) {
        return BigIntFromBytesUnsigned(b)
    }
    throw Exception("invalid BigNumberish value (argument=\"" + name + "\")")
}

func ethToBytes(v: Any, name: String): Array<Byte> {
    if (let Some(b) <- (v as Array<Byte>)) { return b }
    if (let Some(s) <- (v as String)) {
        var h = s
        if (h.startsWith("0x")) { h = h[2..h.size] }
        if (h.size % 2 != 0) {
            throw Exception("invalid BytesLike " + name)
        }
        if (!ethIsHex(h)) {
            throw Exception("invalid BytesLike value (argument=\"" + name + "\")")
        }
        return HexToBytes(h)
    }
    throw Exception("invalid BytesLike value (argument=\"" + name + "\")")
}

func ethWord(n: BigInt): Array<Byte> {
    var r = n % ETH_TWO_256
    if (r < ETH_BIG_ZERO) { r = r + ETH_TWO_256 }
    secpBigToBytes32(r)
}

func ethBigOfSize(n: Int64): BigInt {
    BigInt.parse(n.toString(), radix: 10)
}

func ethCheckAddress(a0: Any): String {
    if (!(a0 is String)) {
        throw Exception("invalid address (argument=\"address\")")
    }
    let a = AnyToStr(a0)
    var h = a
    if (h.startsWith("0x")) { h = h[2..h.size] }
    if (h.size != 40 || !ethIsHex(h)) {
        throw Exception("invalid address (argument=\"address\")")
    }
    let lower = h.toAsciiLower()
    if (h != lower && h != h.toAsciiUpper()) {
        // mixed case: must be a valid EIP-55 checksum
        let hash = BytesToHex(Keccak256(lower.toArray()))
        let hb = h.toArray()
        let lb = lower.toArray()
        let out = ArrayList<Byte>()
        for (i in 0..40) {
            let nib = HexNibble(hash[i])
            let c = lb[i]
            if (nib >= 8 && c >= b'a' && c <= b'z') {
                out.add(UInt8(Int64(c) - 32))
            } else {
                out.add(c)
            }
        }
        let cs = String.fromUtf8(out.toArray())
        if (cs != h) {
            throw Exception("bad address checksum (argument=\"address\")")
        }
    }
    lower
}

func ethToValueList(v: Any): ArrayList<Any> {
    if (let Some(l) <- (v as ArrayList<Any>)) { return l }
    throw Exception("ethabi: expected array value")
}

func ethConcatBytes(parts: ArrayList<Array<Byte>>): Array<Byte> {
    var total: Int64 = 0
    for (p in parts) {
        total += p.size
    }
    let out = Array<Byte>(total, repeat: 0)
    var off: Int64 = 0
    for (p in parts) {
        for (i in 0..p.size) {
            out[off + i] = p[i]
        }
        off += p.size
    }
    out
}

// ---------------------------------------------------------------------------
// ABI types
// ---------------------------------------------------------------------------

class EthAbiType {
    var kind: String = ""
    var bits: Int64 = 0
    var len: Int64 = -1
    var inner: ?EthAbiType = None
    var comps: ArrayList<EthAbiType> = ArrayList<EthAbiType>()

    init(kind: String) {
        this.kind = kind
    }
}

func ethParseType(text0: String): EthAbiType {
    let text = ethTrim(text0)
    if (text.endsWith("]")) {
        let idx = ethLastIndexOfByte(text, b'[')
        if (idx >= 0) {
            let lenText = text[(idx + 1)..(text.size - 1)]
            var arrLen: Int64 = -1
            if (lenText.size > 0) {
                arrLen = ethParseDecimal(lenText)
            }
            let ty = EthAbiType("array")
            ty.inner = Some(ethParseType(text[0..idx]))
            ty.len = arrLen
            return ty
        }
    }
    var t = text
    if (t.startsWith("tuple(")) {
        t = t[5..t.size]
    }
    if (t.startsWith("(")) {
        if (!t.endsWith(")")) {
            throw Exception("ethabi: invalid type: " + text)
        }
        let ty = EthAbiType("tuple")
        let content = t[1..(t.size - 1)]
        let bytes = content.toArray()
        var depth: Int64 = 0
        var start: Int64 = 0
        for (i in 0..bytes.size) {
            let c = bytes[i]
            if (c == b'(') { depth += 1 }
            if (c == b')') { depth -= 1 }
            if (c == b',' && depth == 0) {
                ty.comps.add(ethParseType(content[start..i]))
                start = i + 1
            }
        }
        if (start < content.size) {
            ty.comps.add(ethParseType(content[start..content.size]))
        }
        return ty
    }
    if (t.startsWith("uint") || t.startsWith("int")) {
        let isUint = t.startsWith("uint")
        let prefixLen: Int64 = if (isUint) { 4 } else { 3 }
        let rest = t[prefixLen..t.size]
        if (rest.size == 0 || ethIsDigits(rest)) {
            let bits = if (rest.size == 0) { 256 } else { ethParseDecimal(rest) }
            if (bits <= 0 || bits % 8 != 0 || bits > 256) {
                throw Exception("ethabi: invalid " + t)
            }
            let ty = EthAbiType(if (isUint) { "uint" } else { "int" })
            ty.bits = bits
            return ty
        }
    }
    if (t == "address") { return EthAbiType("address") }
    if (t == "bool") { return EthAbiType("bool") }
    if (t == "string") { return EthAbiType("string") }
    if (t == "bytes") { return EthAbiType("bytes") }
    if (t.startsWith("bytes") && t.size > 5 && ethIsDigits(t[5..t.size])) {
        let n = ethParseDecimal(t[5..t.size])
        if (n < 1 || n > 32) {
            throw Exception("ethabi: invalid " + t)
        }
        let ty = EthAbiType("fixedbytes")
        ty.len = n
        return ty
    }
    throw Exception("ethabi: invalid type: " + text)
}

func ethIsDynamic(ty: EthAbiType): Bool {
    if (ty.kind == "string" || ty.kind == "bytes") { return true }
    if (ty.kind == "array") {
        if (ty.len == -1) { return true }
        return ethIsDynamic(ty.inner.getOrThrow())
    }
    if (ty.kind == "tuple") {
        for (c in ty.comps) {
            if (ethIsDynamic(c)) { return true }
        }
        return false
    }
    false
}

func ethPadRight32(b: Array<Byte>): Array<Byte> {
    let rem = b.size % 32
    if (rem == 0) { return b }
    let out = Array<Byte>(b.size + (32 - rem), repeat: 0)
    for (i in 0..b.size) {
        out[i] = b[i]
    }
    out
}

func ethEncodeOne(ty: EthAbiType, v: Any): Array<Byte> {
    if (ty.kind == "uint") {
        let n = ethToBigInt(v, "value")
        if (n < ETH_BIG_ZERO || n >= (ETH_BIG_ONE << ty.bits)) {
            throw Exception("value out-of-bounds")
        }
        return ethWord(n)
    }
    if (ty.kind == "int") {
        let n = ethToBigInt(v, "value")
        let lim = ETH_BIG_ONE << (ty.bits - 1)
        let negLim = ETH_BIG_ZERO - lim
        if (n < negLim || n >= lim) {
            throw Exception("value out-of-bounds")
        }
        return ethWord(n)
    }
    if (ty.kind == "address") {
        let lower = ethCheckAddress(v)
        return ethWord(ethBigFromHex(lower))
    }
    if (ty.kind == "bool") {
        if (Truthy(v)) { return ethWord(ETH_BIG_ONE) }
        return ethWord(ETH_BIG_ZERO)
    }
    if (ty.kind == "fixedbytes") {
        let b = ethToBytes(v, "value")
        if (b.size != ty.len) {
            throw Exception("incorrect data length")
        }
        return ethPadRight32(b)
    }
    if (ty.kind == "bytes") {
        let b = ethToBytes(v, "value")
        let parts = ArrayList<Array<Byte>>()
        parts.add(ethWord(ethBigOfSize(b.size)))
        parts.add(ethPadRight32(b))
        return ethConcatBytes(parts)
    }
    if (ty.kind == "string") {
        let b = AnyToStr(v).toArray()
        let parts = ArrayList<Array<Byte>>()
        parts.add(ethWord(ethBigOfSize(b.size)))
        parts.add(ethPadRight32(b))
        return ethConcatBytes(parts)
    }
    if (ty.kind == "array") {
        let vals = ethToValueList(v)
        if (ty.len != -1 && vals.size != ty.len) {
            throw Exception("array length mismatch")
        }
        let inner = ty.inner.getOrThrow()
        let types = ArrayList<EthAbiType>()
        for (i in 0..vals.size) {
            types.add(inner)
        }
        let body = ethEncodeTuple(types, vals)
        if (ty.len == -1) {
            let parts = ArrayList<Array<Byte>>()
            parts.add(ethWord(ethBigOfSize(vals.size)))
            parts.add(body)
            return ethConcatBytes(parts)
        }
        return body
    }
    if (ty.kind == "tuple") {
        let vals = ethToValueList(v)
        return ethEncodeTuple(ty.comps, vals)
    }
    throw Exception("ethabi: unknown type kind " + ty.kind)
}

func ethEncodeTuple(types: ArrayList<EthAbiType>, values: ArrayList<Any>): Array<Byte> {
    if (types.size != values.size) {
        throw Exception("types/values length mismatch")
    }
    let heads = ArrayList<Array<Byte>>()
    let tailFlags = ArrayList<Bool>()
    let tails = ArrayList<Array<Byte>>()
    var headLen: Int64 = 0
    for (i in 0..types.size) {
        let enc = ethEncodeOne(types[i], values[i])
        if (ethIsDynamic(types[i])) {
            tailFlags.add(true)
            heads.add(Array<Byte>(0, repeat: 0))
            tails.add(enc)
            headLen += 32
        } else {
            tailFlags.add(false)
            heads.add(enc)
            tails.add(Array<Byte>(0, repeat: 0))
            headLen += enc.size
        }
    }
    var tailOff = headLen
    let out = ArrayList<Array<Byte>>()
    for (i in 0..types.size) {
        if (tailFlags[i]) {
            out.add(ethWord(ethBigOfSize(tailOff)))
            tailOff += tails[i].size
        } else {
            out.add(heads[i])
        }
    }
    for (i in 0..types.size) {
        if (tailFlags[i]) {
            out.add(tails[i])
        }
    }
    ethConcatBytes(out)
}

public func EthAbiEncode(typesAny: ArrayList<Any>, values: ArrayList<Any>): Array<Byte> {
    let types = ArrayList<EthAbiType>()
    for (t in typesAny) {
        types.add(ethParseType(AnyToStr(t)))
    }
    ethEncodeTuple(types, values)
}

// ---------------------------------------------------------------------------
// EIP-712 TypedDataEncoder
// ---------------------------------------------------------------------------

func ethStrList(v: Any): ArrayList<String> {
    if (let Some(l) <- (v as ArrayList<String>)) { return l }
    throw Exception("ethabi: internal list")
}

func ethListContains(list: ArrayList<String>, item: String): Bool {
    for (x in list) {
        if (x == item) { return true }
    }
    false
}

func ethBaseTypeName(t: String): String {
    let idx = t.jsIndexOf("[")
    if (idx < 0) { return t }
    t[0..idx]
}

func ethWalkLinks(name: String, links: Dict, found: ArrayList<String>): Unit {
    if (ethListContains(found, name)) { return }
    found.add(name)
    for (c in ethStrList(links.jsGet(name))) {
        ethWalkLinks(c, links, found)
    }
}

func ethSortStrings(list: ArrayList<String>): Unit {
    var i: Int64 = 1
    while (i < list.size) {
        let key = list[i]
        var j = i - 1
        while (j >= 0 && (list[j] > key)) {
            list[j + 1] = list[j]
            j -= 1
        }
        list[j + 1] = key
        i += 1
    }
}

class EthTypedDataEncoder {
    var types: Dict = Dict()
    var primaryType: String = ""
    var fullTypes: Dict = Dict()
    var links: Dict = Dict()

    init(types: Dict) {
        let names = ArrayList<String>()
        for (name in types.keys()) {
            names.add(name)
            let fields = ArrayList<Any>()
            let raw = types.jsGet(name)
            if (let Some(list) <- (raw as ArrayList<Any>)) {
                for (f in list) {
                    if (let Some(fd) <- (f as Dict)) {
                        fields.add(Dict([("name", fd.jsGet("name")), ("type", fd.jsGet("type"))]))
                    }
                }
            }
            this.types.add(name, fields)
        }
        let parents = Dict()
        for (name in names) {
            this.links.add(name, ArrayList<String>())
            parents.add(name, ArrayList<String>())
        }
        for (name in names) {
            let seen = ArrayList<String>()
            let fields = ethValueListOf(this.types.jsGet(name))
            for (f in fields) {
                let fd = AsDict(f)
                let fname = AnyToStr(fd.jsGet("name"))
                if (ethListContains(seen, fname)) {
                    throw Exception("duplicated struct field " + fname)
                }
                seen.add(fname)
                let base = ethBaseTypeName(AnyToStr(fd.jsGet("type")))
                if (base == name) {
                    throw Exception("circular type reference to " + name)
                }
                if (this.types.contains(base)) {
                    ethStrList(parents.jsGet(base)).add(name)
                    ethStrList(this.links.jsGet(name)).add(base)
                }
            }
        }
        let primary = ArrayList<String>()
        for (name in names) {
            if (ethStrList(parents.jsGet(name)).size == 0) {
                primary.add(name)
            }
        }
        if (primary.size == 0) {
            throw Exception("missing primary type")
        }
        if (primary.size > 1) {
            throw Exception("ambiguous primary types or unused types: " + primary.jsJoin(", "))
        }
        this.primaryType = primary[0]
        for (name in names) {
            let found = ArrayList<String>()
            ethWalkLinks(name, this.links, found)
            let deps = ArrayList<String>()
            for (d in found) {
                if (d != name && !ethListContains(deps, d)) {
                    deps.add(d)
                }
            }
            ethSortStrings(deps)
            let ordered = ArrayList<String>()
            ordered.add(name)
            for (d in deps) {
                ordered.add(d)
            }
            var full = ""
            for (t in ordered) {
                let fields = ethValueListOf(this.types.jsGet(t))
                var fstr = ""
                for (i in 0..fields.size) {
                    let fd = AsDict(fields[i])
                    if (i > 0) { fstr += "," }
                    fstr += AnyToStr(fd.jsGet("type")) + " " + AnyToStr(fd.jsGet("name"))
                }
                full += t + "(" + fstr + ")"
            }
            this.fullTypes.add(name, full)
        }
    }

    public func encodeType(name: String): String {
        if (!this.fullTypes.contains(name)) {
            throw Exception("unknown type: " + name)
        }
        AnyToStr(this.fullTypes.jsGet(name))
    }

    public func encodeData(typeName: String, value: Any): String {
        if (typeName.endsWith("]")) {
            let idx = ethLastIndexOfByte(typeName, b'[')
            if (idx >= 0) {
                let baseType = typeName[0..idx]
                let lenText = typeName[(idx + 1)..(typeName.size - 1)]
                var fixedLen: Int64 = -1
                if (lenText.size > 0) {
                    if (!ethIsDigits(lenText)) {
                        throw Exception("unknown type: " + typeName)
                    }
                    fixedLen = ethParseDecimal(lenText)
                }
                let elems = ethValueListOf(value)
                if (fixedLen != -1 && elems.size != fixedLen) {
                    throw Exception("array length mismatch")
                }
                let parts = ArrayList<Array<Byte>>()
                for (e in elems) {
                    let r = this.encodeData(baseType, e)
                    if (this.fullTypes.contains(baseType)) {
                        parts.add(Keccak256(ethToBytes(r, "value")))
                    } else {
                        parts.add(ethToBytes(r, "value"))
                    }
                }
                return "0x" + BytesToHex(Keccak256(ethConcatBytes(parts)))
            }
        }
        if (this.types.contains(typeName)) {
            let typeHash = Keccak256(this.encodeType(typeName).toArray())
            let fields = ethValueListOf(this.types.jsGet(typeName))
            let parts = ArrayList<Array<Byte>>()
            parts.add(typeHash)
            for (f in fields) {
                let fd = AsDict(f)
                let fname = AnyToStr(fd.jsGet("name"))
                let ftype = AnyToStr(fd.jsGet("type"))
                let fv = ethTypedFieldValue(value, fname)
                let r = this.encodeData(ftype, fv)
                if (this.fullTypes.contains(ftype)) {
                    parts.add(Keccak256(ethToBytes(r, "value")))
                } else {
                    parts.add(ethToBytes(r, "value"))
                }
            }
            return "0x" + BytesToHex(ethConcatBytes(parts))
        }
        if (typeName.startsWith("uint") || typeName.startsWith("int")) {
            let isUint = typeName.startsWith("uint")
            let prefixLen: Int64 = if (isUint) { 4 } else { 3 }
            let rest = typeName[prefixLen..typeName.size]
            if (rest.size == 0 || ethIsDigits(rest)) {
                let width = if (rest.size == 0) { 0 } else { ethParseDecimal(rest) }
                if (width == 0 || width % 8 != 0 || width > 256) {
                    throw Exception("invalid numeric width (EIP-712 requires explicit width)")
                }
                let n = ethToBigInt(value, typeName)
                if (isUint) {
                    if (n < ETH_BIG_ZERO || n >= (ETH_BIG_ONE << width)) {
                        throw Exception("value out-of-bounds for " + typeName)
                    }
                } else {
                    let lim = ETH_BIG_ONE << (width - 1)
                    let negLim = ETH_BIG_ZERO - lim
                    if (n < negLim || n >= lim) {
                        throw Exception("value out-of-bounds for " + typeName)
                    }
                }
                return "0x" + BytesToHex(ethWord(n))
            }
        }
        if (typeName.startsWith("bytes") && typeName.size > 5 && ethIsDigits(typeName[5..typeName.size])) {
            let w = ethParseDecimal(typeName[5..typeName.size])
            if (w == 0 || w > 32) {
                throw Exception("invalid bytes width")
            }
            let b = ethToBytes(value, "value")
            if (b.size != w) {
                throw Exception("invalid length for " + typeName)
            }
            return "0x" + BytesToHex(ethPadRight32(b))
        }
        if (typeName == "address") {
            let lower = ethCheckAddress(value)
            return "0x" + BytesToHex(ethWord(ethBigFromHex(lower)))
        }
        if (typeName == "bool") {
            if (Truthy(value)) {
                return "0x" + BytesToHex(ethWord(ETH_BIG_ONE))
            }
            return "0x" + BytesToHex(ethWord(ETH_BIG_ZERO))
        }
        if (typeName == "bytes") {
            return "0x" + BytesToHex(Keccak256(ethToBytes(value, "value")))
        }
        if (typeName == "string") {
            return "0x" + BytesToHex(Keccak256(AnyToStr(value).toArray()))
        }
        throw Exception("unknown type: " + typeName)
    }

    public func hashStruct(name: String, value: Any): String {
        "0x" + BytesToHex(Keccak256(ethToBytes(this.encodeData(name, value), "value")))
    }
}

func ethValueListOf(v: Any): ArrayList<Any> {
    if (let Some(l) <- (v as ArrayList<Any>)) { return l }
    throw Exception("ethabi: expected list")
}

func ethTypedFieldValue(value: Any, name: String): Any {
    if (let Some(d) <- (value as Dict)) {
        return d.jsGet(name)
    }
    throw Exception("EIP-712: expected object value for field " + name)
}

public func EthHashDomain(domain: Dict): String {
    let fieldTypes = Dict([("name", "string"), ("version", "string"), ("chainId", "uint256"), ("verifyingContract", "address"), ("salt", "bytes32")])
    let names = ArrayList<String>(["name", "version", "chainId", "verifyingContract", "salt"])
    let fields = ArrayList<Any>()
    for (name in names) {
        if (domain.contains(name)) {
            let v = domain.jsGet(name)
            if (!IsNull(v)) {
                fields.add(Dict([("name", name), ("type", fieldTypes.jsGet(name))]))
            }
        }
    }
    for (k in domain.keys()) {
        if (!fieldTypes.contains(k)) {
            throw Exception("invalid typed-data domain key: " + k)
        }
    }
    let types = Dict([("EIP712Domain", fields)])
    let enc = EthTypedDataEncoder(types)
    enc.hashStruct("EIP712Domain", domain)
}

/** EIP-712 digest as a 0x-prefixed hex string: 0x1901 || hashDomain || hashStruct. */
public func EthTypedDataEncode(domain: Dict, messageTypes: Dict, messageData: Any): String {
    let enc = EthTypedDataEncoder(messageTypes)
    let domainHash = EthHashDomain(domain)
    let structHash = enc.hashStruct(enc.primaryType, messageData)
    "0x1901" + domainHash[2..domainHash.size] + structHash[2..structHash.size]
}
