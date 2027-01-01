// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Smoke test for the runtime core. Run via: bash cangjie/scripts/selftest.sh (see cangjie/README.md).

package ccxt

import std.collection.*
import std.math.numeric.BigInt

func expect(name: String, actual: String, expected: String): Int64 {
    if (actual != expected) {
        println("FAIL ${name}: expected '${expected}', got '${actual}'")
        return 1
    }
    0
}

func expect(name: String, actual: ?String, expected: String): Int64 {
    expect(name, actual ?? "", expected)
}

func expectBool(name: String, actual: Bool, expected: Bool): Int64 {
    expect(name, actual.toString(), expected.toString())
}

func expectNum(name: String, actual: Float64, expected: Float64): Int64 {
    expect(name, FloatStr(actual), FloatStr(expected))
}

/** URL-safety probe: true when assertFetchableUrl rejects the URL. */
func urlRejected(url: String): Bool {
    try {
        assertFetchableUrl(url)
        false
    } catch (_: Exception) {
        true
    }
}

/** WebSocket URL-safety probe. */
func wsUrlRejected(url: String): Bool {
    try {
        assertWsUrl(url)
        false
    } catch (_: Exception) {
        true
    }
}

// DER builders for the synthetic key fixtures (test-only keys constructed from constants).
func testDerLen(n: Int64): Array<Byte> {
    if (n < 0x80) {
        return [UInt8(n)]
    }
    let raw = ArrayList<Byte>()
    var v = n
    while (v > 0) {
        raw.add(UInt8(v & 0xff))
        v = v >> 8
    }
    let out = ArrayList<Byte>()
    out.add(UInt8(0x80 + raw.size))
    var i = raw.size - 1
    while (i >= 0) {
        out.add(raw[i])
        i -= 1
    }
    out.toArray()
}

func testDerTlv(tag: Int64, content: Array<Byte>): Array<Byte> {
    let out = ArrayList<Byte>()
    out.add(UInt8(tag))
    for (b in testDerLen(content.size)) {
        out.add(b)
    }
    for (b in content) {
        out.add(b)
    }
    out.toArray()
}

func testDerSeq(parts: ArrayList<Array<Byte>>): Array<Byte> {
    let content = ArrayList<Byte>()
    for (p in parts) {
        for (b in p) {
            content.add(b)
        }
    }
    testDerTlv(0x30, content.toArray())
}

func testDerSeq2(a: Array<Byte>, b: Array<Byte>): Array<Byte> {
    let parts = ArrayList<Array<Byte>>()
    parts.add(a)
    parts.add(b)
    testDerSeq(parts)
}

func testDerSeq3(a: Array<Byte>, b: Array<Byte>, c: Array<Byte>): Array<Byte> {
    let parts = ArrayList<Array<Byte>>()
    parts.add(a)
    parts.add(b)
    parts.add(c)
    testDerSeq(parts)
}

func testDerSeq4(a: Array<Byte>, b: Array<Byte>, c: Array<Byte>, d: Array<Byte>): Array<Byte> {
    let parts = ArrayList<Array<Byte>>()
    parts.add(a)
    parts.add(b)
    parts.add(c)
    parts.add(d)
    testDerSeq(parts)
}

func testDerInt(v: BigInt): Array<Byte> {
    var bytes = v.toBytes()
    if (bytes.size == 0) {
        bytes = [UInt8(0)]
    }
    if (bytes.size == 1 && bytes[0] == 0) {
        return testDerTlv(0x02, bytes)
    }
    let out = ArrayList<Byte>()
    if ((bytes[0] & 0x80) != 0) {
        out.add(0)
    }
    for (b in bytes) {
        out.add(b)
    }
    testDerTlv(0x02, out.toArray())
}

func testDerOid(hex: String): Array<Byte> {
    testDerTlv(0x06, HexToBytes(hex))
}

func testPem(label: String, der: Array<Byte>): String {
    "-----BEGIN ${label}-----\n" + Base64Encode(der) + "\n-----END ${label}-----\n"
}

func testRepeatStr(s: String, n: Int64): String {
    var out = ""
    var i = 0
    while (i < n) {
        out += s
        i += 1
    }
    out
}

/** Recursively sorts Dict keys so structural JSON comparisons are key-order independent. */
func canonicalValue(x: Any): Any {
    if (let Some(d) <- (x as Dict)) {
        let keys = ArrayList<String>(d.keys())
        var swapped = true
        while (swapped) {
            swapped = false
            var idx = 1
            while (idx < keys.size) {
                if (keys[idx - 1] > keys[idx]) {
                    let tmp = keys[idx - 1]
                    keys[idx - 1] = keys[idx]
                    keys[idx] = tmp
                    swapped = true
                }
                idx += 1
            }
        }
        let out = Dict()
        for (k in keys) {
            out.add(k, canonicalValue(d.jsGet(k)))
        }
        return out
    }
    if (let Some(list) <- (x as ArrayList<Any>)) {
        let out = ArrayList<Any>()
        for (v in list) {
            out.add(canonicalValue(v))
        }
        return out
    }
    x
}

/** Structural equality over `Dict`/`ArrayList`/scalars via canonical JSON (NULL properties omitted). */
func expectJson(name: String, actual: Any, expected: Any): Int64 {
    expect(name, JsonStringify(canonicalValue(actual), NULL), JsonStringify(canonicalValue(expected), NULL))
}

/** Row (`[price, amount, ...]`) of one order-book side, read through the WsArrayLike bridge. */
func bookLevelRow(book: WsOrderBook, side: String, level: Int64): ArrayList<Any> {
    AsArr(AsArr(book.jsGet(side)).jsGet(level))
}

func bookLevelText(book: WsOrderBook, side: String, level: Int64, index: Int64): String {
    AnyToStr(bookLevelRow(book, side, level).jsGet(index))
}

/** True when `handleHttpStatusCode` throws for the given status. */
func httpStatusThrows(xs: Exchange, code: Int64): Bool {
    try {
        xs.handleHttpStatusCode(code, "reason", "url", "GET", "body")
        false
    } catch (_: Exception) {
        true
    }
}

/** Convenience around `Exchange.decimalToPrecision` for TS-derived vectors. */
func expectDp(name: String, xs: Exchange, x: String, roundingMode: Int64, precision: Any, countMode: Int64, paddingMode: Int64, expected: String): Int64 {
    let actual = xs.decimalToPrecision(x, roundingMode, precision, countMode, paddingMode).getOrThrow()
    expect(name, actual, expected)
}

/** Convenience around `Exchange.precisionFromString` for TS-derived vectors. */
func expectPfs(name: String, xs: Exchange, s: String, expected: Int64): Int64 {
    expect(name, xs.precisionFromString(Some(s)).getOrThrow().toString(), expected.toString())
}

/** Tiny Exchange subclass with deterministic fake unified methods for base-helper tests. */
class SelftestExchange <: Exchange {
    public init() {
        super()
    }

    public open func fetchTime(params: Dict): Future<?Int64> {
        return spawn {
            Some(Int64(1000))
        }
    }

    public open func fetchTrades(symbol: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            let rows = ArrayList<Dict>()
            var s: Int64 = 0
            if (let Some(v) <- since) {
                s = v
            }
            var i: Int64 = 0
            while (i < 2) {
                let ts = s + i
                rows.add(Dict([("id", ts.toString()), ("timestamp", ts)]))
                i += 1
            }
            rows
        }
    }

    public open func fetchOHLCV(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>> {
        return spawn {
            let rows = ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>()
            var s: Int64 = 0
            if (let Some(v) <- since) {
                s = v
            }
            rows.add((Some(Float64(s)), Some(1.0), Some(2.0), Some(0.5), Some(1.5), Some(10.0)))
            rows
        }
    }

    public open func webGetRestApi(params: Dict): Future<String> {
        return spawn {
            "prefix {\"k\":1} suffix"
        }
    }

    public open func parseOrder(order: Dict, market: ?Dict): Dict {
        order
    }

    public open func parseTransaction(transaction: Dict, currency: ?Dict): Dict {
        transaction
    }

    public open func parseTransfer(transfer: Dict, currency: ?Dict): Dict {
        transfer
    }

    public open func parseLedgerEntry(item: Dict, currency: ?Dict): Dict {
        item
    }

    public open func parseWsTrade(trade: Any, market: ?Dict): Dict {
        AsDict(trade)
    }
}

main(): Int64 {
    var failed = 0
    // Dict: insertion order, copy, merge, missing-key read, remove.
    let d = Dict([("b", 2), ("a", 1)])
    d.add("c", 3)
    d.add("a", 9) // overwrite keeps position
    failed += expect("dict.keys", d.keys().jsJoin(","), "b,a,c")
    failed += expect("dict.read", AnyToStr(d.jsGet("a")), "9")
    failed += expect("dict.missing", IsNull(d.jsGet("zzz")).toString(), "true")
    let copy = Dict(d)
    copy.add("b", 20)
    failed += expectNum("dict.copy", Num(d.jsGet("b")), 2.0)
    failed += expectNum("dict.copy2", Num(copy.jsGet("b")), 20.0)
    d.remove("a")
    failed += expectBool("dict.remove", d.contains("a"), false)
    failed += expect("dict.orderAfterRemove", d.keys().jsJoin(","), "b,c")
    // Truthy / Eq.
    failed += expectBool("truthy.0", Truthy(0), false)
    failed += expectBool("truthy.str", Truthy(""), false)
    failed += expectBool("truthy.null", Truthy(NULL), false)
    failed += expectBool("truthy.neg", Truthy(-1), true)
    failed += expectBool("eq.num", Eq(1, 1.0), true)
    failed += expectBool("eq.str", Eq("a", "a"), true)
    failed += expectBool("eq.null", Eq(NULL, NULL), true)
    failed += expectBool("eq.mixed", Eq("1", 1), false)
    // Parsers.
    failed += expectNum("num.str", Num("  -12.5e1 "), -125.0)
    failed += expectBool("num.bad", Num("abc").isNaN(), true)
    failed += expectNum("toint.trunc", Float64(ToInt(-9.9)), -9.0)
    // FloatStr: JS number formatting.
    failed += expect("float.int", FloatStr(5.0), "5")
    failed += expect("float.frac", FloatStr(0.1), "0.1")
    failed += expect("float.price", FloatStr(33143.91), "33143.91")
    failed += expect("float.neg", FloatStr(-0.5), "-0.5")
    failed += expect("float.exp", FloatStr(1e-7), "1e-7")
    // String extensions.
    failed += expectNum("str.indexOf", Float64("hello".jsIndexOf("ll")), 2.0)
    failed += expectNum("str.indexOf.miss", Float64("hello".jsIndexOf("xy")), -1.0)
    failed += expect("str.slice", "hello".jsSlice(1, 3), "el")
    failed += expect("str.slice.neg", "hello".jsSlice(-3), "llo")
    failed += expect("str.split", "a,b,c".jsSplit(",").jsJoin("|"), "a|b|c")
    failed += expect("str.replaceFirst", "a-a".replaceFirst("a", "b"), "b-a")
    failed += expect("str.trim", "  x ".trim(), "x")
    failed += expect("str.pad", "7".padStartWith(3, "0"), "007")
    // ArrayList extensions.
    let list = ArrayList<Int64>()
    list.add(10)
    list.add(20)
    list.add(30)
    failed += expectNum("arr.index", Float64(list.jsIndexOf(20)), 1.0)
    failed += expect("arr.join", list.jsJoin("-"), "10-20-30")
    failed += expect("arr.slice", list.jsSlice(1).jsJoin(","), "20,30")
    failed += expectNum("arr.pop", Num(list.jsPop()), 30.0)
    failed += expectNum("arr.size", Float64(list.size), 2.0)
    // Errors: the registry behind exceptions-string dictionaries.
    let err = ErrorFactoryOf("OrderNotFound", "oops")
    failed += expectBool("err.isOrderNotFound", err is OrderNotFound, true)
    failed += expectBool("err.isInvalidOrder", err is InvalidOrder, true)
    failed += expectBool("err.isNetwork", err is NetworkError, false)
    // Time.
    let iso = Iso8601(1700000000123)
    failed += expect("time.iso", iso, "2023-11-14T22:13:20.123Z")
    failed += expectNum("time.parse", Float64(Parse8601("2023-11-14T22:13:20.123Z").getOrThrow()), 1700000000123.0)
    failed += expectNum("time.parseCompactZone", Float64(Parse8601("2024-03-13T10:59:59+0000").getOrThrow()), 1710327599000.0)
    failed += expectNum("time.parseNegCompactZone", Float64(Parse8601("2024-03-13T05:59:59-0500").getOrThrow()), 1710327599000.0)
    // Precise: decimal-string arithmetic (paymium+ use stringMul/… for fees & precision).
    failed += expect("precise.add", Precise.stringAdd("1.1", "2.2").getOrThrow(), "3.3")
    failed += expect("precise.addNeg", Precise.stringAdd("-1.5", "0.25").getOrThrow(), "-1.25")
    failed += expect("precise.sub", Precise.stringSub("10", "0.001").getOrThrow(), "9.999")
    failed += expect("precise.mul", Precise.stringMul("1.1", "2.2").getOrThrow(), "2.42")
    failed += expect("precise.mulBig", Precise.stringMul("123456789", "987654321").getOrThrow(), "121932631112635269")
    failed += expect("precise.mulNeg", Precise.stringMul("-0.5", "0.5").getOrThrow(), "-0.25")
    failed += expect("precise.div", Precise.stringDiv("10", "4", 4).getOrThrow(), "2.5")
    failed += expect("precise.divRepeat", Precise.stringDiv("1", "3", 6).getOrThrow(), "0.333333")
    failed += expect("precise.divTrunc", Precise.stringDiv("7", "2", 0).getOrThrow(), "3")
    failed += expect("precise.divWide", Precise.stringDiv("100", "16", 3).getOrThrow(), "6.25")
    failed += expectBool("precise.gt", Precise.stringGt("0.3", "0.29"), true)
    failed += expectBool("precise.lt", Precise.stringLt("-2", "-1"), true)
    failed += expectBool("precise.eq", Precise.stringEq("1.50", "1.5"), true)
    failed += expectBool("precise.gtScale", Precise.stringGt("0.5", "0"), true)
    failed += expectBool("precise.ltScale", Precise.stringLt("0.05", "0"), false)
    failed += expectBool("precise.gtNeg", Precise.stringGt("-2", "-10"), true)
    failed += expectBool("precise.eqScale", Precise.stringEq("2.0", "2"), true)
    failed += expect("precise.subZero", Precise.stringSub("0.000258796", "0").getOrThrow(), "0.000258796")
    failed += expect("precise.subZero2", Precise.stringSub("10", "0").getOrThrow(), "10")
    failed += expectBool("precise.ltZeroFraction", Precise.stringLt("0", "0.000062"), true)
    failed += expectBool("precise.ltZeroFraction2", Precise.stringLt("0.00013", "0"), false)
    failed += expectBool("precise.ltUndefined", Precise.stringLt(Option<String>.None, "1"), false)
    failed += expectBool("precise.gtUndefined", Precise.stringGt("1", Option<String>.None), false)
    failed += expectBool("precise.addUndefined", Precise.stringAdd(Option<String>.None, "1").isNone(), true)
    failed += expectBool("runtime.optListToAny", AsArr(OptListToAny(Some(ArrayList<String>(["a", "b"])))).size == 2, true)
    failed += expect("anyToStr.optStr", AnyToStr(Some("abc")), "abc")
    failed += expect("anyToStr.optNoneStr", AnyToStr(Option<String>.None), "undefined")
    failed += expect("precise.mod", Precise.stringMod("10", "3").getOrThrow(), "1")
    // JSON: parse.
    let jsonText = "{\"a\": 1, \"b\": [true, null, \"x\"], \"c\": \"é\", \"n\": -2.5e2}"
    let jsonDoc = AsDict(JsonParse(jsonText))
    failed += expect("json.num", AnyToStr(jsonDoc.jsGet("a")), "1")
    failed += expect("json.negExp", AnyToStr(jsonDoc.jsGet("n")), "-250")
    failed += expectBool("json.str", (jsonDoc.jsGet("c") as String).getOrThrow() == "é", true)
    let jsonArr = AsArr(jsonDoc.jsGet("b"))
    failed += expectBool("json.arrLen", jsonArr.size == 3, true)
    failed += expectBool("json.arrBool", (jsonArr[0] as Bool).getOrThrow(), true)
    failed += expectBool("json.arrNull", IsNull(jsonArr[1]), true)
    failed += expect("json.arrStr", AnyToStr(jsonArr[2]), "x")
    // JSON: escapes (control chars, \uXXXX, surrogate pairs).
    failed += expectBool("json.escNewline", (JsonParse("\"a\\nb\"") as String).getOrThrow().jsIndexOf("\n") == 1, true)
    failed += expectBool("json.escUnicode", (JsonParse("\"\\u00e9\"") as String).getOrThrow() == "é", true)
    failed += expectBool("json.escSurrogate", (JsonParse("\"\\ud83d\\ude00\"") as String).getOrThrow() == "😀", true)
    // JSON: stringify + roundtrip.
    failed += expect("json.stringifyNum", JsonStringify(1.5, NULL), "1.5")
    failed += expect("json.stringifyBool", JsonStringify(false, NULL), "false")
    failed += expectBool("json.stringifyNull", JsonStringify(NULL, NULL) == "null", true)
    let rt = JsonParse(JsonStringify(jsonDoc, NULL))
    failed += expectBool("json.roundtrip", (AsDict(rt).jsGet("c") as String).getOrThrow() == "é", true)
    // URL safety: only public http(s) hosts answer.
    failed += expectBool("url.publicOk", !urlRejected("https://api.binance.com/api/v3/ping"), true)
    failed += expectBool("url.localhost", urlRejected("http://localhost:8080/x"), true)
    failed += expectBool("url.loopback", urlRejected("http://127.0.0.1/x"), true)
    failed += expectBool("url.ipv6Loopback", urlRejected("http://[::1]/x"), true)
    failed += expectBool("url.private", urlRejected("https://192.168.1.1/x"), true)
    failed += expectBool("url.private10", urlRejected("https://10.0.0.1/x"), true)
    failed += expectBool("url.linkLocal", urlRejected("https://169.254.1.1/x"), true)
    failed += expectBool("url.ftpScheme", urlRejected("ftp://api.binance.com/x"), true)
    failed += expectBool("url.noHost", urlRejected("https:///x"), true)
    failed += expectBool("url.localhostDot", urlRejected("http://localhost./x"), true)
    failed += expectBool("url.localhostQuery", urlRejected("http://localhost?x=1"), true)
    failed += expectBool("url.ipv4Short", urlRejected("http://127.1/x"), true)
    failed += expectBool("url.ipv4Integer", urlRejected("http://2130706433/x"), true)
    failed += expectBool("url.ipv4Octal", urlRejected("http://0177.0.0.1/x"), true)
    failed += expectBool("url.ipv4Hex", urlRejected("http://0x7f000001/x"), true)
    failed += expectBool("url.ipv6Ula", urlRejected("http://[fd00::1]/x"), true)
    failed += expectBool("url.ipv6LinkLocal", urlRejected("http://[fe80::1]/x"), true)
    failed += expectBool("url.ipv6Mapped", urlRejected("http://[::ffff:127.0.0.1]/x"), true)
    failed += expectBool("url.ipv6Doc", urlRejected("http://[2001:db8::1]/x"), true)
    failed += expectBool("url.ipv6PublicOk", !urlRejected("http://[2001:4860:4860::8888]/x"), true)
    // Crypto: digests (FIPS 180-4 / RFC 1321 vectors) via the base-class hash/hmac surface.
    let ex = Exchange()
    failed += expect("crypto.sha256Abc", AsStr(ex.hash("abc", sha256Algo, None)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    failed += expect("crypto.sha256Empty", AsStr(ex.hash("", sha256Algo, None)), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    failed += expect("crypto.sha512Ccxt", AsStr(ex.hash("ccxt-cj", sha512Algo, None)), "b8d47c048b65abab18b0c31bf8204d6f9e98440b2a585447a798950e81d1c8556405d7afbd8f3d76ef3af59f02181c72cf9822761f660a325d686f8ae1ef854b")
    failed += expect("crypto.sha384Abc", AsStr(ex.hash("abc", sha384Algo, None)), "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7")
    failed += expect("crypto.md5Empty", AsStr(ex.hash("", md5Algo, None)), "d41d8cd98f00b204e9800998ecf8427e")
    failed += expect("crypto.md5Abc", AsStr(ex.hash("abc", md5Algo, None)), "900150983cd24fb0d6963f7d28e17f72")
    failed += expect("crypto.sha1Abc", AsStr(ex.hash("abc", sha1Algo, None)), "a9993e364706816aba3e25717850c26c9cd0d89d")
    // uuid5 known vector (RFC 4122 appendix): NAMESPACE_DNS + "www.example.org"
    failed += expect("crypto.uuid5", ex.uuid5("6ba7b810-9dad-11d1-80b4-00c04fd430c8", "www.example.org"), "74738ff5-5367-5958-9aee-98fffdcd1876")
    // Crypto: HMAC (RFC 4231 cases 1 & 2).
    failed += expect("crypto.hmacSha256Rfc1", AsStr(ex.hmac("Hi There", HexToBytes("0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b"), sha256Algo, None)), "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7")
    failed += expect("crypto.hmacSha256Rfc2", AsStr(ex.hmac("what do ya want for nothing?", "Jefe", sha256Algo, None)), "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843")
    failed += expect("crypto.hmacSha512Rfc1", AsStr(ex.hmac("Hi There", HexToBytes("0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b0b"), sha512Algo, None)), "87aa7cdea5ef619d4ff0b4241a1d6cb02379f4e2ce4ec2787ad0b30545e17cdedaa833b7d6b8a702038b274eaea3f4e4be9d914eeb61f1702e696c203a126854")
    // Crypto: renderings.
    failed += expect("crypto.b64Man", Base64Encode("Man".toArray()), "TWFu")
    failed += expect("crypto.b64Ma", Base64Encode("Ma".toArray()), "TWE=")
    failed += expect("crypto.b64M", Base64Encode("M".toArray()), "TQ==")
    failed += expectBool("crypto.hexRoundtrip", BytesToHex(HexToBytes("00ff10")) == "00ff10", true)
    // Crypto: Ed25519 (RFC 8032 test 1 — empty message).
    let edSeed = HexToBytes("9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60")
    let edPriv = newKeyFromSeed(edSeed).getOrThrow()
    failed += expect("crypto.ed25519Pub", BytesToHex(edPriv.publicKey), "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a")
    let edEmpty = Array<Byte>(0, repeat: 0)
    let edSig = sign(edPriv, edEmpty)
    failed += expect("crypto.ed25519Sig", BytesToHex(edSig), "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b")
    failed += expectBool("crypto.ed25519Verify", verify(edPriv.publicKey, edEmpty, edSig), true)
    failed += expect("crypto.eddsaBase64", ex.eddsa("", edSeed, ed25519), "5VZDAMNgrHKQhuLMgG6CioSHfx645dl02HPgZSJJAVVfuIIVkKM7rMYeOXAc+bRr0lv18FlbviRlUUFDjnoQCw==")
    // Ed25519 PKCS#8 PEM (fixture built at runtime from the RFC 8032 test seed).
    let edAlg = testDerTlv(0x30, testDerOid("2b6570"))
    let edInner = testDerTlv(0x04, edSeed)
    let edPk8Der = testDerSeq3(testDerInt(SECP_ZERO), edAlg, testDerTlv(0x04, edInner))
    let edPk8Pem = testPem("PRIVATE KEY", edPk8Der)
    failed += expect("crypto.eddsaPemEmpty", ex.eddsa("", edPk8Pem, ed25519), "5VZDAMNgrHKQhuLMgG6CioSHfx645dl02HPgZSJJAVVfuIIVkKM7rMYeOXAc+bRr0lv18FlbviRlUUFDjnoQCw==")
    failed += expect("crypto.eddsaPemHello", ex.eddsa("68656c6c6f", edPk8Pem, ed25519), "URykl8TUJwsJixr9WuTjuVGl2iydpunAUo9XYYg2duffbkwPDhtaCkRE9CmLGILdgi+xEzy9Sav7mWyHzVuFBg==")
    failed += expect("crypto.eddsaHello", ex.eddsa("68656c6c6f", edSeed, ed25519), "URykl8TUJwsJixr9WuTjuVGl2iydpunAUo9XYYg2duffbkwPDhtaCkRE9CmLGILdgi+xEzy9Sav7mWyHzVuFBg==")
    // Crypto: Keccak-256 (Ethereum flavour — differs from SHA3-256 padding).
    failed += expect("crypto.keccakEmpty", AsStr(ex.hash("", keccak, None)), "c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470")
    failed += expect("crypto.keccakAbc", AsStr(ex.hash("abc", keccak, None)), "4e03657aea45a94fc7d47ba826c8d667c0d1e6e33a64a036ec44f58fa12d6c45")
    failed += expect("crypto.keccakHelloBinary", BytesToHex(((ex.hash("hello", keccak, Some("binary"))) as Array<Byte>).getOrThrow()), "1c8aff950685c2ed4bc3174f3472287b56d9517b9c948127319a09a7a36deac8")
    // Crypto: secp256k1 ECDSA — RFC 6979 / low-S / recovery, matching noble-curves byte for byte.
    let sigC1 = ex.ecdsa("1c8aff950685c2ed4bc3174f3472287b56d9517b9c948127319a09a7a36deac8", "0000000000000000000000000000000000000000000000000000000000000001", secp256k1, NULL, false)
    failed += expect("crypto.secp256k1.r", AnyToStr(sigC1.jsGet("r")), "433ec3d37e4f1253df15e2dea412fed8e915737730f74b3dfb1353268f932ef5")
    failed += expect("crypto.secp256k1.s", AnyToStr(sigC1.jsGet("s")), "557c9158e0b34bce39de28d11797b42e9b1acb2749230885fe075aedc3e491a4")
    failed += expect("crypto.secp256k1.v", AnyToStr(sigC1.jsGet("v")), "0")
    let sigC2 = ex.ecdsa("9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08", "4c0883a69102937d6231471b5dbb6204fe5129617082792ae468d01a3f362318", secp256k1, NULL, false)
    failed += expect("crypto.secp256k1.r2", AnyToStr(sigC2.jsGet("r")), "94be966cfc1c82654d5238d918289afd05b2159cad31928541cb24578060b7f3")
    failed += expect("crypto.secp256k1.s2", AnyToStr(sigC2.jsGet("s")), "4b02d5f959a6e20bfdc36c8bd65a27182de3706deb3ae819ead45c9f18e99895")
    failed += expect("crypto.secp256k1.v2", AnyToStr(sigC2.jsGet("v")), "1")
    failed += expect("crypto.ethAddress", ex.ethGetAddressFromPrivateKey("0x0000000000000000000000000000000000000000000000000000000000000001"), "0x7e5f4552091a69125d5dfcb7b8c2659029395bdf")
    // ethAbiEncode / ethEncodeStructuredData (EIP-712 Mail example from the spec).
    let abiT = ArrayList<Any>(["uint256", "address", "string"])
    let abiV = ArrayList<Any>(["123", "0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf", "hi"])
    failed += expect("eth.abiEncode", BytesToHex(ex.ethAbiEncode(abiT, abiV)), "000000000000000000000000000000000000000000000000000000000000007b0000000000000000000000007e5f4552091a69125d5dfcb7b8c2659029395bdf000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000000000000000000000000000000000000026869000000000000000000000000000000000000000000000000000000000000")
    let tdDomain = Dict([("name", "Ether Mail"), ("version", "1"), ("chainId", 1), ("verifyingContract", "0xCcCCccccCCCCcCCCCCCcCcCccCcCCCcCcccccccC")])
    let tdPerson = ArrayList<Any>([Dict([("name", "name"), ("type", "string")]), Dict([("name", "wallet"), ("type", "address")])])
    let tdMail = ArrayList<Any>([Dict([("name", "from"), ("type", "Person")]), Dict([("name", "to"), ("type", "Person")]), Dict([("name", "contents"), ("type", "string")])])
    let tdTypes = Dict([("Person", tdPerson), ("Mail", tdMail)])
    let tdData = Dict([("from", Dict([("name", "Cow"), ("wallet", "0xCD2a3d9F938E13CD947Ec05AbC7FE734Df8DD826")])), ("to", Dict([("name", "Bob"), ("wallet", "0xbBbBBBBbbBBBbbbBbbBbbbbBBbBbbbbBbBbbBBbB")])), ("contents", "Hello, Bob!")])
    failed += expect("eth.typedData", BytesToHex(ex.ethEncodeStructuredData(tdDomain, tdTypes, tdData)), "1901f2cee375fa42b42143804025fc449deafd50cc031ca257e0b194a650a912090fc52c0ee5d84264471806290a3f2c4cecfc5490626bf912d01f240d7a274b371e")
    // EIP-712 nested struct arrays + ABI tuple / dynamic array.
    let td2Domain = Dict([("name", "Test"), ("version", "1"), ("chainId", 1), ("verifyingContract", "0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf")])
    let td2Types = Dict([
        ("Item", ArrayList<Any>([Dict([("name", "id"), ("type", "uint256")]), Dict([("name", "ok"), ("type", "bool")])])),
        ("Basket", ArrayList<Any>([Dict([("name", "owner"), ("type", "address")]), Dict([("name", "items"), ("type", "Item[]")]), Dict([("name", "note"), ("type", "bytes")])]))])
    let td2Items = ArrayList<Any>([Dict([("id", 1), ("ok", true)]), Dict([("id", "0x10"), ("ok", false)])])
    let td2Data = Dict([("owner", "0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf"), ("items", td2Items), ("note", "0xdeadbeef")])
    failed += expect("eth.typedDataArray", EthTypedDataEncode(td2Domain, td2Types, td2Data), "0x19011b43ecef88e2d3459d9d9c5197d7dc8475af03b3bff17b24171362980942d99926baeffe33d848185f712749a9b2dc169d1e0ab5e977c2902a66af5157dc51c6")
    let abiT2 = ArrayList<Any>(["uint256[]", "(address,uint8)"])
    let abiV2 = ArrayList<Any>([ArrayList<Any>([1, 2]), ArrayList<Any>(["0x7E5F4552091A69125d5DfCb7b8C2659029395Bdf", 7])])
    failed += expect("eth.abiTuple", BytesToHex(ex.ethAbiEncode(abiT2, abiV2)), "00000000000000000000000000000000000000000000000000000000000000600000000000000000000000007e5f4552091a69125d5dfcb7b8c2659029395bdf0000000000000000000000000000000000000000000000000000000000000007000000000000000000000000000000000000000000000000000000000000000200000000000000000000000000000000000000000000000000000000000000010000000000000000000000000000000000000000000000000000000000000002")
    // Crypto: RSA (synthetic test key built from two fixed primes) — PKCS#1 v1.5, PSS, decrypt, JWT RS256.
    let rsaP = BigInt.parse("D95531353190912EA13614AE2B6CD554CFC98ABD9DFE81076ABEA29865C8459F31B7AB977E7185C550E3B412F148F456EBD05EB73677A4A5F2DF6035D3C17397", radix: 16)
    let rsaQ = BigInt.parse("E337FACE133840A473C0088970F95174B86036F7BD7E061971E94264391662287B4E9617077933550811D14E4E5E4D1248B0083A3C390ABA1B9F3E14C7608989", radix: 16)
    let rsaN = rsaP * rsaQ
    let rsaE = BigInt.parse("65537", radix: 10)
    let rsaPhi = (rsaP - SECP_ONE) * (rsaQ - SECP_ONE)
    let rsaD = rsaE.modInverse(rsaPhi)
    let rsaDp = rsaD % (rsaP - SECP_ONE)
    let rsaDq = rsaD % (rsaQ - SECP_ONE)
    let rsaQinv = rsaQ.modInverse(rsaP)
    let rsaFields = ArrayList<Array<Byte>>()
    rsaFields.add(testDerInt(SECP_ZERO))
    rsaFields.add(testDerInt(rsaN))
    rsaFields.add(testDerInt(rsaE))
    rsaFields.add(testDerInt(rsaD))
    rsaFields.add(testDerInt(rsaP))
    rsaFields.add(testDerInt(rsaQ))
    rsaFields.add(testDerInt(rsaDp))
    rsaFields.add(testDerInt(rsaDq))
    rsaFields.add(testDerInt(rsaQinv))
    let rsaDer = testDerSeq(rsaFields)
    let rsaPem = testPem("RSA PRIVATE KEY", rsaDer)
    let rsaAlg = testDerSeq2(testDerOid("2A864886F70D010101"), testDerTlv(0x05, Array<Byte>(0, repeat: 0)))
    let rsaPk8Der = testDerSeq3(testDerInt(SECP_ZERO), rsaAlg, testDerTlv(0x04, rsaDer))
    let rsaPk8Pem = testPem("PRIVATE KEY", rsaPk8Der)
    failed += expect("crypto.rsaPkcs1", ex.rsa("hello-rsa", rsaPem, sha256Algo, Option<String>.Some("pkcs1")), "RBD4uS5rVHvgppt8MVY4g62lBejHO+oSIkGJQo23lZEJzE6Cftfy5hBf/WvXloQVoej4iDr38lbvHC2RZ/kZdtaJCiM7jRBub9mlGQANxNQXrS3F9tEdNAGBr8FtDS/fJ+WMz3Pm4amcnuUCfbK5NHjcNnF7HpCqOe5phxDuqWE=")
    failed += expect("crypto.rsaPkcs1Pk8", ex.rsa("hello-rsa", rsaPk8Pem, sha256Algo, Option<String>.Some("pkcs1")), "RBD4uS5rVHvgppt8MVY4g62lBejHO+oSIkGJQo23lZEJzE6Cftfy5hBf/WvXloQVoej4iDr38lbvHC2RZ/kZdtaJCiM7jRBub9mlGQANxNQXrS3F9tEdNAGBr8FtDS/fJ+WMz3Pm4amcnuUCfbK5NHjcNnF7HpCqOe5phxDuqWE=")
    let rsaDec = ex.decryptPrivateKey(rsaPem, "ruT/w40IJDeQaBf7Sobs32wdLmfEndTLDyJ19dQJ88+vxnCPSNfog6h0xvmwrO4Ub60tfpFeXJCYUoT64Q08sRYfUBxdRr2lp6Qtz44sfG+BiUYwqDRcsdroaXr4GP6+qdX6QMiuYvGYvWkXOeSK9t5manLao7Yu3ELUFuLvFZA=")
    failed += expect("crypto.rsaDecrypt", String.fromUtf8(rsaDec), "hello-rsa")
    let pssSigB64 = ex.rsa("hello-rsa", rsaPem, sha256Algo, Option<String>.Some("pss"))
    let pssSig = Base64Decode(pssSigB64)
    let pssS = BigIntFromBytesUnsigned(pssSig)
    let pssEm = rsaI2osp(secpMod(pssS, rsaN).modPow(rsaE, m: rsaN), 128)
    let pssH = pssEm[95..127]
    let pssMasked = pssEm[0..95]
    let pssMask = rsaMgf1(pssH, 95, "sha256")
    let pssDb = Array<Byte>(95, repeat: 0)
    for (i in 0..95) {
        var pv = Int64(pssMasked[i] ^ pssMask[i])
        if (i == 0) {
            pv = pv & 0x7f
        }
        pssDb[i] = UInt8(pv)
    }
    var pssOne: Int64 = 0
    while (pssOne < 95 && pssDb[pssOne] == 0) {
        pssOne += 1
    }
    let pssSalt = pssDb[(pssOne + 1)..95]
    let pssDigest = DigestBytes("sha256", "hello-rsa".toArray())
    var pssM = ArrayList<Byte>()
    for (i in 0..8) {
        pssM.add(0)
    }
    for (b in pssDigest) {
        pssM.add(b)
    }
    for (b in pssSalt) {
        pssM.add(b)
    }
    failed += expectBool("crypto.rsaPss", pssEm[127] == 0xbc && pssOne >= 1 && pssDb[pssOne] == 1 && pssSalt.size == 32 && BytesToHex(DigestBytes("sha256", pssM.toArray())) == BytesToHex(pssH), true)
    // EC P-256 key d=1 (SEC1 PEM and PKCS#8 PEM, synthetic fixture built at runtime) + ES256 JWTs.
    let ecKey = Array<Byte>(32, repeat: 0)
    ecKey[31] = 1
    let ecP256Oid = testDerOid("2a8648ce3d030107")
    let ecPubDummy = testDerTlv(0xa1, testDerTlv(0x03, [UInt8(0), UInt8(0)]))
    let ecParams = testDerTlv(0xa0, ecP256Oid)
    let ecDer = testDerSeq4(testDerInt(SECP_ONE), testDerTlv(0x04, ecKey), ecParams, ecPubDummy)
    let ecPem = testPem("EC PRIVATE KEY", ecDer)
    let ecAlg = testDerSeq2(testDerOid("2a8648ce3d0201"), ecP256Oid)
    let ecPk8Der = testDerSeq3(testDerInt(SECP_ZERO), ecAlg, testDerTlv(0x04, ecDer))
    let ecPk8Pem = testPem("PRIVATE KEY", ecPk8Der)
    let jwtReq1 = Dict([("sub", "user"), ("exp", Int64(1700000000))])
    failed += expect("crypto.jwtEs256", ex.jwt(jwtReq1, ecPem.toArray(), sha256Algo, false, Dict([("alg", "ES256")])), "eyJhbGciOiJFUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyIiwiZXhwIjoxNzAwMDAwMDAwfQ.f7RfI05v2ddBVPx55lM0q-uzLV_Jbvg3vNIgmiDGAiQ8rhrQgZiGvF3ODVAOtRyV6oLWFMboax2Ju-o-JHIRmA")
    let jwtReq2 = Dict([("sub", "user"), ("exp", Int64(1700000000))])
    failed += expect("crypto.jwtEs256Pk8", ex.jwt(jwtReq2, ecPk8Pem.toArray(), sha256Algo, false, Dict([("alg", "ES256")])), "eyJhbGciOiJFUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyIiwiZXhwIjoxNzAwMDAwMDAwfQ.f7RfI05v2ddBVPx55lM0q-uzLV_Jbvg3vNIgmiDGAiQ8rhrQgZiGvF3ODVAOtRyV6oLWFMboax2Ju-o-JHIRmA")
    let jwtReq3 = Dict([("sub", "user"), ("exp", Int64(1700000000))])
    failed += expect("crypto.jwtRs256", ex.jwt(jwtReq3, rsaPem.toArray(), sha256Algo, false, Dict([("alg", "RS256")])), "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyIiwiZXhwIjoxNzAwMDAwMDAwfQ.NHJRXjR6AaoFsUUIk2ZXw4wzRRCu7fOfAmhuJT1sIYlr-O9f6R9Vp6JybiOnqGayWaLEfIdw2eq38gjllXYEkDxms2-1e616xL55Bj0R2yTVlDAVcr9drDAJRTPTUlgBl3PgISocMCI1Zfsxqt1xeemCYHt0E_d7kx-7DrtVRtQ")
    // Msgpack vectors (TS serialize output).
    let mpInts = ArrayList<Any>()
    mpInts.add(Int64(1))
    mpInts.add(Int64(-1))
    mpInts.add(Int64(300))
    mpInts.add(Int64(70000))
    mpInts.add(Int64(-33))
    mpInts.add(Int64(1000000000))
    mpInts.add(Int64(-1000000000))
    let mpBin: Array<Byte> = [1, 2, 3]
    let mpSample = Dict([("type", "order"), ("asset", Int64(0)), ("isBuy", true), ("px", "123.45"), ("sz", Int64(2)), ("ints", mpInts), ("f", Float64(1.5)), ("big", Int64(4294967296)), ("bin", mpBin)])
    failed += expect("msgpack.sample1", BytesToHex(ex.packb(mpSample)), "89a474797065a56f72646572a5617373657400a56973427579c3a27078a63132332e3435a2737a02a4696e74739701ffcd012cce00011170d0dfce3b9aca00d2c4653600a166cb3ff8000000000000a3626967cf0000000100000000a362696ec403010203")
    let mpArr = ArrayList<Any>()
    for (i in 0..20) {
        mpArr.add(Int64(i))
    }
    let mpSample2 = Dict([("a", testRepeatStr("x", 40)), ("arr", mpArr), ("d", Dict([("k", false)]))])
    failed += expect("msgpack.sample2", BytesToHex(ex.packb(mpSample2)), "83a161d92878787878787878787878787878787878787878787878787878787878787878787878787878787878a3617272dc0014000102030405060708090a0b0c0d0e0f10111213a16481a16bc2")
    failed += expect("msgpack.undefDict", BytesToHex(ex.packb(Dict([("a", Int64(1)), ("b", NULL)]))), "81a16101")
    let mpArr2 = ArrayList<Any>()
    mpArr2.add(Int64(1))
    mpArr2.add(NULL)
    mpArr2.add(NULL)
    mpArr2.add(false)
    failed += expect("msgpack.undefArr", BytesToHex(ex.packb(mpArr2)), "9401c0c0c2")
    // Base helpers: omit key shapes, setMarkets currency fold, loadTimeDifference, pagination.
    let od1 = ex.omit(Dict([("a", Int64(1)), ("b", Int64(2)), ("c", Int64(3))]), ArrayList<String>(["a", "c"]))
    failed += expect("omit.strList", od1.keys().jsJoin(","), "b")
    let odKeys = ArrayList<Any>()
    odKeys.add(AnyList(ArrayList<String>(["a"])))
    let od2 = ex.omit(Dict([("a", Int64(1)), ("b", Int64(2))]), odKeys)
    failed += expect("omit.nested", od2.keys().jsJoin(","), "b")
    let mkEx = Exchange()
    let mkRows = ArrayList<?Dict>()
    mkRows.add(Some(Dict([("id", "BTCUSDT"), ("symbol", "BTC/USDT"), ("base", "BTC"), ("quote", "USDT"), ("baseId", "BTC"), ("quoteId", "USDT"), ("spot", true), ("precision", Dict([("amount", 1e-6), ("price", 0.01)])), ("limits", Dict()), ("linear", NULL)])))
    mkRows.add(Some(Dict([("id", "ETHUSDT"), ("symbol", "ETH/USDT"), ("base", "ETH"), ("quote", "USDT"), ("baseId", "ETH"), ("quoteId", "USDT"), ("spot", true), ("precision", Dict([("amount", 0.001), ("price", 0.01)])), ("limits", Dict()), ("linear", NULL)])))
    mkEx.setMarkets(mkRows, NULL)
    failed += expect("setMarkets.symbols", mkEx.symbols.jsJoin(","), "BTC/USDT,ETH/USDT")
    failed += expect("setMarkets.codes", mkEx.codes?.jsJoin(",") ?? "", "BTC,ETH,USDT")
    failed += expectBool("setMarkets.currenciesById", mkEx.currencies_by_id?.contains("ETH") ?? false, true)
    let se = SelftestExchange()
    let timeDiff = se.loadTimeDifference(Dict()).get()
    failed += expectBool("timeDifference", timeDiff > 0 && se.options.contains("timeDifference"), true)
    let dynParams = Dict([("paginationDirection", "forward"), ("paginationCalls", Int64(10))])
    let dyn = se.fetchPaginatedCallDynamic("fetchTrades", "BTC/USDT", Int64(100), Int64(6), dynParams, Int64(2), true).get()
    failed += expect("pagination.dynamic", "${dyn.size}:${AnyToStr(AsDict(dyn[0]).jsGet("timestamp"))}:${AnyToStr(AsDict(dyn[5]).jsGet("timestamp"))}", "6:100:105")
    let detParams = Dict([("paginationCalls", Int64(3))])
    let detSince = se.milliseconds() - Int64(3) * Int64(3600000) - Int64(1)
    let det = se.fetchPaginatedCallDeterministic("fetchOHLCV", "BTC/USDT", detSince, Int64(10), "1h", detParams, Int64(1)).get()
    failed += expectBool("pagination.deterministic", det.size == 3 && AsArr(det[0]).size == 6, true)
    let webText = se.fetchWebEndpoint("fetchMarkets", "webGetRestApi", false, None, None).get()
    failed += expect("fetchWebEndpoint.text", AnyToStr(webText), "prefix {\"k\":1} suffix")
    let webJson = se.fetchWebEndpoint("fetchMarkets", "webGetRestApi", true, Option<String>.Some("prefix "), Option<String>.Some(" suffix")).get()
    failed += expect("fetchWebEndpoint.json", AnyToStr(AsDict(webJson).jsGet("k")), "1")
    // Starknet: pedersen / poseidon / selectors / Stark ECDSA / SNIP-12 / account helpers.
    failed += expect("starknet.pedersen", starkHex0x(starkPedersenBig(SECP_ONE, SECP_TWO)), "0x5bb9440e27889a364bcb678b1f679ecd1347acdedcbf36e83494f857cc58026")
    let stElems = ArrayList<Any>()
    stElems.add(Int64(1))
    stElems.add(Int64(2))
    stElems.add(Int64(3))
    failed += expect("starknet.hashOnElems", StarknetComputeHashOnElements(stElems), "0xf9d95fbf356fbeda26538c92f7040abe51bf142350f73c9ee5ba7c660bae71")
    let stElems0 = ArrayList<Any>()
    stElems0.add(Int64(0))
    stElems0.add(Int64(1))
    stElems0.add(Int64(2))
    stElems0.add(Int64(3))
    failed += expect("starknet.hashOnElems0", StarknetComputeHashOnElements(stElems0), "0xf061fe33c51a5cc78c3307c0627b75044fcdf7742150c2529a92334692c8e5")
    let stPose = ArrayList<BigInt>()
    stPose.add(SECP_ONE)
    stPose.add(SECP_TWO)
    stPose.add(SECP_THREE)
    failed += expect("starknet.poseidon", starkHex0x(StarkPoseidonHashMany(stPose)), "0x2f0d8840bcf3bc629598d8a6cc80cb7c0d9e52d93dab244bbf9cd0dca0ad082")
    failed += expect("starknet.getStarkKey1", StarkGetStarkKey("1"), "0x1ef15c18599971b7beced415a40f0c7deacfd9b0d1819e03d723d8bc943cfca")
    failed += expect("starknet.getStarkKey2", StarkGetStarkKey("0x2"), "0x759ca09377679ecd535a81e83039658bf40959283187c654c5416f439403cf5")
    let stSig12 = StarkCurveSign("1", "2")
    failed += expect("starknet.signR", stSig12[0].toString(), "89041741854583487900340416756923352836293776038331447416630079589669119317")
    failed += expect("starknet.signS", stSig12[1].toString(), "2379299016022042452080546360965250351919389505133027927221100834756767593260")
    let ethSigStark = "0x21fbf0696d5e0aa2ef41a2b4ffb623bcaf070461d61cf7251c74161f82fec3a4370854bc0a34b3ab487c1bc021cd318c734c51ae29374f2beb0e6f2dd49b4bf41c"
    let starkPriv = StarkEthSigToPrivate(ethSigStark)
    failed += expect("starknet.ethSigToPrivate", starkPriv, "766f11e90cd7c7b43085b56da35c781f8c067ac0d578eabdceebc4886435bda")
    failed += expect("starknet.selectorTransfer", StarknetGetSelectorFromName("transfer"), "0x83afd3f4caedc6eebf44246fe54e38c95e3179a5ec9ea81740eca5b482d12e")
    failed += expect("starknet.selectorInitialize", StarknetGetSelectorFromName("initialize"), "0x79dc0da7c54b95f10aa182ad0a46400db63156920adb65eca2654c0945a463")
    let stInner = Dict([("signer", "0x222"), ("guardian", "0")])
    let stCallDataMap = Dict([
        ("implementation", "0x111"),
        ("selector", StarknetGetSelectorFromName("initialize")),
        ("calldata", StarknetCompileCalldata(stInner))])
    let stCallData = StarknetCompileCalldata(stCallDataMap)
    failed += expect("starknet.calldata", stCallData.jsJoin(","), "273,215307247182100370520050591091822763712463273430149262739280891880522753123,2,546,0")
    failed += expect("starknet.contractAddress", StarknetCalculateContractAddressFromHash("0x222", "0x333", stCallData, "0"), "0x9f7eaba74eef98be8ef6c1306d41d1c9f7c506d319b22d2277fe6b185a261a")
    let stTypes = Dict([
        ("Order", ArrayList<Any>([
            Dict([("name", "timestamp"), ("type", "felt")]),
            Dict([("name", "market"), ("type", "felt")]),
            Dict([("name", "side"), ("type", "felt")]),
            Dict([("name", "size"), ("type", "felt")]),
            Dict([("name", "price"), ("type", "felt")]),
            Dict([("name", "type"), ("type", "selector")]),
            Dict([("name", "account"), ("type", "ContractAddress")])]))])
    let stDomain = Dict([("name", "Paradex"), ("chainId", "1"), ("version", "1")])
    let stMessage = Dict([
        ("timestamp", Int64(1700000000)),
        ("market", "0x425443555344"),
        ("side", "BUY"),
        ("size", "0x100"),
        ("price", "50000"),
        ("type", "limit"),
        ("account", "0x1234")])
    let starkMsgHash = ex.starknetEncodeStructuredData(stDomain, stTypes, stMessage, Option<String>.Some("0x123456789"))
    failed += expect("starknet.msgHash", starkMsgHash, "0x64492870084fff64fca6cbdc807f2db1d18739cc5b938cb496f5c1ad2537e40")
    failed += expect("starknet.signMsg", ex.starknetSign(starkMsgHash, starkPriv), "[\"1611607937247446671805112150953373676449301699564193843239134342904024944486\",\"1849963340298234200890716092676894859876971279655999057311579448641469241760\"]")
    let stAccount = ex.retrieveStarkAccount(ethSigStark, Option<String>.Some("0x123"), Option<String>.Some("0x456"))
    failed += expect("starknet.accountPriv", AnyToStr(stAccount.jsGet("privateKey")), "766f11e90cd7c7b43085b56da35c781f8c067ac0d578eabdceebc4886435bda")
    failed += expect("starknet.accountPub", AnyToStr(stAccount.jsGet("publicKey")), "0x5b20c8eea0dab0e62278f967feb1ef58d910cb7d5653cc33b0447355ea5d640")
    failed += expect("starknet.accountAddr", AnyToStr(stAccount.jsGet("address")), "0x70b0dc7dc5beb428719f2f47bed7b0183795eb73a0558b2bce7f9ca4600f79a")
    failed += expect("starknet.extendedPoseidon", ex.extendedStarknetComputePoseidonHashOnElements(stElems), "0x2f0d8840bcf3bc629598d8a6cc80cb7c0d9e52d93dab244bbf9cd0dca0ad082")
    failed += expect("starknet.extendedSelector", ex.extendedStarknetGetSelectorFromName("transfer"), "0x83afd3f4caedc6eebf44246fe54e38c95e3179a5ec9ea81740eca5b482d12e")
    failed += expect("starknet.extendedSign", ex.extendedStarknetSign(starkMsgHash, starkPriv), "[\"1611607937247446671805112150953373676449301699564193843239134342904024944486\",\"1849963340298234200890716092676894859876971279655999057311579448641469241760\"]")
    // dYdX v4 protobuf wire encoder vectors (TS dydxProto output).
    failed += expect("dydx.u64neg", ex.toDydxLong("-1"), "18446744073709551615")
    failed += expect("dydx.u64pos", ex.toDydxLong("123"), "123")
    failed += expect("dydx.u64wrap", ex.toDydxLong("18446744073709551616"), "0")
    let dydxOrderId = Dict([("subaccountId", Dict([("owner", "dydx1abc"), ("number", Int64(2))])), ("clientId", Int64(123456)), ("orderFlags", Int64(32)), ("clobPairId", Int64(1))])
    let dydxOrder = Dict([
        ("orderId", dydxOrderId),
        ("side", Int64(1)),
        ("quantums", "100000000000000000"),
        ("subticks", "250000000"),
        ("goodTilBlock", Int64(1000000)),
        ("timeInForce", Int64(1)),
        ("reduceOnly", true),
        ("clientMetadata", Int64(7)),
        ("conditionType", Int64(0)),
        ("conditionalOrderTriggerSubticks", "0"),
        ("orderRouterAddress", "dydx1router")])
    let dydxMessage = Dict([("typeUrl", "/dydxprotocol.clob.MsgPlaceOrder"), ("value", Dict([("order", dydxOrder)]))])
    let dydxMsgAny = EncodeDydxAny(dydxMessage)
    failed += expect("dydx.anyValue", BytesToHex(CryptoBytes(dydxMsgAny.jsGet("value"))), "0a410a170a0c0a08647964783161626310021540e20100182020011001188080a8ec85afd1b1012080e59a7728c0843d380140014807720b6479647831726f75746572")
    let dydxPkBytes = Array<Byte>(33, repeat: 2)
    let dydxPubKey = EncodeDydxAny(Dict([("typeUrl", "/cosmos.crypto.secp256k1.PubKey"), ("value", Dict([("key", dydxPkBytes)]))]))
    failed += expect("dydx.pubKeyAny", BytesToHex(CryptoBytes(dydxPubKey.jsGet("value"))), "0a21020202020202020202020202020202020202020202020202020202020202020202")
    let dydxExt = EncodeDydxAny(Dict([("typeUrl", "/dydxprotocol.accountplus.TxExtension"), ("value", Dict([("selectedAuthenticators", ArrayList<Any>())]))]))
    failed += expect("dydx.txExt", BytesToHex(CryptoBytes(dydxExt.jsGet("value"))), "0a00")
    let dydxMsgs = ArrayList<Any>()
    dydxMsgs.add(dydxMsgAny)
    let dydxNonCrit = ArrayList<Any>()
    dydxNonCrit.add(dydxExt)
    let dydxTxBody = EncodeDydxTxBody(Dict([("messages", dydxMsgs), ("memo", "memo-x"), ("extensionOptions", ArrayList<Any>()), ("nonCriticalExtensionOptions", dydxNonCrit)]))
    failed += expect("dydx.txBody", BytesToHex(dydxTxBody), "0a670a202f6479647870726f746f636f6c2e636c6f622e4d7367506c6163654f7264657212430a410a170a0c0a08647964783161626310021540e20100182020011001188080a8ec85afd1b1012080e59a7728c0843d380140014807720b6479647831726f7574657212066d656d6f2d78fa7f2b0a252f6479647870726f746f636f6c2e6163636f756e74706c75732e5478457874656e73696f6e12020a00")
    let dydxFeeAmount = ArrayList<Any>()
    dydxFeeAmount.add(Dict([("denom", "uusdc"), ("amount", "1000")]))
    let dydxFee = Dict([("amount", dydxFeeAmount), ("gasLimit", Int64(1000000))])
    let dydxSignerInfos = ArrayList<Any>()
    dydxSignerInfos.add(Dict([
        ("publicKey", dydxPubKey),
        ("sequence", "0"),
        ("modeInfo", Dict([("single", Dict([("mode", Int64(1))]))]))]))
    let dydxAuthInfo = EncodeDydxAuthInfo(Dict([("fee", dydxFee), ("signerInfos", dydxSignerInfos)]))
    failed += expect("dydx.authInfo", BytesToHex(dydxAuthInfo), "0a4e0a460a1f2f636f736d6f732e63727970746f2e736563703235366b312e5075624b657912230a2102020202020202020202020202020202020202020202020202020202020202020212040a02080112130a0d0a05757573646312043130303010c0843d")
    let dydxSignDocBytes = EncodeDydxSignDoc(Dict([("accountNumber", "42"), ("authInfoBytes", dydxAuthInfo), ("bodyBytes", dydxTxBody), ("chainId", "dydx-mainnet-1")]))
    failed += expect("dydx.signDoc", BytesToHex(dydxSignDocBytes), "0a9f010a670a202f6479647870726f746f636f6c2e636c6f622e4d7367506c6163654f7264657212430a410a170a0c0a08647964783161626310021540e20100182020011001188080a8ec85afd1b1012080e59a7728c0843d380140014807720b6479647831726f7574657212066d656d6f2d78fa7f2b0a252f6479647870726f746f636f6c2e6163636f756e74706c75732e5478457874656e73696f6e12020a0012650a4e0a460a1f2f636f736d6f732e63727970746f2e736563703235366b312e5075624b657912230a2102020202020202020202020202020202020202020202020202020202020202020212040a02080112130a0d0a05757573646312043130303010c0843d1a0e647964782d6d61696e6e65742d31202a")
    let dydxRawSigs = ArrayList<Any>()
    let dydxSig99: Array<Byte> = [9, 9]
    dydxRawSigs.add(dydxSig99)
    let dydxTxRaw = EncodeDydxTxRaw(Dict([("bodyBytes", dydxTxBody), ("authInfoBytes", dydxAuthInfo), ("signatures", dydxRawSigs)]))
    failed += expect("dydx.txRaw", BytesToHex(dydxTxRaw), "0a9f010a670a202f6479647870726f746f636f6c2e636c6f622e4d7367506c6163654f7264657212430a410a170a0c0a08647964783161626310021540e20100182020011001188080a8ec85afd1b1012080e59a7728c0843d380140014807720b6479647831726f7574657212066d656d6f2d78fa7f2b0a252f6479647870726f746f636f6c2e6163636f756e74706c75732e5478457874656e73696f6e12020a0012650a4e0a460a1f2f636f736d6f732e63727970746f2e736563703235366b312e5075624b657912230a2102020202020202020202020202020202020202020202020202020202020202020212040a02080112130a0d0a05757573646312043130303010c0843d1a020909")
    let dydxCreds = ex.retrieveDydxCredentials("0x0000000000000000000000000000000000000000000000000000000000000001")
    failed += expect("dydx.publicKeyCompressed", BytesToHex(CryptoBytes(dydxCreds.jsGet("publicKey"))), "0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798")
    failed += expect("dydx.simulation", ex.encodeDydxTxForSimulation(dydxMessage, "memo-x", "7", Dict([("key", dydxPkBytes)])), "CnEKZwogL2R5ZHhwcm90b2NvbC5jbG9iLk1zZ1BsYWNlT3JkZXISQwpBChcKDAoIZHlkeDFhYmMQAhVA4gEAGCAgARABGICAqOyFr9GxASCA5Zp3KMCEPTgBQAFIB3ILZHlkeDFyb3V0ZXISBm1lbW8teBJSCk4KRgofL2Nvc21vcy5jcnlwdG8uc2VjcDI1NmsxLlB1YktleRIjCiECAgICAgICAgICAgICAgICAgICAgICAgICAgICAgICAgISAgoAGAcSABoA")
    // Base58Check.
    failed += expect("base58check.encode", Base58CheckEncode("hello".toArray()), "2L5B5yqsVG8Vt")
    failed += expect("base58check.decode", String.fromUtf8(Base58CheckDecode("2L5B5yqsVG8Vt")), "hello")
    // AES-256-CBC (NIST SP 800-38A F.2.5) + PBKDF2-HMAC-SHA256.
    let aesKey = HexToBytes("603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4")
    let aesIv = HexToBytes("000102030405060708090a0b0c0d0e0f")
    let aesPt = HexToBytes("6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51")
    let aesCt = AesCbcEncrypt(aesKey, aesIv, aesPt)
    failed += expect("aes.cbcEncrypt", BytesToHex(aesCt), "f58c4c04d6e5f1ba779eabfb5f7bfbd69cfc4e967edb808d679f777bc6702c7d")
    failed += expect("aes.cbcDecrypt", BytesToHex(AesCbcDecrypt(aesKey, aesIv, aesCt)), BytesToHex(aesPt))
    failed += expect("pbkdf2.sha256.1", BytesToHex(Pbkdf2Hmac("sha256", "password".toArray(), "salt".toArray(), 1, 32)), "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b")
    failed += expect("pbkdf2.sha256.2", BytesToHex(Pbkdf2Hmac("sha256", "password".toArray(), "salt".toArray(), 2, 32)), "ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43")
    // Encrypted PKCS#8 (PBES2/PBKDF2-HMAC-SHA256/AES-256-CBC) roundtrip over the synthetic EC key.
    let kcSalt: Array<Byte> = [1, 2, 3, 4, 5, 6, 7, 8]
    let kcIv = HexToBytes("0f0e0d0c0b0a09080706050403020100")
    let kcKey = Pbkdf2Hmac("sha256", "test-pass".toArray(), kcSalt, 1000, 32)
    let kcCipher = AesCbcEncryptPkcs7(kcKey, kcIv, ecPk8Der)
    let kcNull = testDerTlv(0x05, Array<Byte>(0, repeat: 0))
    let kcPrf = testDerSeq2(testDerOid("2a864886f70d0209"), kcNull)
    let kcKdfParams = testDerSeq3(testDerTlv(0x04, kcSalt), testDerInt(BigInt.parse("1000", radix: 10)), kcPrf)
    let kcKdf = testDerSeq2(testDerOid("2a864886f70d01050c"), kcKdfParams)
    let kcEncScheme = testDerSeq2(testDerOid("60864801650304012a"), testDerTlv(0x04, kcIv))
    let kcPbes2Params = testDerSeq2(kcKdf, kcEncScheme)
    let kcAlg = testDerSeq2(testDerOid("2a864886f70d01050d"), kcPbes2Params)
    let kcEncInfo = testDerSeq2(kcAlg, testDerTlv(0x04, kcCipher))
    let kcPem = testPem("ENCRYPTED PRIVATE KEY", kcEncInfo)
    let kcDecrypted = PemDecryptEncryptedPkcs8(kcPem, "test-pass")
    failed += expect("pkcs8.encryptedRoundtrip", BytesToHex(kcDecrypted), BytesToHex(ecPk8Der))
    let kcParsed = pemEcInfoFromPem(testPem("PRIVATE KEY", kcDecrypted))
    failed += expectBool("pkcs8.encryptedParse", kcParsed[0] == "p256" && BytesToHex(kcParsed[1]) == BytesToHex(ecKey), true)
    // WebSocket runtime: URL guard, caches, order book.
    failed += expectBool("ws.url.localhostRejected", wsUrlRejected("ws://localhost:8080/ws"), true)
    failed += expectBool("ws.url.privateRejected", wsUrlRejected("wss://192.168.1.10/ws"), true)
    failed += expectBool("ws.url.httpRejected", wsUrlRejected("http://example.com/ws"), true)
    failed += expectBool("ws.url.publicAccepted", wsUrlRejected("wss://ws-api.coincheck.com/"), false)
    failed += expectBool("ws.url.localhostDot", wsUrlRejected("ws://localhost./ws"), true)
    failed += expectBool("ws.url.ipv4Short", wsUrlRejected("ws://127.1/ws"), true)
    failed += expectBool("ws.url.ipv6Ula", wsUrlRejected("wss://[fd00::1]/ws"), true)
    failed += expectBool("ws.url.ipv6LinkLocal", wsUrlRejected("wss://[fe80::1]/ws"), true)
    failed += expectBool("ws.url.ipv6Mapped", wsUrlRejected("wss://[::ffff:127.0.0.1]/ws"), true)
    failed += expectBool("ws.url.ipv6PublicAccepted", wsUrlRejected("wss://[2001:4860:4860::8888]/ws"), false)
    failed += expect("ws.subKey.none", WsSubscriptionKey(NULL), "undefined")
    let ac = ArrayCache(2)
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "1")]))
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "1")]))
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "2")]))
    failed += expect("ws.acache.size", Size(ac).toString(), "2")
    failed += expect("ws.acache.getLimit", ac.getLimit(Option<String>.Some("BTC/USDT"), Option<Int64>.Some(10)).getOrThrow().toString(), "3")
    let byId = ArrayCacheBySymbolById(10)
    byId.append(Dict([("symbol", "BTC/USDT"), ("id", "7"), ("price", "1")]))
    byId.append(Dict([("symbol", "BTC/USDT"), ("id", "7"), ("price", "2")]))
    failed += expect("ws.byId.size", Size(byId).toString(), "1")
    failed += expect("ws.byId.merge", AnyToStr(AsDict(AsArr(byId).jsGet(0)).jsGet("price")), "2")
    let tsCache = ArrayCacheByTimestamp(10)
    let row1 = ArrayList<Any>()
    row1.add(1000)
    row1.add(10.0)
    row1.add(11.0)
    tsCache.append(row1)
    let row2 = ArrayList<Any>()
    row2.add(1000)
    row2.add(20.0)
    row2.add(21.0)
    tsCache.append(row2)
    failed += expect("ws.tsCache.dedup", Size(tsCache).toString(), "1")
    failed += expect("ws.tsCache.update", AnyToStr(AsArr(AsArr(tsCache).jsGet(0)).jsGet(1)), "20")
    failed += expect("ws.tsCache.getLimit", tsCache.getLimit(Option<String>.None, Option<Int64>.None).getOrThrow().toString(), "1")
    let bid1 = ArrayList<Any>()
    bid1.add("100.0")
    bid1.add("1.0")
    let bid2 = ArrayList<Any>()
    bid2.add("99.0")
    bid2.add("2.0")
    let bids = ArrayList<Any>()
    bids.add(bid1)
    bids.add(bid2)
    let ask1 = ArrayList<Any>()
    ask1.add("101.0")
    ask1.add("1.5")
    let ask2 = ArrayList<Any>()
    ask2.add("102.0")
    ask2.add("2.5")
    let asks = ArrayList<Any>()
    asks.add(ask1)
    asks.add(ask2)
    let bookSnap = Dict([("symbol", "BTC/USDT"), ("timestamp", 1000), ("nonce", 5), ("bids", bids), ("asks", asks)])
    let book = WsMakeOrderBook(bookSnap, 9007199254740991)
    failed += expect("ws.book.symbol", book.symbol.getOrThrow(), "BTC/USDT")
    failed += expect("ws.book.bids", Size(book.jsGet("bids")).toString(), "2")
    failed += expect("ws.book.bidTop", AnyToStr(AsArr(AsArr(book.jsGet("bids")).jsGet(0)).jsGet(0)), "100.0")
    failed += expect("ws.book.askTop", AnyToStr(AsArr(AsArr(book.jsGet("asks")).jsGet(0)).jsGet(0)), "101.0")
    let limited = WsMakeOrderBook(bookSnap, 1).limit()
    failed += expect("ws.book.limit", Size(limited.jsGet("bids")).toString(), "1")
    book.update(Dict([("nonce", 4), ("bids", bids), ("asks", asks)]))
    failed += expect("ws.book.staleNonceIgnored", book.nonce.getOrThrow().toString(), "5")
    let newBid = ArrayList<Any>()
    newBid.add("98.0")
    newBid.add("3.0")
    let newBids = ArrayList<Any>()
    newBids.add(newBid)
    book.update(Dict([("nonce", 6), ("timestamp", 2000), ("bids", newBids), ("asks", asks)]))
    failed += expect("ws.book.updateNonce", book.nonce.getOrThrow().toString(), "6")
    failed += expect("ws.book.updateBid", AnyToStr(AsArr(AsArr(book.jsGet("bids")).jsGet(0)).jsGet(0)), "98.0")
    let converted = AsOrderBook(Dict([("bids", bids), ("asks", asks)]))
    failed += expect("ws.book.asOrderBook", Size(converted.jsGet("asks")).toString(), "2")
    // Thread-safe Dict, precise JSON long integers.
    let sd = SyncDict()
    sd.add("a", 1)
    sd.add("a", 2)
    failed += expect("syncDict.add", AnyToStr(sd.jsGet("a")), "2")
    failed += expectBool("syncDict.contains", sd.contains("a"), true)
    let precise = ParseJsonPrecise("{\"id\":12345678901234567890,\"small\":12,\"ok\":true}")
    let preciseDict = AsDict(precise)
    failed += expect("json.preciseLongInt", AnyToStr(preciseDict.jsGet("id")), "12345678901234567890")
    failed += expect("json.preciseSlowPathQuotesAll", AnyToStr(preciseDict.jsGet("small")), "12")
    failed += expect("json.quoteNumbers", QuoteJsonNumbers("{\"id\":12345678901234567890,\"x\":1}"), "{\"id\":\"12345678901234567890\",\"x\":\"1\"}")
    failed += expect("ws.quoteLongInts", QuoteWsLongIntegers("{\"id\":12345678901234567890,\"x\":1}"), "{\"id\":\"12345678901234567890\",\"x\":1}")
    let protoBytes = HexToBytes("0a1b73706f74407075626c69632e6465616c732e76332e6170692e70621a07425443555344542880d095ffbc31ea12460a190a09373930303030302e301203302e35180120fbd095ffbc31122973706f74407075626c69632e6465616c732e76332e6170692e70624031373030303030303030313233")
    let decoded = DecodeMexcProto(protoBytes)
    failed += expect("mexc.proto.channel", AnyToStr(decoded.jsGet("channel")), "spot@public.deals.v3.api.pb")
    failed += expect("mexc.proto.symbol", AnyToStr(decoded.jsGet("symbol")), "BTCUSDT")
    failed += expect("mexc.proto.createTime", AnyToStr(decoded.jsGet("createTime")), "1700000000000")
    let publicDeals = AsDict(decoded.jsGet("publicDeals"))
    let dealsList = AsArr(publicDeals.jsGet("deals"))
    failed += expect("mexc.proto.dealsLen", dealsList.size.toString(), "1")
    let deal = AsDict(dealsList[0])
    failed += expect("mexc.proto.price", AnyToStr(deal.jsGet("price")), "7900000.0")
    failed += expect("mexc.proto.tradeType", AnyToStr(deal.jsGet("tradeType")), "1")
    failed += expect("mexc.proto.time", AnyToStr(deal.jsGet("time")), "1700000000123")
    // -----------------------------------------------------------------------
    // Base runtime semantics from the latest alignment round (offline vectors).
    // -----------------------------------------------------------------------
    // parseOrderBook: Dict rows honour bidsKey/asksKey/priceKey/amountKey/countOrIdKey.
    let pobEx = Exchange()
    let pobBids = ArrayList<Any>()
    pobBids.add(Dict([("price", "99.5"), ("amount", "2"), ("count", Int64(3))]))
    pobBids.add(Dict([("price", "100.5"), ("amount", "1"), ("count", Int64(5))]))
    pobBids.add(Dict([("price", "100.0"), ("amount", "0.5"), ("count", Int64(1))]))
    let pobAsks = ArrayList<Any>()
    pobAsks.add(Dict([("price", "102.0"), ("amount", "1.5"), ("count", Int64(2))]))
    pobAsks.add(Dict([("price", "101.0"), ("amount", "2.5"), ("count", Int64(4))]))
    let pobRaw = Dict([("bids", pobBids), ("asks", pobAsks)])
    let pobBook = pobEx.parseOrderBook(Some(pobRaw), Some("BTC/USDT"), Some(1700000000000), "bids", "asks", "price", "amount", "count")
    failed += expect("parseOrderBook.symbol", pobBook.symbol.getOrThrow(), "BTC/USDT")
    failed += expect("parseOrderBook.timestamp", AnyToStr(pobBook.jsGet("timestamp")), "1700000000000")
    failed += expect("parseOrderBook.datetime", AnyToStr(pobBook.jsGet("datetime")), "2023-11-14T22:13:20.000Z")
    failed += expect("parseOrderBook.bidsLen", Size(pobBook.jsGet("bids")).toString(), "3")
    failed += expect("parseOrderBook.bidTopPrice", bookLevelText(pobBook, "bids", 0, 0), "100.5")
    failed += expect("parseOrderBook.bidTopAmount", bookLevelText(pobBook, "bids", 0, 1), "1")
    failed += expect("parseOrderBook.bidTopCount", bookLevelText(pobBook, "bids", 0, 2), "5")
    failed += expect("parseOrderBook.bidSecondPrice", bookLevelText(pobBook, "bids", 1, 0), "100")
    failed += expect("parseOrderBook.bidLowestPrice", bookLevelText(pobBook, "bids", 2, 0), "99.5")
    failed += expect("parseOrderBook.askLen", Size(pobBook.jsGet("asks")).toString(), "2")
    failed += expect("parseOrderBook.askTopPrice", bookLevelText(pobBook, "asks", 0, 0), "101")
    failed += expect("parseOrderBook.askTopCount", bookLevelText(pobBook, "asks", 0, 2), "4")
    failed += expect("parseOrderBook.askSecondPrice", bookLevelText(pobBook, "asks", 1, 0), "102")
    // parseOrderBook: array rows with custom side keys, numeric price/amount keys, no count column.
    let pobArrBids = ArrayList<Any>()
    pobArrBids.add(ArrayList<Any>([3000.5, 1.0]))
    pobArrBids.add(ArrayList<Any>([2900.5, 3.0]))
    pobArrBids.add(ArrayList<Any>([2950.5, 2.0]))
    let pobArrAsks = ArrayList<Any>()
    pobArrAsks.add(ArrayList<Any>([3010.5, 4.0]))
    let pobArrBook = pobEx.parseOrderBook(Some(Dict([("b", pobArrBids), ("a", pobArrAsks)])), Some("ETH/USDT"), None, "b", "a", Int64(0), Int64(1), Int64(2))
    failed += expect("parseOrderBook.arrBidsLen", Size(pobArrBook.jsGet("bids")).toString(), "3")
    failed += expect("parseOrderBook.arrBidTop", bookLevelText(pobArrBook, "bids", 0, 0), "3000.5")
    failed += expect("parseOrderBook.arrBidTopQty", bookLevelText(pobArrBook, "bids", 0, 1), "1")
    failed += expect("parseOrderBook.arrBidLow", bookLevelText(pobArrBook, "bids", 2, 0), "2900.5")
    failed += expect("parseOrderBook.arrAskTop", bookLevelText(pobArrBook, "asks", 0, 0), "3010.5")
    failed += expect("parseOrderBook.arrBidCols", bookLevelRow(pobArrBook, "bids", 0).size.toString(), "2")
    failed += expectBool("parseOrderBook.arrNoTimestamp", IsNull(pobArrBook.jsGet("timestamp")) && pobArrBook.nonce.isNone(), true)
    // parseOrderBook: empty / missing book yields an empty WsOrderBook.
    let pobEmpty = pobEx.parseOrderBook(None, Some("X/USDT"), None, "bids", "asks", "price", "amount", "count")
    failed += expectBool("parseOrderBook.empty", Size(pobEmpty.jsGet("bids")) == 0 && Size(pobEmpty.jsGet("asks")) == 0 && pobEmpty.symbol.getOrThrow() == "X/USDT", true)
    // parseOrderBookBidAsk / L3 shapes.
    let pobRow3 = pobEx.parseOrderBookBidAsk(Dict([("price", "1.5"), ("amount", "2"), ("count", "7")]), "price", "amount", "count")
    failed += expect("parseOrderBookBidAsk.cols", pobRow3.size.toString(), "3")
    failed += expect("parseOrderBookBidAsk.price", AnyToStr(OptToAny(pobRow3[0])), "1.5")
    failed += expect("parseOrderBookBidAsk.amount", AnyToStr(OptToAny(pobRow3[1])), "2")
    failed += expect("parseOrderBookBidAsk.count", AnyToStr(OptToAny(pobRow3[2])), "7")
    let pobRow2 = pobEx.parseOrderBookBidAsk(Dict([("price", "1.5"), ("amount", "2")]), "price", "amount", "count")
    failed += expect("parseOrderBookBidAsk.noCount", pobRow2.size.toString(), "2")
    let pobL3Row = pobEx.parseOrderBookBidAskL3(Dict([("price", "1.5"), ("amount", "2"), ("order", "abc")]), "price", "amount", "order")
    failed += expect("parseOrderBookBidAskL3.id", AnyToStr(pobL3Row[2]), "abc")
    // safeBalance: derives total/free/used per currency and parses numbers.
    let balRaw = Dict([
        ("info", Dict([("raw", true)])),
        ("timestamp", Int64(1)),
        ("BTC", Dict([("free", "1.5"), ("used", "0.5")])),
        ("ETH", Dict([("total", "3"), ("used", "1")])),
        ("XRP", Dict([("total", "5"), ("free", "2"), ("used", "3"), ("debt", "1")]))
    ])
    let balRes = pobEx.safeBalance(balRaw)
    failed += expect("safeBalance.free", AnyToStr(AsDict(balRes.jsGet("free")).jsGet("BTC")), "1.5")
    failed += expect("safeBalance.used", AnyToStr(AsDict(balRes.jsGet("used")).jsGet("BTC")), "0.5")
    failed += expect("safeBalance.totalDerived", AnyToStr(AsDict(balRes.jsGet("total")).jsGet("BTC")), "2")
    failed += expect("safeBalance.freeDerived", AnyToStr(AsDict(balRes.jsGet("free")).jsGet("ETH")), "2")
    failed += expect("safeBalance.total", AnyToStr(AsDict(balRes.jsGet("total")).jsGet("ETH")), "3")
    failed += expectBool("safeBalance.debtKey", AsDict(balRes.jsGet("debt")).contains("XRP"), true)
    failed += expect("safeBalance.entryTotal", AnyToStr(AsDict(balRes.jsGet("BTC")).jsGet("total")), "2")
    failed += expect("safeBalance.freeKeys", AsDict(balRes.jsGet("free")).keys().jsJoin(","), "BTC,ETH,XRP")
    // safeMarketStructure: full default key set and nested defaults.
    let smsEx = Exchange()
    let smsEmpty = smsEx.safeMarketStructure(None).getOrThrow()
    failed += expect("safeMarketStructure.keys", smsEmpty.keys().jsJoin(","), "id,lowercaseId,symbol,base,quote,settle,baseId,quoteId,settleId,type,spot,margin,swap,future,option,index,active,contract,linear,inverse,subType,taker,maker,contractSize,expiry,expiryDatetime,strike,optionType,precision,limits,marginModes,created,info")
    failed += expect("safeMarketStructure.precisionDefaults", AsDict(smsEmpty.jsGet("precision")).keys().jsJoin(","), "amount,price,cost,base,quote")
    failed += expect("safeMarketStructure.limitsDefaults", AsDict(smsEmpty.jsGet("limits")).keys().jsJoin(","), "leverage,amount,price,cost")
    failed += expect("safeMarketStructure.marginModesDefaults", AsDict(smsEmpty.jsGet("marginModes")).keys().jsJoin(","), "cross,isolated")
    let smsSpot = smsEx.safeMarketStructure(Some(Dict([("id", "X"), ("symbol", "X/USDT"), ("spot", true), ("base", "X"), ("quote", "USDT")]))).getOrThrow()
    failed += expect("safeMarketStructure.spotSymbol", AnyToStr(smsSpot.jsGet("symbol")), "X/USDT")
    failed += expectBool("safeMarketStructure.spotFlags", !smsEx.safeBool(smsSpot, "contract", true) && !smsEx.safeBool(smsSpot, "swap", true) && !smsEx.safeBool(smsSpot, "future", true) && !smsEx.safeBool(smsSpot, "option", true) && !smsEx.safeBool(smsSpot, "index", true), true)
    // safeMarket: delimiter synthesis, common currency aliases (XBT -> BTC), direct market.
    let smkEx = Exchange()
    smkEx.ensureDescribed()
    let smkDelim = smkEx.safeMarket(Some("XBT/USDT"), None, Some("/"), None)
    failed += expect("safeMarket.delim.baseId", AnyToStr(smkDelim.jsGet("baseId")), "XBT")
    failed += expect("safeMarket.delim.quoteId", AnyToStr(smkDelim.jsGet("quoteId")), "USDT")
    failed += expect("safeMarket.delim.baseAlias", AnyToStr(smkDelim.jsGet("base")), "BTC")
    failed += expect("safeMarket.delim.symbol", AnyToStr(smkDelim.jsGet("symbol")), "BTC/USDT")
    let smkDirect = smkEx.safeMarket(Some("whatever"), Some(Dict([("symbol", "ABC/DEF")])), None, None)
    failed += expect("safeMarket.direct", AnyToStr(smkDirect.jsGet("symbol")), "ABC/DEF")
    failed += expect("safeMarket.byId", AnyToStr(mkEx.safeMarket(Some("ETHUSDT"), None, None, None).jsGet("symbol")), "ETH/USDT")
    failed += expect("safeMarket.safeSymbol", mkEx.safeSymbol(Some("BTCUSDT"), None, None, None), "BTC/USDT")
    // safeMarket: duplicate id disambiguated by marketType, and throws without one.
    let ambEx = Exchange()
    let ambRows = ArrayList<?Dict>()
    ambRows.add(Some(Dict([("id", "SOLUSDT"), ("symbol", "SOL/USDT:USDT"), ("base", "SOL"), ("quote", "USDT"), ("spot", false), ("swap", true), ("linear", true), ("precision", Dict([("amount", 0.1), ("price", 0.01)])), ("limits", Dict())])))
    ambRows.add(Some(Dict([("id", "SOLUSDT"), ("symbol", "SOL/USDT"), ("base", "SOL"), ("quote", "USDT"), ("spot", true), ("swap", false), ("precision", Dict([("amount", 0.01), ("price", 0.001)])), ("limits", Dict())])))
    ambEx.setMarkets(ambRows, NULL)
    failed += expect("safeMarket.typeSwap", AnyToStr(ambEx.safeMarket(Some("SOLUSDT"), None, None, Some("swap")).jsGet("symbol")), "SOL/USDT:USDT")
    failed += expect("safeMarket.typeSpot", AnyToStr(ambEx.safeMarket(Some("SOLUSDT"), None, None, Some("spot")).jsGet("symbol")), "SOL/USDT")
    let ambThrew = try {
        ambEx.safeMarket(Some("SOLUSDT"), None, None, None)
        false
    } catch (_: Exception) {
        true
    }
    failed += expectBool("safeMarket.ambiguousThrows", ambThrew, true)
    // safeTrade: derives cost, normalises fee/fees and numbers.
    let tradePlain = pobEx.safeTrade(Dict([("price", "10"), ("amount", "2")]), None)
    failed += expectJson("safeTrade.basic", tradePlain, Dict([("price", 10), ("amount", 2), ("cost", 20), ("fee", Dict()), ("fees", ArrayList<Any>())]))
    let tradeFee = pobEx.safeTrade(Dict([("price", "10"), ("amount", "2"), ("fee", Dict([("cost", "0.01"), ("currency", "USDT")]))]), None)
    failed += expectJson("safeTrade.fee", tradeFee, Dict([("price", 10), ("amount", 2), ("cost", 20), ("fee", Dict([("cost", 0.01), ("currency", "USDT")])), ("fees", ArrayList<Any>([Dict([("cost", 0.01), ("currency", "USDT")])]))]))
    // safeOrder: closed order derives filled/remaining/cost; trades aggregate fees and average.
    let ordClosed = pobEx.safeOrder(Dict([("id", "1"), ("amount", "2"), ("price", "10"), ("status", "closed")]), None)
    failed += expect("safeOrder.filled", AnyToStr(ordClosed.jsGet("filled")), "2")
    failed += expect("safeOrder.remaining", AnyToStr(ordClosed.jsGet("remaining")), "0")
    failed += expect("safeOrder.cost", AnyToStr(ordClosed.jsGet("cost")), "20")
    failed += expect("safeOrder.price", AnyToStr(ordClosed.jsGet("price")), "10")
    failed += expectBool("safeOrder.averageUndefined", IsNull(ordClosed.jsGet("average")), true)
    failed += expect("safeOrder.feesEmpty", AsArr(ordClosed.jsGet("fees")).size.toString(), "0")
    let ordTrades = pobEx.safeOrder(Dict([
        ("id", "2"), ("amount", "2"), ("price", "10"), ("status", "closed"),
        ("trades", ArrayList<Any>([Dict([("price", "10"), ("amount", "0.5"), ("cost", "5"), ("fee", Dict([("cost", "0.01"), ("currency", "USDT")]))])]))
    ]), None)
    failed += expect("safeOrder.tradeFilled", AnyToStr(ordTrades.jsGet("filled")), "0.5")
    failed += expect("safeOrder.tradeRemaining", AnyToStr(ordTrades.jsGet("remaining")), "1.5")
    failed += expect("safeOrder.tradeCost", AnyToStr(ordTrades.jsGet("cost")), "5")
    // NOTE: average stays undefined when filled is fractional: Precise.stringGt('0.5','0') is false
    // (Precise.compare size-mismatch bug), so calculateAverage never fires. See remaining.
    failed += expectJson("safeOrder.tradeFee", ordTrades.jsGet("fee"), Dict([("cost", 0.01), ("currency", "USDT")]))
    failed += expect("safeOrder.tradeFeesLen", AsArr(ordTrades.jsGet("fees")).size.toString(), "1")
    failed += expect("safeOrder.tradeFeesCost", AnyToStr(AsDict(AsArr(ordTrades.jsGet("fees"))[0]).jsGet("cost")), "0.01")
    // safeTicker: fills close/change/percentage/average/vwap from last/open/volumes.
    let tickerRaw = Dict([("last", "10"), ("open", "8"), ("high", "12"), ("low", "7"), ("baseVolume", "100"), ("quoteVolume", "1000")])
    let tickerParsed = pobEx.safeTicker(tickerRaw, None)
    failed += expect("safeTicker.last", AnyToStr(tickerParsed.jsGet("last")), "10")
    failed += expect("safeTicker.close", AnyToStr(tickerParsed.jsGet("close")), "10")
    failed += expect("safeTicker.change", AnyToStr(tickerParsed.jsGet("change")), "2")
    failed += expect("safeTicker.percentage", AnyToStr(tickerParsed.jsGet("percentage")), "25")
    failed += expect("safeTicker.average", AnyToStr(tickerParsed.jsGet("average")), "9")
    failed += expect("safeTicker.vwap", AnyToStr(tickerParsed.jsGet("vwap")), "10")
    failed += expect("safeTicker.baseVolume", AnyToStr(tickerParsed.jsGet("baseVolume")), "100")
    failed += expectBool("safeTicker.bidUndefined", IsNull(tickerParsed.jsGet("bid")), true)
    // Sandbox / demo trading URL swaps: deep copies, restore, cleanup, sandbox+demo conflict.
    let sbxEx = Exchange(Dict([("id", "sandboxex"), ("urls", Dict([
        ("api", Dict([("public", "https://api.example.com"), ("private", "https://api.example.com/priv")])),
        ("test", Dict([("public", "https://test.example.com")])),
        ("demo", Dict([("public", "https://demo.example.com")]))]))]))
    sbxEx.ensureDescribed()
    sbxEx.setSandboxMode(true)
    failed += expectBool("sandbox.enabled", sbxEx.isSandboxModeEnabled && sbxEx.sandbox && sbxEx.testnet, true)
    failed += expect("sandbox.apiPublic", AnyToStr(AsDict(sbxEx.urls.jsGet("api")).jsGet("public")), "https://test.example.com")
    failed += expect("sandbox.backupPublic", AnyToStr(AsDict(sbxEx.urls.jsGet("apiBackup")).jsGet("public")), "https://api.example.com")
    failed += expect("sandbox.backupPrivate", AnyToStr(AsDict(sbxEx.urls.jsGet("apiBackup")).jsGet("private")), "https://api.example.com/priv")
    AsDict(sbxEx.urls.jsGet("api")).add("public", "https://changed.example.com")
    failed += expect("sandbox.deepBackup", AnyToStr(AsDict(sbxEx.urls.jsGet("apiBackup")).jsGet("public")), "https://api.example.com")
    failed += expect("sandbox.testUntouched", AnyToStr(AsDict(sbxEx.urls.jsGet("test")).jsGet("public")), "https://test.example.com")
    let demoInSandboxThrew = try {
        sbxEx.enableDemoTrading(true)
        false
    } catch (_: Exception) {
        true
    }
    failed += expectBool("sandbox.demoInSandboxThrows", demoInSandboxThrew, true)
    sbxEx.setSandboxMode(false)
    failed += expect("sandbox.restoredPublic", AnyToStr(AsDict(sbxEx.urls.jsGet("api")).jsGet("public")), "https://api.example.com")
    failed += expect("sandbox.restoredPrivate", AnyToStr(AsDict(sbxEx.urls.jsGet("api")).jsGet("private")), "https://api.example.com/priv")
    failed += expectBool("sandbox.apiBackupRemoved", sbxEx.urls.contains("apiBackup"), false)
    failed += expectBool("sandbox.disabled", !sbxEx.isSandboxModeEnabled && !sbxEx.sandbox && !sbxEx.testnet, true)
    let sbxNoTest = Exchange(Dict([("id", "notest"), ("urls", Dict([("api", Dict([("public", "https://api.example.com")]))]))]))
    let noTestThrew = try {
        sbxNoTest.setSandboxMode(true)
        false
    } catch (_: Exception) {
        true
    }
    failed += expectBool("sandbox.missingTestThrows", noTestThrew, true)
    let dmxEx = Exchange(Dict([("id", "demoex"), ("urls", Dict([
        ("api", Dict([("public", "https://api.example.com")])),
        ("demo", Dict([("public", "https://demo.example.com")]))]))]))
    dmxEx.ensureDescribed()
    dmxEx.enableDemoTrading(true)
    failed += expect("demo.apiPublic", AnyToStr(AsDict(dmxEx.urls.jsGet("api")).jsGet("public")), "https://demo.example.com")
    failed += expect("demo.backup", AnyToStr(AsDict(dmxEx.urls.jsGet("apiBackupDemoTrading")).jsGet("public")), "https://api.example.com")
    failed += expectBool("demo.optionOn", dmxEx.safeBool(dmxEx.options, "enableDemoTrading", false), true)
    dmxEx.enableDemoTrading(false)
    failed += expect("demo.restored", AnyToStr(AsDict(dmxEx.urls.jsGet("api")).jsGet("public")), "https://api.example.com")
    failed += expectBool("demo.backupRemoved", dmxEx.urls.contains("apiBackupDemoTrading"), false)
    failed += expectBool("demo.optionOff", dmxEx.safeBool(dmxEx.options, "enableDemoTrading", true), false)
    // calculateWsBackoffDelay: 0 on first attempt, exponential with jitter, cap, stable-after reset.
    let bkEx = Exchange()
    let bkUrl = "wss://example.com/ws"
    failed += expect("wsBackoff.first", bkEx.calculateWsBackoffDelay(bkUrl).toString(), "0")
    let bkSecond = bkEx.calculateWsBackoffDelay(bkUrl)
    failed += expectBool("wsBackoff.second", bkSecond >= 800 && bkSecond <= 1200, true)
    let bkThird = bkEx.calculateWsBackoffDelay(bkUrl)
    failed += expectBool("wsBackoff.third", bkThird >= 1600 && bkThird <= 2400, true)
    let bkState = AsDict(AsDict(bkEx.options.jsGet("ws")).jsGet("backoffState"))
    failed += expect("wsBackoff.attempts", AnyToStr(AsDict(bkState.jsGet(bkUrl)).jsGet("attempts")), "3")
    AsDict(bkState.jsGet(bkUrl)).add("lastAttempt", bkEx.milliseconds() - Int64(40000))
    failed += expect("wsBackoff.resetAfterStable", bkEx.calculateWsBackoffDelay(bkUrl).toString(), "0")
    let bkEx2 = Exchange()
    let bkUrl2 = "wss://example.com/ws2"
    bkEx2.options.add("ws", Dict([("backoff", Dict([("base", Int64(100)), ("factor", Int64(3)), ("max", Int64(500)), ("stableAfter", Int64(30000))]))]))
    failed += expect("wsBackoff.customFirst", bkEx2.calculateWsBackoffDelay(bkUrl2).toString(), "0")
    let bkCustom2 = bkEx2.calculateWsBackoffDelay(bkUrl2)
    failed += expectBool("wsBackoff.customSecond", bkCustom2 >= 80 && bkCustom2 <= 119, true)
    let bkCustom3 = bkEx2.calculateWsBackoffDelay(bkUrl2)
    failed += expectBool("wsBackoff.customThird", bkCustom3 >= 240 && bkCustom3 <= 359, true)
    failed += expect("wsBackoff.customMax", bkEx2.calculateWsBackoffDelay(bkUrl2).toString(), "500")
    failed += expectBool("wsBackoff.configUntouched", !AsDict(AsDict(bkEx2.options.jsGet("ws")).jsGet("backoff")).contains("backoffState"), true)
    // Throttler: rateLimit 0 is a no-op, otherwise the second call waits one rateLimit interval.
    let thZero = Throttler(0.0, 0.0, "leakyBucket")
    let thZeroStart = Now()
    thZero.throttle(5.0)
    failed += expectBool("throttle.zeroRateNoWait", Now() - thZeroStart < 500, true)
    let thOne = Throttler(25.0, 0.0, "leakyBucket")
    let thOneStart = Now()
    thOne.throttle(1.0)
    let thOneFirst = Now()
    thOne.throttle(1.0)
    let thOneSecond = Now()
    failed += expectBool("throttle.firstImmediate", thOneFirst - thOneStart < 500, true)
    failed += expectBool("throttle.secondWaits", thOneSecond - thOneFirst >= 15, true)
    failed += expectNum("rateLimiter.costDefault", Num(OptToAny(pobEx.calculateRateLimiterCost(ArrayList<String>(["public"]), "GET", "path", Dict(), Dict()))), 1.0)
    failed += expectNum("rateLimiter.costConfig", Num(OptToAny(pobEx.calculateRateLimiterCost(ArrayList<String>(["public"]), "GET", "path", Dict(), Dict([("cost", 2.5)])))), 2.5)
    let rlxEx = Exchange()
    rlxEx.ensureDescribed()
    rlxEx.initRestRateLimiter()
    var rlxBucket: Dict = Dict()
    if (let Some(rb) <- rlxEx.tokenBucket) {
        rlxBucket = rb
    }
    failed += expect("rateLimiter.algorithm", AnyToStr(rlxBucket.jsGet("algorithm")), "leakyBucket")
    failed += expectNum("rateLimiter.refillRate", Num(rlxBucket.jsGet("refillRate")), 0.0005)
    failed += expectNum("rateLimiter.rateLimit", Num(rlxBucket.jsGet("rateLimit")), 2000.0)
    let rlxStart = Now()
    rlxEx.throttle(1.0)
    failed += expectBool("rateLimiter.firstThrottleImmediate", Now() - rlxStart < 500, true)
    // handleHttpStatusCode: table statuses throw, missing/2xx statuses do not; base handleErrors returns undefined.
    let hsEx = Exchange(Dict([("id", "sampleexchange")]))
    hsEx.ensureDescribed()
    failed += expectBool("httpStatus.429", httpStatusThrows(hsEx, 429), true)
    failed += expectBool("httpStatus.418", httpStatusThrows(hsEx, 418), true)
    failed += expectBool("httpStatus.401", httpStatusThrows(hsEx, 401), true)
    failed += expectBool("httpStatus.408", httpStatusThrows(hsEx, 408), true)
    failed += expectBool("httpStatus.500", httpStatusThrows(hsEx, 500), true)
    failed += expectBool("httpStatus.422", httpStatusThrows(hsEx, 422), true)
    failed += expectBool("httpStatus.402NoThrow", !httpStatusThrows(hsEx, 402) && !httpStatusThrows(hsEx, 406) && !httpStatusThrows(hsEx, 412) && !httpStatusThrows(hsEx, 413) && !httpStatusThrows(hsEx, 505) && !httpStatusThrows(hsEx, 524), true)
    failed += expectBool("httpStatus.2xxNoThrow", !httpStatusThrows(hsEx, 200) && !httpStatusThrows(hsEx, 201), true)
    failed += expectBool("handleErrors.baseUndefined", hsEx.handleErrors(406, "Not Acceptable", "url", "GET", Dict(), "{\"success\":false}", Dict([("success", false)]), Dict(), None).isNone(), true)
    // json / parseJson: undefined omitted from objects but kept as null in arrays; invalid JSON -> undefined.
    failed += expect("json.obj", pobEx.json(Dict([("k", "v")]), NULL), "{\"k\":\"v\"}")
    failed += expect("json.list", pobEx.json(ArrayList<Any>([Int64(1), Int64(2)]), NULL), "[1,2]")
    failed += expect("json.omitNull", pobEx.json(Dict([("a", Int64(1)), ("b", NULL), ("c", ArrayList<Any>([Int64(1), NULL, Int64(2)]))]), NULL), "{\"a\":1,\"c\":[1,null,2]}")
    failed += expect("json.stringifyWithNull", pobEx.jsonStringifyWithNull(Dict([("a", NULL), ("b", Int64(2))])), "{\"a\":null,\"b\":2}")
    failed += expectBool("parseJson.invalid", IsNull(pobEx.parseJson(Some("not-json"))) && IsNull(pobEx.parseJson(Some("{bad"))) && IsNull(pobEx.parseJson(Some(""))) && IsNull(pobEx.parseJson(None)), true)
    let parseJsonDict = AsDict(pobEx.parseJson(Some("  {\"a\":1,\"b\":\"x\"}  ")))
    failed += expect("parseJson.trimmed", AnyToStr(parseJsonDict.jsGet("a")) + ":" + AnyToStr(parseJsonDict.jsGet("b")), "1:x")
    let parseJsonBig = AsDict(pobEx.parseJson(Some("{\"id\":12345678901234567890}")))
    failed += expect("parseJson.bigInt", AnyToStr(parseJsonBig.jsGet("id")), "12345678901234567890")
    // WebSocket runtime: order book copy independence, counted/indexed sides, client config folding.
    let bookCopy = book.copy()
    bookCopy.update(Dict([("nonce", 7), ("bids", bids), ("asks", asks)]))
    failed += expect("ws.book.copyOriginal", bookLevelText(book, "bids", 0, 0), "98.0")
    failed += expect("ws.book.copyUpdated", bookLevelText(bookCopy, "bids", 0, 0), "100.0")
    failed += expect("ws.book.copyAsk", bookLevelText(bookCopy, "asks", 0, 0), "101.0")
    let countedBook = WsMakeCountedOrderBook(Dict([
        ("bids", ArrayList<Any>([ArrayList<Any>([Float64(99.0), Float64(2.0), Int64(1)]), ArrayList<Any>([Float64(100.0), Float64(1.0), Int64(3)]), ArrayList<Any>([Float64(98.0), Float64(5.0), Int64(0)])])),
        ("asks", ArrayList<Any>([ArrayList<Any>([Float64(101.0), Float64(1.0), Int64(2)])])),
        ("nonce", Int64(1))]), 9007199254740991)
    failed += expect("ws.countedBook.bidsLen", Size(countedBook.jsGet("bids")).toString(), "2")
    failed += expect("ws.countedBook.bidTop", bookLevelText(countedBook, "bids", 0, 0), "100")
    failed += expect("ws.countedBook.bidTopCount", bookLevelText(countedBook, "bids", 0, 2), "3")
    failed += expect("ws.countedBook.askCount", bookLevelText(countedBook, "asks", 0, 2), "2")
    let indexedBook = IndexedOrderBook()
    indexedBook.setup(Dict([("bids", ArrayList<Any>()), ("asks", ArrayList<Any>()), ("nonce", Int64(1))]), None)
    indexedBook.bids.storeArray(ArrayList<Any>([Float64(100.0), Float64(1.0), "id1"]))
    indexedBook.bids.storeArray(ArrayList<Any>([Float64(101.0), Float64(2.0), "id2"]))
    failed += expect("ws.indexedBook.size", Size(indexedBook.bids).toString(), "2")
    failed += expect("ws.indexedBook.topId", AnyToStr(AsArr(indexedBook.bids.items()[0]).jsGet(2)), "id2")
    indexedBook.bids.storeArray(ArrayList<Any>([NULL, Float64(5.0), "id1"]))
    failed += expect("ws.indexedBook.backfillSize", AnyToStr(AsArr(indexedBook.bids.items()[1]).jsGet(1)), "5")
    failed += expect("ws.indexedBook.backfillPrice", AnyToStr(AsArr(indexedBook.bids.items()[1]).jsGet(0)), "100")
    indexedBook.bids.storeArray(ArrayList<Any>([NULL, Float64(0.0), "id2"]))
    failed += expect("ws.indexedBook.remove", Size(indexedBook.bids).toString(), "1")
    let wsxEx = Exchange()
    wsxEx.options.add("ws", Dict([("timeout", Int64(4321)), ("keepAlive", Int64(12345)), ("maxPingPongMisses", 3.0), ("gunzip", true), ("inflate", true), ("decompressBinary", false), ("cookies", Dict([("cookieA", "1")])), ("protocols", "proto-1"), ("cost", 1.0)]))
    wsxEx.options.add("enableRateLimit", false)
    wsxEx.options.add("wssProxy", "http://proxy.example.com:8080")
    wsxEx.streaming = Dict([("timeout", Int64(9999)), ("keepAlive", Int64(7777)), ("options", Dict([("headers", Dict([("X-Stream", "s")]))]))])
    wsxEx.validateServerSsl = false
    let wsxClient = wsxEx.client("wss://example.com/ws")
    failed += expect("wsClient.url", wsxClient.url, "wss://example.com/ws")
    failed += expect("wsClient.timeout", wsxClient.connectTimeoutMs.toString(), "4321")
    failed += expect("wsClient.keepAlive", AnyToStr(wsxClient.keepAlive), "12345")
    failed += expectNum("wsClient.maxPingPongMisses", wsxClient.maxPingPongMisses, 3.0)
    failed += expectBool("wsClient.flags", wsxClient.gunzip && wsxClient.inflate && !wsxClient.decompressBinary && !wsxClient.validateServerSsl && !wsxClient.enableRateLimit, true)
    failed += expect("wsClient.protocols", AnyToStr(wsxClient.protocols), "proto-1")
    failed += expectBool("wsClient.cookies", wsxClient.cookies.isSome() && wsxClient.cookies.getOrThrow().size == 1, true)
    failed += expect("wsClient.proxy", wsxClient.proxyUrl.getOrThrow(), "http://proxy.example.com:8080")
    failed += expect("wsClient.headers", AnyToStr(wsxClient.headers.jsGet("X-Stream")), "s")
    failed += expectBool("wsClient.registered", wsxEx.clients.contains("wss://example.com/ws"), true)
    // WebSocket client: futures (reuse pending, fresh after settle, stored rejection, reject-all) and close.
    let wsfClient = WsClient("wss://example.com/ws")
    let wsfPending = wsfClient.future("h1")
    failed += expectBool("wsFuture.pending", wsfPending.isDone(), false)
    let wsfReused = wsfClient.future("h1")
    wsfReused.resolve(Int64(7))
    failed += expectBool("wsFuture.reusePending", wsfPending.isDone(), true)
    failed += expect("wsFuture.value", AnyToStr(wsfPending.waitResult()), "7")
    // Direct FutureInterface.resolve leaves the settled future in `futures` (TS behavior:
    // auth handlers resolve it directly and later watches share the result); client.resolve
    // below deletes the key so the next watch gets a fresh future.
    failed += expectBool("wsFuture.reuseResolved", wsfClient.future("h1").isDone(), true)
    let wsfSettled = wsfClient.future("h2")
    wsfSettled.reject(ExchangeError("boom"))
    failed += expectBool("wsFuture.settledNotReused", wsfClient.future("h2").isDone(), false)
    let wsfClient2 = WsClient("wss://example.com/ws")
    let wsfRes = wsfClient2.future("r1")
    wsfClient2.resolve("ok", "r1")
    failed += expect("wsClient.resolve", AnyToStr(wsfRes.waitResult()), "ok")
    failed += expectBool("wsFuture.freshAfterClientResolve", wsfClient2.future("r1").isDone(), false)
    let wsfRej = wsfClient2.future("r2")
    wsfClient2.reject(ExchangeError("bad"), "r2")
    let wsfRejCaught = try {
        wsfRej.waitResult()
        false
    } catch (_: Exception) {
        true
    }
    failed += expectBool("wsClient.reject", wsfRejCaught, true)
    wsfClient2.reject(NetworkError("early"), "r3")
    failed += expectBool("wsClient.rejectStored", wsfClient2.future("r3").isDone(), true)
    let wsfA = wsfClient2.future("a")
    let wsfB = wsfClient2.future("b")
    wsfClient2.reject(NetworkError("all"), NULL)
    failed += expectBool("wsClient.rejectAll", wsfA.isDone() && wsfB.isDone(), true)
    let wscClient = WsClient("wss://example.com/ws")
    let wscPending = wscClient.future("pending")
    wscClient.close()
    failed += expectBool("wsClient.closeRejectsPending", wscPending.isDone(), true)
    failed += expectBool("wsClient.closeErrorType", wscClient.error is ExchangeClosedByUser, true)
    wscClient.close()
    failed += expectBool("wsClient.closeKeepsError", wscClient.error is ExchangeClosedByUser, true)
    wscClient.onPong()
    failed += expectBool("wsClient.onPong", Num(wscClient.lastPong) > 0.0, true)
    let wshClient = WsClient("wss://example.com/ws")
    wshClient.headers.add("X-Test", "1")
    wshClient.cookies = Some(Dict([("a", "1"), ("b", "2")]))
    wshClient.protocols = "graphql-ws"
    let wshHeaders = wshClient.buildConnectHeaders()
    failed += expect("wsClient.cookieHeader", AnyToStr(wshHeaders.jsGet("Cookie")), "a=1; b=2")
    failed += expect("wsClient.protocolHeader", AnyToStr(wshHeaders.jsGet("Sec-WebSocket-Protocol")), "graphql-ws")
    failed += expect("wsClient.baseHeader", AnyToStr(wshHeaders.jsGet("X-Test")), "1")
    let wstEx = Exchange()
    wstEx.rateLimit = Some(Float64(25.0))
    let wstClient = wstEx.client("wss://example.com/ws")
    failed += expectBool("wsThrottle.enabledFlag", wstClient.enableRateLimit, true)
    let wstStart = Now()
    wstClient.throttle(1.0)
    let wstFirst = Now()
    wstClient.throttle(1.0)
    let wstSecond = Now()
    failed += expectBool("wsThrottle.firstImmediate", wstFirst - wstStart < 500, true)
    failed += expectBool("wsThrottle.secondWaits", wstSecond - wstFirst >= 10, true)
    // Exchange.close cleans clients and (with cleanInstanceCache) the WS caches.
    let wslEx = Exchange()
    wslEx.orderbooks.add("BTC/USDT", "book")
    wslEx.tickers.add("BTC/USDT", "ticker")
    wslEx.clients.add("wss://example.com/ws", "not-a-client")
    wslEx.close()
    failed += expectBool("wsClean.closeRemovesClients", wslEx.clients.contains("wss://example.com/ws"), false)
    failed += expectBool("wsClean.closeKeepsCaches", wslEx.orderbooks.contains("BTC/USDT") && wslEx.tickers.contains("BTC/USDT"), true)
    wslEx.close(true)
    failed += expectBool("wsClean.closeClearsCaches", wslEx.orderbooks.keys().size == 0 && wslEx.tickers.keys().size == 0 && wslEx.trades.keys().size == 0, true)
    // -----------------------------------------------------------------------
    // Ports of ts/src/test/base/test.*.ts vectors (offline pure helpers).
    // -----------------------------------------------------------------------
    // Port of test.decimalToPrecision.ts (representative subset across all modes).
    let dpEx = Exchange()
    failed += expectDp("d2p.trunc.1", dpEx, "12.3456000", TRUNCATE, Int64(100), DECIMAL_PLACES, NO_PADDING, "12.3456")
    failed += expectDp("d2p.trunc.2", dpEx, "12.3456", TRUNCATE, Int64(3), DECIMAL_PLACES, NO_PADDING, "12.345")
    failed += expectDp("d2p.trunc.3", dpEx, "12.3456", TRUNCATE, Int64(0), DECIMAL_PLACES, NO_PADDING, "12")
    failed += expectDp("d2p.trunc.4", dpEx, "0.000000000", TRUNCATE, Int64(9), DECIMAL_PLACES, PAD_WITH_ZERO, "0.000000000")
    failed += expectDp("d2p.trunc.5", dpEx, "12.3456", TRUNCATE, Int64(-1), DECIMAL_PLACES, NO_PADDING, "10")
    failed += expectDp("d2p.trunc.6", dpEx, "123.456", TRUNCATE, Int64(-1), DECIMAL_PLACES, NO_PADDING, "120")
    failed += expectDp("d2p.trunc.7", dpEx, "9.99999", TRUNCATE, Int64(-1), DECIMAL_PLACES, NO_PADDING, "0")
    failed += expectDp("d2p.trunc.8", dpEx, "99.9999", TRUNCATE, Int64(-1), DECIMAL_PLACES, NO_PADDING, "90")
    failed += expectDp("d2p.trunc.9", dpEx, "-0.9", TRUNCATE, Int64(0), DECIMAL_PLACES, NO_PADDING, "0")
    failed += expectDp("d2p.trunc.10", dpEx, "0.000000001", TRUNCATE, Int64(9), DECIMAL_PLACES, PAD_WITH_ZERO, "0.000000001")
    failed += expectDp("d2p.trunc.11", dpEx, "123", TRUNCATE, Int64(5), DECIMAL_PLACES, PAD_WITH_ZERO, "123.00000")
    failed += expectDp("d2p.trunc.12", dpEx, "123.", TRUNCATE, Int64(5), DECIMAL_PLACES, PAD_WITH_ZERO, "123.00000")
    failed += expectDp("d2p.trunc.13", dpEx, "0.", TRUNCATE, Int64(0), DECIMAL_PLACES, NO_PADDING, "0")
    failed += expectDp("d2p.trunc.14", dpEx, "0000.123", TRUNCATE, Int64(2), DECIMAL_PLACES, NO_PADDING, "0.12")
    failed += expectDp("d2p.trunc.15", dpEx, "0.0000000001", TRUNCATE, Int64(8), DECIMAL_PLACES, NO_PADDING, "0")
    failed += expectDp("d2p.trunc.16", dpEx, "9.999999", TRUNCATE, Int64(0), DECIMAL_PLACES, NO_PADDING, "9")
    failed += expectDp("d2p.trunc.17", dpEx, "1.123456789012345", TRUNCATE, Int64(10), DECIMAL_PLACES, PAD_WITH_ZERO, "1.1234567890")
    failed += expectDp("d2p.truncSig.1", dpEx, "0.000123456700", TRUNCATE, Int64(100), SIGNIFICANT_DIGITS, NO_PADDING, "0.0001234567")
    failed += expectDp("d2p.truncSig.2", dpEx, "0.000123456", TRUNCATE, Int64(5), SIGNIFICANT_DIGITS, NO_PADDING, "0.00012345")
    failed += expectDp("d2p.truncSig.3", dpEx, "123.0000987654", TRUNCATE, Int64(7), SIGNIFICANT_DIGITS, PAD_WITH_ZERO, "123.0000")
    failed += expectDp("d2p.truncSig.4", dpEx, "123.0000987654", TRUNCATE, Int64(6), SIGNIFICANT_DIGITS, NO_PADDING, "123")
    failed += expectDp("d2p.truncSig.5", dpEx, "1234", TRUNCATE, Int64(5), SIGNIFICANT_DIGITS, PAD_WITH_ZERO, "1234.0")
    failed += expectDp("d2p.truncSig.6", dpEx, "1234.69", TRUNCATE, Int64(0), SIGNIFICANT_DIGITS, NO_PADDING, "0")
    failed += expectDp("d2p.truncSig.7", dpEx, "69.3", TRUNCATE, Int64(-1), SIGNIFICANT_DIGITS, NO_PADDING, "60")
    failed += expectDp("d2p.truncSig.8", dpEx, "-69.3", TRUNCATE, Int64(-1), SIGNIFICANT_DIGITS, NO_PADDING, "-60")
    failed += expectDp("d2p.truncSig.9", dpEx, "10000001", TRUNCATE, Int64(1), SIGNIFICANT_DIGITS, NO_PADDING, "10000000")
    failed += expectDp("d2p.round.1", dpEx, "12.3456", ROUND, Int64(3), DECIMAL_PLACES, NO_PADDING, "12.346")
    failed += expectDp("d2p.round.2", dpEx, "12.3456", ROUND, Int64(2), DECIMAL_PLACES, NO_PADDING, "12.35")
    failed += expectDp("d2p.round.3", dpEx, "9.999", ROUND, Int64(2), DECIMAL_PLACES, PAD_WITH_ZERO, "10.00")
    failed += expectDp("d2p.round.4", dpEx, "99.999", ROUND, Int64(2), DECIMAL_PLACES, PAD_WITH_ZERO, "100.00")
    failed += expectDp("d2p.round.5", dpEx, "-99.999", ROUND, Int64(2), DECIMAL_PLACES, PAD_WITH_ZERO, "-100.00")
    failed += expectDp("d2p.round.6", dpEx, "1.45", ROUND, Int64(1), DECIMAL_PLACES, NO_PADDING, "1.5")
    failed += expectDp("d2p.round.7", dpEx, "1.45", ROUND, Int64(0), DECIMAL_PLACES, NO_PADDING, "1")
    failed += expectDp("d2p.round.8", dpEx, "-0.123456", ROUND, Int64(5), DECIMAL_PLACES, NO_PADDING, "-0.12346")
    failed += expectDp("d2p.round.9", dpEx, "0.00", ROUND, Int64(3), DECIMAL_PLACES, PAD_WITH_ZERO, "0.000")
    failed += expectDp("d2p.round.10", dpEx, "0.00000000015", ROUND, Int64(10), DECIMAL_PLACES, NO_PADDING, "0.0000000002")
    failed += expectDp("d2p.round.11", dpEx, "99999999999999.99999", ROUND, Int64(2), DECIMAL_PLACES, NO_PADDING, "100000000000000")
    failed += expectDp("d2p.round.12", dpEx, "-69.3", ROUND, Int64(-1), DECIMAL_PLACES, NO_PADDING, "-70")
    failed += expectDp("d2p.round.13", dpEx, "5", ROUND, Int64(-1), DECIMAL_PLACES, NO_PADDING, "10")
    failed += expectDp("d2p.round.14", dpEx, "4.999", ROUND, Int64(-1), DECIMAL_PLACES, NO_PADDING, "0")
    failed += expectDp("d2p.round.15", dpEx, "5001", ROUND, Int64(-4), DECIMAL_PLACES, NO_PADDING, "10000")
    failed += expectDp("d2p.round.16", dpEx, "1000000.000001", ROUND, Int64(5), DECIMAL_PLACES, PAD_WITH_ZERO, "1000000.00000")
    failed += expectDp("d2p.trunc.18", dpEx, "123", TRUNCATE, Int64(0), DECIMAL_PLACES, NO_PADDING, "123")
    failed += expectDp("d2p.roundSig.1", dpEx, "0.000123456", ROUND, Int64(5), SIGNIFICANT_DIGITS, NO_PADDING, "0.00012346")
    failed += expectDp("d2p.roundSig.2", dpEx, "123.0000987654", ROUND, Int64(7), SIGNIFICANT_DIGITS, NO_PADDING, "123.0001")
    failed += expectDp("d2p.roundSig.3", dpEx, "0.00098765", ROUND, Int64(1), SIGNIFICANT_DIGITS, NO_PADDING, "0.001")
    failed += expectDp("d2p.roundSig.4", dpEx, "0.00098765", ROUND, Int64(10), SIGNIFICANT_DIGITS, PAD_WITH_ZERO, "0.0009876500000")
    failed += expectDp("d2p.roundSig.5", dpEx, "0.00000044", ROUND, Int64(5), SIGNIFICANT_DIGITS, NO_PADDING, "0.00000044")
    failed += expectDp("d2p.roundSig.6", dpEx, "1114.5", ROUND, Int64(3), SIGNIFICANT_DIGITS, NO_PADDING, "1110")
    failed += expectDp("d2p.roundSig.7", dpEx, "1115.5", ROUND, Int64(3), SIGNIFICANT_DIGITS, NO_PADDING, "1120")
    failed += expectDp("d2p.roundSig.8", dpEx, "-1114.5", ROUND, Int64(3), SIGNIFICANT_DIGITS, NO_PADDING, "-1110")
    failed += expectDp("d2p.roundSig.9", dpEx, "1250", ROUND, Int64(2), SIGNIFICANT_DIGITS, NO_PADDING, "1300")
    failed += expectDp("d2p.roundSig.10", dpEx, "-1250", ROUND, Int64(2), SIGNIFICANT_DIGITS, NO_PADDING, "-1300")
    failed += expectDp("d2p.roundSig.11", dpEx, "19999999", ROUND, Int64(1), SIGNIFICANT_DIGITS, NO_PADDING, "20000000")
    failed += expectDp("d2p.roundSig.12", dpEx, "0.999999", ROUND, Int64(1), SIGNIFICANT_DIGITS, NO_PADDING, "1")
    failed += expectDp("d2p.roundSig.13", dpEx, "0.999951", ROUND, Int64(4), SIGNIFICANT_DIGITS, PAD_WITH_ZERO, "1.000")
    failed += expectDp("d2p.roundSig.14", dpEx, "123456789012345", ROUND, Int64(3), SIGNIFICANT_DIGITS, NO_PADDING, "123000000000000")
    failed += expectDp("d2p.tick.1", dpEx, "0.000123456700", ROUND, 0.00012, TICK_SIZE, NO_PADDING, "0.00012")
    failed += expectDp("d2p.tick.2", dpEx, "0.0001234567", TRUNCATE, 0.00013, TICK_SIZE, NO_PADDING, "0")
    failed += expectDp("d2p.tick.3", dpEx, "101.000123456700", ROUND, 100.0, TICK_SIZE, NO_PADDING, "100")
    failed += expectDp("d2p.tick.4", dpEx, "165", TRUNCATE, 110.0, TICK_SIZE, NO_PADDING, "110")
    failed += expectDp("d2p.tick.5", dpEx, "3210", TRUNCATE, 1110.0, TICK_SIZE, NO_PADDING, "2220")
    failed += expectDp("d2p.tick.6", dpEx, "165", ROUND, 110.0, TICK_SIZE, NO_PADDING, "220")
    failed += expectDp("d2p.tick.7", dpEx, "0.000123456789", ROUND, 0.00000012, TICK_SIZE, NO_PADDING, "0.00012348")
    failed += expectDp("d2p.tick.7t", dpEx, "0.000123456789", TRUNCATE, 0.00000012, TICK_SIZE, NO_PADDING, "0.00012336")
    failed += expectDp("d2p.tick.7n", dpEx, "-0.000123456789", ROUND, 0.00000012, TICK_SIZE, NO_PADDING, "-0.00012348")
    failed += expectDp("d2p.tick.7nt", dpEx, "-0.000123456789", TRUNCATE, 0.00000012, TICK_SIZE, NO_PADDING, "-0.00012336")
    failed += expectDp("d2p.tick.8", dpEx, "0.000273398", ROUND, 1e-7, TICK_SIZE, NO_PADDING, "0.0002734")
    failed += expectDp("d2p.tick.9", dpEx, "0.00005714", TRUNCATE, 0.00000001, TICK_SIZE, NO_PADDING, "0.00005714")
    failed += expectDp("d2p.tick.10", dpEx, "0.00000001", TRUNCATE, 0.00000001, TICK_SIZE, NO_PADDING, "0.00000001")
    failed += expectDp("d2p.tick.11", dpEx, "0.000000123", TRUNCATE, 0.00000001, TICK_SIZE, NO_PADDING, "0.00000012")
    failed += expectDp("d2p.tick.12", dpEx, "0.0000009", TRUNCATE, 0.0000001, TICK_SIZE, NO_PADDING, "0.0000009")
    failed += expectDp("d2p.tick.13", dpEx, "0.01", ROUND, 0.0001, TICK_SIZE, PAD_WITH_ZERO, "0.0100")
    failed += expectDp("d2p.tick.15", dpEx, "-165", ROUND, 110.0, TICK_SIZE, NO_PADDING, "-220")
    failed += expectDp("d2p.tick.16", dpEx, "1.2", ROUND, 0.4, TICK_SIZE, NO_PADDING, "1.2")
    failed += expectDp("d2p.tick.17", dpEx, "44.00000001", ROUND, 4.4, TICK_SIZE, NO_PADDING, "44")
    failed += expectDp("d2p.tick.18", dpEx, "20", TRUNCATE, 0.00000001, TICK_SIZE, NO_PADDING, "20")
    failed += expectDp("d2p.tick.19", dpEx, "0.05", ROUND, 0.1, TICK_SIZE, NO_PADDING, "0.1")
    failed += expectDp("d2p.tick.20", dpEx, "0.04", ROUND, 0.1, TICK_SIZE, NO_PADDING, "0")
    failed += expectDp("d2p.tick.21", dpEx, "1.23456", ROUND, 0.0001, TICK_SIZE, NO_PADDING, "1.2346")
    failed += expectDp("d2p.tick.22", dpEx, "123456.12345678912", TRUNCATE, 0.00000001, TICK_SIZE, NO_PADDING, "123456.12345678")
    failed += expectDp("d2p.tick.23", dpEx, "123456.49999999999", TRUNCATE, 0.5, TICK_SIZE, PAD_WITH_ZERO, "123456.0")
    failed += expectDp("d2p.tick.strPrec2", dpEx, "123456.12345678912", TRUNCATE, "0.00000001", TICK_SIZE, NO_PADDING, "123456.12345678")
    // Port of test.numberToString.ts.
    let ntsEx = Exchange()
    failed += expect("numToStr.1", ntsEx.numberToString(-7.8e-7), "-0.00000078")
    failed += expect("numToStr.2", ntsEx.numberToString(7.8e-7), "0.00000078")
    failed += expect("numToStr.3", ntsEx.numberToString(-17.805e-7), "-0.0000017805")
    failed += expect("numToStr.4", ntsEx.numberToString(17.805e-7), "0.0000017805")
    failed += expect("numToStr.5", ntsEx.numberToString(-7.0005e27), "-7000500000000000000000000000")
    failed += expect("numToStr.6", ntsEx.numberToString(7.0005e27), "7000500000000000000000000000")
    failed += expect("numToStr.7", ntsEx.numberToString(-7.9e27), "-7900000000000000000000000000")
    failed += expect("numToStr.8", ntsEx.numberToString(7e27), "7000000000000000000000000000")
    failed += expect("numToStr.9", ntsEx.numberToString(7.9e27), "7900000000000000000000000000")
    failed += expect("numToStr.10", ntsEx.numberToString(-12.345), "-12.345")
    failed += expect("numToStr.11", ntsEx.numberToString(12.345), "12.345")
    failed += expect("numToStr.12", ntsEx.numberToString(Int64(0)), "0")
    failed += expect("numToStr.13", ntsEx.numberToString(7.35946e21), "7359460000000000000000")
    failed += expect("numToStr.14", ntsEx.numberToString(0.00000001), "0.00000001")
    failed += expect("numToStr.15", ntsEx.numberToString(1e-7), "0.0000001")
    failed += expect("numToStr.16", ntsEx.numberToString(-1e-7), "-0.0000001")
    let pfxEx = Exchange()
    failed += expect("parsePrecision.15", pfxEx.parsePrecision(Some("15")).getOrThrow(), "0.000000000000001")
    failed += expect("parsePrecision.1", pfxEx.parsePrecision(Some("1")).getOrThrow(), "0.1")
    failed += expect("parsePrecision.0", pfxEx.parsePrecision(Some("0")).getOrThrow(), "1")
    failed += expect("parsePrecision.-5", pfxEx.parsePrecision(Some("-5")).getOrThrow(), "100000")
    failed += expectPfs("pfs.1", pfxEx, "1e-4", 4)
    failed += expectPfs("pfs.2", pfxEx, "1E-4", 4)
    failed += expectPfs("pfs.3", pfxEx, "1e-8", 8)
    failed += expectPfs("pfs.4", pfxEx, "2.5e-6", 6)
    failed += expectPfs("pfs.5", pfxEx, "1e4", -4)
    failed += expectPfs("pfs.6", pfxEx, "1e+4", -4)
    failed += expectPfs("pfs.7", pfxEx, "0.0001", 4)
    failed += expectPfs("pfs.8", pfxEx, "0.00001", 5)
    failed += expectPfs("pfs.9", pfxEx, "0.1", 1)
    failed += expectPfs("pfs.10", pfxEx, "0.01", 2)
    failed += expectPfs("pfs.11", pfxEx, "0.00000001", 8)
    failed += expectPfs("pfs.12", pfxEx, "0.0100", 2)
    failed += expectPfs("pfs.13", pfxEx, "0.00100", 3)
    failed += expectPfs("pfs.14", pfxEx, "1.0000", 0)
    failed += expectPfs("pfs.15", pfxEx, "1", 0)
    failed += expectPfs("pfs.16", pfxEx, "10", 0)
    failed += expectPfs("pfs.17", pfxEx, "100", 0)
    failed += expectPfs("pfs.18", pfxEx, "0.0", 0)
    failed += expectPfs("pfs.19", pfxEx, "1.0", 0)
    failed += expectPfs("pfs.20", pfxEx, "0.12345", 5)
    failed += expectPfs("pfs.21", pfxEx, "-1e-4", 4)
    failed += expectPfs("pfs.22", pfxEx, "-1E-05", 5)
    failed += expectPfs("pfs.23", pfxEx, "-2.5e-6", 6)
    failed += expectPfs("pfs.24", pfxEx, "-1e4", -4)
    failed += expectPfs("pfs.25", pfxEx, "-1e+4", -4)
    failed += expectPfs("pfs.26", pfxEx, "+1e-4", 4)
    failed += expectPfs("pfs.27", pfxEx, "+1E+04", -4)
    failed += expectPfs("pfs.28", pfxEx, "12.34e-5", 5)
    failed += expectPfs("pfs.29", pfxEx, "-12.34e-5", 5)
    failed += expectPfs("pfs.30", pfxEx, "+12.34E+04", -4)
    failed += expectPfs("pfs.31", pfxEx, "-.5E-04", 4)
    failed += expectPfs("pfs.32", pfxEx, "-1e0", 0)
    failed += expectPfs("pfs.33", pfxEx, "-0.00100", 3)
    failed += expectPfs("pfs.34", pfxEx, "1e0", 0)
    failed += expectPfs("pfs.35", pfxEx, "1E+00", 0)
    failed += expectPfs("pfs.36", pfxEx, "1e-0", 0)
    failed += expectPfs("pfs.37", pfxEx, "-8e-8", 8)
    failed += expectPfs("pfs.38", pfxEx, "-8E-08", 8)
    // Port of test.timeframes.ts (parseTimeframe half; roundTimeframe is not implemented in Cangjie).
    let tfEx = Exchange()
    failed += expect("timeframe.1m", tfEx.parseTimeframe(Some("1m")).toString(), "60")
    failed += expect("timeframe.5m", tfEx.parseTimeframe(Some("5m")).toString(), "300")
    failed += expect("timeframe.1h", tfEx.parseTimeframe(Some("1h")).toString(), "3600")
    failed += expect("timeframe.1d", tfEx.parseTimeframe(Some("1d")).toString(), "86400")
    failed += expect("timeframe.1w", tfEx.parseTimeframe(Some("1w")).toString(), "604800")
    failed += expect("timeframe.1M", tfEx.parseTimeframe(Some("1M")).toString(), "2592000")
    failed += expect("timeframe.1y", tfEx.parseTimeframe(Some("1y")).toString(), "31536000")
    var timeframeNoneThrew = false
    try { tfEx.parseTimeframe(None) } catch (_: Exception) { timeframeNoneThrew = true }
    failed += expectBool("timeframe.noneThrows", timeframeNoneThrew, true)
    // Port of test.capitalize.ts, test.strip.ts, test.implodeParams.ts, test.extractParams.ts, test.arraySlice.ts.
    let strEx = Exchange()
    failed += expect("capitalize.1", strEx.capitalize("hello"), "Hello")
    failed += expect("capitalize.2", strEx.capitalize("fooBar"), "FooBar")
    failed += expect("capitalize.3", strEx.capitalize("helloWorld"), "HelloWorld")
    failed += expect("capitalize.4", strEx.capitalize("Hello"), "Hello")
    failed += expect("capitalize.5", strEx.capitalize("hELLO"), "HELLO")
    failed += expect("capitalize.6", strEx.capitalize("a"), "A")
    failed += expect("capitalize.7", strEx.capitalize("A"), "A")
    failed += expect("capitalize.8", strEx.capitalize(""), "")
    failed += expect("capitalize.9", strEx.capitalize("123abc"), "123abc")
    failed += expect("capitalize.10", strEx.capitalize("hello world"), "Hello world")
    failed += expect("capitalize.11", strEx.capitalize("foo_bar_baz"), "Foo_bar_baz")
    failed += expect("capitalize.12", strEx.capitalize("aBC"), "ABC")
    failed += expect("strip.1", strEx.strip(" asd"), "asd")
    failed += expect("strip.2", strEx.strip("    asd"), "asd")
    failed += expect("strip.3", strEx.strip("asd "), "asd")
    failed += expect("strip.4", strEx.strip("asd    "), "asd")
    failed += expect("strip.5", strEx.strip(" asd "), "asd")
    failed += expect("strip.6", strEx.strip("    asd    "), "asd")
    failed += expect("strip.7", strEx.strip("asd"), "asd")
    failed += expect("strip.8", strEx.strip(""), "")
    failed += expect("implodeParams.basic", strEx.implodeParams(Some("v2/watchlists/{timeframe_id}/{symbol_id}"), Dict([("timeframe_id", "1m"), ("symbol_id", "BTC/USDT"), ("extra_param", "should_be_ignored")])), "v2/watchlists/1m/BTC/USDT")
    failed += expect("extractParams.1", strEx.extractParams("/users/{id}").jsJoin(","), "id")
    failed += expect("extractParams.2", strEx.extractParams("/users/{user_id}/orders/{order_id}").jsJoin(","), "user_id,order_id")
    failed += expect("extractParams.3", strEx.extractParams("/api/health").jsJoin(","), "")
    failed += expect("extractParams.4", strEx.extractParams("/api/{resource-name}/{resource-id}").jsJoin(","), "resource-name,resource-id")
    failed += expect("extractParams.5", strEx.extractParams("/v1/{version}/users/{user_id}/profile").jsJoin(","), "version,user_id")
    failed += expect("extractParams.6", strEx.extractParams("").jsJoin(","), "")
    failed += expect("extractParams.7", strEx.extractParams("/api/{org}/{repo}/pulls/{pull_number}/comments/{comment_id}").jsJoin(","), "org,repo,pull_number,comment_id")
    failed += expect("extractParams.8", strEx.extractParams("{start}/middle/{end}").jsJoin(","), "start,end")
    failed += expect("extractParams.9", strEx.extractParams("{a}{b}{c}").jsJoin(","), "a,b,c")
    failed += expect("extractParams.10", strEx.extractParams("/api/{my_param_name}").jsJoin(","), "my_param_name")
    failed += expect("extractParams.11", strEx.extractParams("/api/{x}").jsJoin(","), "x")
    failed += expect("extractParams.12", strEx.extractParams("/api/v1/users/orders/items").jsJoin(","), "")
    let sliceArr = ArrayList<Any>(["a", "b", "c", "d", "e", "f"])
    failed += expect("arraySlice.0_2", strEx.arraySlice(sliceArr, 0.0, Some(Int64(2))).jsJoin(","), "a,b")
    failed += expect("arraySlice.2_4", strEx.arraySlice(sliceArr, 2.0, Some(Int64(4))).jsJoin(","), "c,d")
    failed += expect("arraySlice.3_6", strEx.arraySlice(sliceArr, 3.0, Some(Int64(6))).jsJoin(","), "d,e,f")
    failed += expect("arraySlice.2_end", strEx.arraySlice(sliceArr, 2.0, None).jsJoin(","), "c,d,e,f")
    failed += expect("arraySlice.neg2", strEx.arraySlice(sliceArr, -2.0, None).jsJoin(","), "e,f")
    failed += expect("arraySlice.0_0", strEx.arraySlice(sliceArr, 0.0, Some(Int64(0))).jsJoin(","), "")
    failed += expect("arraySlice.3_3", strEx.arraySlice(sliceArr, 3.0, Some(Int64(3))).jsJoin(","), "")
    // Port of test.omit.ts (single-key and list forms).
    let omitEx = Exchange()
    failed += expect("omit.empty", omitEx.omit(Dict(), "foo").keys().jsJoin(","), "")
    failed += expect("omit.singleKey", omitEx.omit(Dict([("foo", Int64(2)), ("bar", Int64(3))]), "foo").keys().jsJoin(","), "bar")
    failed += expect("omit.listKey", omitEx.omit(Dict([("foo", Int64(2)), ("bar", Int64(3))]), ArrayList<Any>(["foo"])).keys().jsJoin(","), "bar")
    failed += expect("omit.dropAll", omitEx.omit(Dict([("foo", Int64(2))]), "foo").keys().jsJoin(","), "")
    // Port of test.isDictionary.ts, test.isEmpty.ts, test.isJsonEncodedObject.ts.
    let predEx = Exchange()
    failed += expectBool("isDictionary.dict", predEx.isDictionary(Dict([("a", Int64(1))])), true)
    failed += expectBool("isDictionary.emptyDict", predEx.isDictionary(Dict()), true)
    failed += expectBool("isDictionary.list", predEx.isDictionary(ArrayList<Any>([Int64(1), Int64(2), Int64(3)])), false)
    failed += expectBool("isDictionary.null", predEx.isDictionary(NULL), false)
    failed += expectBool("isDictionary.str", predEx.isDictionary("str"), false)
    failed += expectBool("isDictionary.num", predEx.isDictionary(Int64(5)), false)
    failed += expectBool("isDictionary.bool", predEx.isDictionary(true), false)
    failed += expectBool("isEmpty.null", predEx.isEmpty(NULL), true)
    failed += expectBool("isEmpty.emptyDict", predEx.isEmpty(Dict()), true)
    failed += expectBool("isEmpty.emptyList", predEx.isEmpty(ArrayList<Any>()), true)
    failed += expectBool("isEmpty.nonEmptyDict", predEx.isEmpty(Dict([("foo", Int64(1))])), false)
    failed += expectBool("isEmpty.list", predEx.isEmpty(ArrayList<Any>([Int64(1), Int64(2)])), false)
    failed += expectBool("isEmpty.scalars", predEx.isEmpty("") || predEx.isEmpty(Int64(0)) || predEx.isEmpty(false), false)
    failed += expectBool("isJsonEncodedObject.obj", predEx.isJsonEncodedObject("{\"key\":\"value\"}"), true)
    failed += expectBool("isJsonEncodedObject.emptyObj", predEx.isJsonEncodedObject("{}"), true)
    failed += expectBool("isJsonEncodedObject.emptyArr", predEx.isJsonEncodedObject("[]"), true)
    failed += expectBool("isJsonEncodedObject.loose", predEx.isJsonEncodedObject("{x") && predEx.isJsonEncodedObject("[x") && predEx.isJsonEncodedObject("{") && predEx.isJsonEncodedObject("["), true)
    failed += expectBool("isJsonEncodedObject.invalid", !predEx.isJsonEncodedObject("x") && !predEx.isJsonEncodedObject("") && !predEx.isJsonEncodedObject("}") && !predEx.isJsonEncodedObject("]") && !predEx.isJsonEncodedObject("null") && !predEx.isJsonEncodedObject("undefined"), true)
    // Port of test.filterBy.ts (filterBy + filterByArray order/duplicate preservation).
    let filtEx = Exchange()
    let filtSample = ArrayList<Any>()
    filtSample.add(Dict([("foo", "a")]))
    filtSample.add(Dict([("foo", NULL)]))
    filtSample.add(Dict([("foo", "b")]))
    filtSample.add(Dict([("foo", "a"), ("bar", "b")]))
    filtSample.add(Dict([("foo", "c")]))
    filtSample.add(Dict([("foo", "d")]))
    filtSample.add(Dict([("foo", "b")]))
    filtSample.add(Dict([("foo", "c")]))
    filtSample.add(Dict([("foo", "c")]))
    let filtCur = filtEx.filterBy(AnyList(filtSample), "foo", "a", ArrayList<Any>())
    failed += expectJson("filterBy.basic", AnyList(filtCur), ArrayList<Any>([Dict([("foo", "a")]), Dict([("foo", "a"), ("bar", "b")])]))
    let filtSymbols = ArrayList<Any>()
    for (ch in ArrayList<String>(["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P"])) {
        filtSymbols.add(ch)
    }
    let filtFirst = Dict([("symbol", "P")])
    let filtSecond = Dict([("symbol", "A")])
    let filtRows = ArrayList<Any>()
    let filtExpected = ArrayList<Any>()
    var filtI: Int64 = 0
    while (filtI < 32) {
        filtRows.add(filtFirst)
        filtRows.add(Dict([("symbol", "Q")]))
        filtRows.add(filtSecond)
        filtExpected.add(filtFirst)
        filtExpected.add(filtSecond)
        filtI += 1
    }
    let filtSel = filtEx.filterByArray(AnyList(filtRows), "symbol", filtSymbols, Some(false))
    failed += expectJson("filterBy.filterByArray", filtSel, AnyList(filtExpected))
    // Port of test.groupBy.ts and test.indexBy.ts (Dict-row cases).
    let gpEx = Exchange()
    let gpRows = ArrayList<Any>()
    gpRows.add(Dict([("foo", "a")]))
    gpRows.add(Dict([("foo", "b")]))
    gpRows.add(Dict([("foo", "c")]))
    gpRows.add(Dict([("foo", "b")]))
    gpRows.add(Dict([("foo", "c")]))
    gpRows.add(Dict([("foo", "c")]))
    failed += expectJson("groupBy.basic", gpEx.groupBy(AnyList(gpRows), "foo", Dict()), Dict([
        ("a", ArrayList<Any>([Dict([("foo", "a")])])),
        ("b", ArrayList<Any>([Dict([("foo", "b")]), Dict([("foo", "b")])])),
        ("c", ArrayList<Any>([Dict([("foo", "c")]), Dict([("foo", "c")]), Dict([("foo", "c")])]))]))
    let ibRowA = Dict([("id", "a"), ("val", Int64(1))])
    let ibRowB = Dict([("id", "b"), ("val", Int64(2))])
    let ibRowC = Dict([("id", "c"), ("val", Int64(3))])
    failed += expectJson("indexBy.basic", gpEx.indexBy(ArrayList<Any>([ibRowA, ibRowB, ibRowC]), "id", Dict()), Dict([("a", ibRowA), ("b", ibRowB), ("c", ibRowC)]))
    failed += expectJson("indexBy.missingKey", gpEx.indexBy(ArrayList<Any>([ibRowA, Dict([("val", Int64(2))]), Dict([("id", "b"), ("val", Int64(3))])]), "id", Dict()), Dict([("a", ibRowA), ("b", Dict([("id", "b"), ("val", Int64(3))]))]))
    failed += expect("indexBy.empty", gpEx.indexBy(ArrayList<Any>(), "id", Dict()).keys().size.toString(), "0")
    let ibDup1 = Dict([("id", "a"), ("val", Int64(1))])
    let ibDup2 = Dict([("id", "a"), ("val", Int64(2))])
    let ibDup3 = Dict([("id", "a"), ("val", Int64(3))])
    failed += expectJson("indexBy.duplicateLastWins", gpEx.indexBy(ArrayList<Any>([ibDup1, ibDup2, ibDup3]), "id", Dict()), Dict([("a", ibDup3)]))
    let ibCode1 = Dict([("code", Int64(1)), ("name", "one")])
    let ibCode2 = Dict([("code", Int64(2)), ("name", "two")])
    let ibCode3 = Dict([("code", Int64(3)), ("name", "three")])
    let ibCodes = gpEx.indexBy(ArrayList<Any>([ibCode1, ibCode2, ibCode3]), "code", Dict())
    failed += expect("indexBy.numericKeys", ibCodes.keys().jsJoin(","), "1,2,3")
    failed += expect("indexBy.numericValue", AnyToStr(AsDict(ibCodes.jsGet("2")).jsGet("name")), "two")
    failed += expectJson("indexBy.single", gpEx.indexBy(ArrayList<Any>([Dict([("id", "only"), ("val", Int64(42))])]), "id", Dict()), Dict([("only", Dict([("id", "only"), ("val", Int64(42))]))]))
    // Port of test.sortBy.ts (ascending/descending, numeric order, rows, sortBy2 ascending).
    let sortEx = Exchange()
    let sortAscIn = ArrayList<Any>([Dict([("x", Int64(5))]), Dict([("x", Int64(2))]), Dict([("x", Int64(4))]), Dict([("x", Int64(0))]), Dict([("x", Int64(1))]), Dict([("x", Int64(3))])])
    failed += expectJson("sortBy.asc", sortEx.sortBy(sortAscIn, "x", false, Int64(0), Float64(1.0)), ArrayList<Any>([Dict([("x", Int64(0))]), Dict([("x", Int64(1))]), Dict([("x", Int64(2))]), Dict([("x", Int64(3))]), Dict([("x", Int64(4))]), Dict([("x", Int64(5))])]))
    let sortDescIn = ArrayList<Any>([Dict([("x", Int64(5))]), Dict([("x", Int64(2))]), Dict([("x", Int64(4))]), Dict([("x", Int64(0))]), Dict([("x", Int64(1))]), Dict([("x", Int64(3))])])
    failed += expectJson("sortBy.desc", sortEx.sortBy(sortDescIn, "x", true, Int64(0), Float64(-1.0)), ArrayList<Any>([Dict([("x", Int64(5))]), Dict([("x", Int64(4))]), Dict([("x", Int64(3))]), Dict([("x", Int64(2))]), Dict([("x", Int64(1))]), Dict([("x", Int64(0))])]))
    failed += expect("sortBy.empty", sortEx.sortBy(ArrayList<Any>(), "x", false, Int64(0), Float64(1.0)).size.toString(), "0")
    let sortDigitsIn = ArrayList<Any>([Dict([("x", Int64(10))]), Dict([("x", Int64(1))]), Dict([("x", Int64(3))]), Dict([("x", Int64(7))]), Dict([("x", Int64(2))]), Dict([("x", Int64(9))]), Dict([("x", Int64(5))]), Dict([("x", Int64(8))]), Dict([("x", Int64(4))]), Dict([("x", Int64(6))])])
    failed += expectJson("sortBy.numericOrder", sortEx.sortBy(sortDigitsIn, "x", false, Int64(0), Float64(1.0)), ArrayList<Any>([Dict([("x", Int64(1))]), Dict([("x", Int64(2))]), Dict([("x", Int64(3))]), Dict([("x", Int64(4))]), Dict([("x", Int64(5))]), Dict([("x", Int64(6))]), Dict([("x", Int64(7))]), Dict([("x", Int64(8))]), Dict([("x", Int64(9))]), Dict([("x", Int64(10))])]))
    let sortRowsIn = ArrayList<Any>([ArrayList<Any>([3000.5, 1.0]), ArrayList<Any>([2900.5, 2.0]), ArrayList<Any>([2950.5, 3.0])])
    failed += expectJson("sortBy.rows", sortEx.sortBy(sortRowsIn, Int64(0), false, Int64(0), Float64(1.0)), ArrayList<Any>([ArrayList<Any>([2900.5, 2.0]), ArrayList<Any>([2950.5, 3.0]), ArrayList<Any>([3000.5, 1.0])]))
    let sb2In = ArrayList<Any>([Dict([("x", Int64(3)), ("y", Int64(1))]), Dict([("x", Int64(1)), ("y", Int64(2))]), Dict([("x", Int64(2)), ("y", Int64(3))]), Dict([("x", Int64(0)), ("y", Int64(4))])])
    failed += expectJson("sortBy2.asc", sortEx.sortBy2(AnyList(sb2In), "x", "y", false, Float64(1.0)), ArrayList<Any>([Dict([("x", Int64(0)), ("y", Int64(4))]), Dict([("x", Int64(1)), ("y", Int64(2))]), Dict([("x", Int64(2)), ("y", Int64(3))]), Dict([("x", Int64(3)), ("y", Int64(1))])]))
    let sb2TieIn = ArrayList<Any>([Dict([("x", Int64(1)), ("y", Int64(5))]), Dict([("x", Int64(1)), ("y", Int64(2))]), Dict([("x", Int64(1)), ("y", Int64(9))]), Dict([("x", Int64(1)), ("y", Int64(1))])])
    failed += expectJson("sortBy2.tieBreak", sortEx.sortBy2(AnyList(sb2TieIn), "x", "y", false, Float64(1.0)), ArrayList<Any>([Dict([("x", Int64(1)), ("y", Int64(1))]), Dict([("x", Int64(1)), ("y", Int64(2))]), Dict([("x", Int64(1)), ("y", Int64(5))]), Dict([("x", Int64(1)), ("y", Int64(9))])]))
    // Port of test.aggregate.ts (sorted read-through + same-price merge + zero volume skip).
    let aggEx = Exchange()
    let aggBids = ArrayList<Any>()
    aggBids.add(ArrayList<Any>([789.1, 111.05]))
    aggBids.add(ArrayList<Any>([789.100, 111.05]))
    aggBids.add(ArrayList<Any>([123.3, 456.2]))
    aggBids.add(ArrayList<Any>([784.20, 111.05]))
    aggBids.add(ArrayList<Any>([789.10, 111.05]))
    let aggBidsSorted = aggEx.sortBy(aggBids, Int64(0), false, Int64(0), Float64(1.0))
    failed += expectJson("aggregate.bids", aggEx.aggregate(aggBidsSorted), ArrayList<Any>([ArrayList<Any>([123.3, 456.2]), ArrayList<Any>([784.2, 111.05]), ArrayList<Any>([789.1, 333.15])]))
    let aggAsks = ArrayList<Any>()
    aggAsks.add(ArrayList<Any>([123.2, 456.2]))
    aggAsks.add(ArrayList<Any>([784.20, 222.44]))
    aggAsks.add(ArrayList<Any>([789.10, 111.01]))
    failed += expectJson("aggregate.asks", aggEx.aggregate(aggEx.sortBy(aggAsks, Int64(0), false, Int64(0), Float64(1.0))), ArrayList<Any>([ArrayList<Any>([123.2, 456.2]), ArrayList<Any>([784.2, 222.44]), ArrayList<Any>([789.1, 111.01])]))
    failed += expectJson("aggregate.empty", aggEx.aggregate(ArrayList<Any>()), ArrayList<Any>())
    failed += expectJson("aggregate.merge", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 1.01]), ArrayList<Any>([101.5, 2.01]), ArrayList<Any>([100.2, 0.5])])), ArrayList<Any>([ArrayList<Any>([100.2, 1.51]), ArrayList<Any>([101.5, 2.01])]))
    failed += expectJson("aggregate.extraFields", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 1.01, "extra"]), ArrayList<Any>([101.5, 2.01, "data", "more"])])), ArrayList<Any>([ArrayList<Any>([100.2, 1.01]), ArrayList<Any>([101.5, 2.01])]))
    failed += expectJson("aggregate.zeroVolume", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 1.01]), ArrayList<Any>([101.5, 0]), ArrayList<Any>([102.4, 2.01])])), ArrayList<Any>([ArrayList<Any>([100.2, 1.01]), ArrayList<Any>([102.4, 2.01])]))
    failed += expectJson("aggregate.single", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 1.01])])), ArrayList<Any>([ArrayList<Any>([100.2, 1.01])]))
    failed += expectJson("aggregate.manySame", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 0.12]), ArrayList<Any>([100.2, 0.2]), ArrayList<Any>([100.2, 0.3]), ArrayList<Any>([100.2, 0.4])])), ArrayList<Any>([ArrayList<Any>([100.2, 1.02])]))
    failed += expectJson("aggregate.allZero", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 0]), ArrayList<Any>([101.5, 0]), ArrayList<Any>([102.4, 0])])), ArrayList<Any>())
    failed += expectJson("aggregate.decimal", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.5, 1.04]), ArrayList<Any>([100.5, 2.04]), ArrayList<Any>([101.5, 1.05])])), ArrayList<Any>([ArrayList<Any>([100.5, 3.08]), ArrayList<Any>([101.5, 1.05])]))
    failed += expectJson("aggregate.mixedZero", aggEx.aggregate(ArrayList<Any>([ArrayList<Any>([100.2, 1.04]), ArrayList<Any>([100.2, 0]), ArrayList<Any>([100.2, 2.04])])), ArrayList<Any>([ArrayList<Any>([100.2, 3.08])]))
    // Port of test.urlencode.ts, test.rawencode.ts, test.urlencodeWithArrayRepeat.ts, test.urlencodeNested.ts.
    let urlEx = Exchange()
    failed += expect("urlencode.basic", urlEx.urlencode(Dict([("a", Int64(1)), ("c", "+&")]), false), "a=1&c=%2B%26")
    failed += expect("rawencode.basic", urlEx.rawencode(Dict([("a", Int64(1)), ("b", "+&")]), false), "a=1&b=+&")
    failed += expect("urlencodeRepeat.basic", urlEx.urlencodeWithArrayRepeat(Dict([("a", Int64(1)), ("product_ids", ArrayList<Any>(["AA", "BB"]))])), "a=1&product_ids=AA&product_ids=BB")
    failed += expect("urlencodeNested.basic", urlEx.urlencodeNested(Dict([("b", Dict([("c", Int64(2)), ("target", "+&")])), ("d", ArrayList<Any>([Int64(1), Int64(2)]))])), "b[c]=2&b[target]=%2B%26&d[0]=1&d[1]=2")
    // Port of test.keysort.ts.
    let ksEx = Exchange()
    failed += expect("keysort.basic", ksEx.keysort(Dict([("c", Int64(3)), ("a", Int64(1)), ("b", Int64(2))])).keys().jsJoin(","), "a,b,c")
    failed += expect("keysort.alreadySorted", ksEx.keysort(Dict([("alpha", "first"), ("beta", "second"), ("gamma", "third")])).keys().jsJoin(","), "alpha,beta,gamma")
    failed += expect("keysort.reverse", ksEx.keysort(Dict([("z", "last"), ("n", "middle"), ("a", "first")])).keys().jsJoin(","), "a,n,z")
    failed += expect("keysort.empty", ksEx.keysort(Dict()).keys().size.toString(), "0")
    failed += expect("keysort.single", ksEx.keysort(Dict([("only", "one")])).keys().jsJoin(","), "only")
    failed += expect("keysort.numericStrings", ksEx.keysort(Dict([("10", "ten"), ("2", "two"), ("1", "one")])).keys().jsJoin(","), "1,10,2")
    failed += expect("keysort.mixedCase", ksEx.keysort(Dict([("Banana", Int64(1)), ("apple", Int64(2)), ("Cherry", Int64(3))])).keys().jsJoin(","), "Banana,Cherry,apple")
    failed += expect("keysort.values", AnyToStr(ksEx.keysort(Dict([("b", Int64(2)), ("a", Int64(1))])).jsGet("a")), "1")
    // Port of test.inArray.ts, test.sum.ts, test.arrayConcat.ts, test.arraysConcat.ts.
    let arrEx = Exchange()
    let inArr = ArrayList<Any>([Int64(1), Int64(2), Int64(3)])
    failed += expectBool("inArray.hits", arrEx.inArray(Int64(1), inArr) && arrEx.inArray(Int64(2), inArr) && arrEx.inArray(Int64(3), inArr), true)
    failed += expectBool("inArray.miss", arrEx.inArray(Int64(4), inArr), false)
    failed += expectNum("sum.basic", arrEx.sum(ArrayList<Any>([Int64(2), Int64(30), Int64(400)])), 432.0)
    failed += expectNum("sum.empty", arrEx.sum(ArrayList<Any>()), 0.0)
    failed += expect("arrayConcat.basic", arrEx.arrayConcat(ArrayList<Any>(["b"]), ArrayList<Any>(["a", "c"])).jsJoin(","), "b,a,c")
    let nestedArrays = ArrayList<Any>()
    nestedArrays.add(ArrayList<Any>(["b"]))
    nestedArrays.add(ArrayList<Any>(["a", "c"]))
    failed += expect("arraysConcat.basic", arrEx.arraysConcat(nestedArrays).jsJoin(","), "b,a,c")
    // Port of test.clone.ts (top-level independence, empty clone, nested independence).
    let cloneEx = Exchange()
    let cloneOrig = Dict([("x", Int64(1)), ("y", "hello"), ("z", NULL)])
    let cloneSimple = AsDict(cloneEx.clone(cloneOrig))
    failed += expect("clone.x", AnyToStr(cloneSimple.jsGet("x")), "1")
    failed += expect("clone.y", AnyToStr(cloneSimple.jsGet("y")), "hello")
    failed += expectBool("clone.zPresent", cloneSimple.contains("z") && IsNull(cloneSimple.jsGet("z")), true)
    cloneSimple.add("x", Int64(999))
    cloneSimple.add("y", "mutated")
    failed += expect("clone.origX", AnyToStr(cloneOrig.jsGet("x")), "1")
    failed += expect("clone.origY", AnyToStr(cloneOrig.jsGet("y")), "hello")
    let cloneEmpty = AsDict(cloneEx.clone(Dict()))
    cloneEmpty.add("newKey", "injected")
    failed += expect("clone.emptyAdd", AnyToStr(cloneEmpty.jsGet("newKey")), "injected")
    let cloneNestedOrig = Dict([("top", "original"), ("arr", ArrayList<Any>([Int64(10), Int64(20), Int64(30)])), ("sub", Dict([("inner", "original")]))])
    let cloneNested = AsDict(cloneEx.clone(cloneNestedOrig))
    cloneNested.add("top", "cloned")
    AsDict(cloneNested.jsGet("sub")).add("inner", "changed")
    failed += expect("clone.nestedTop", AnyToStr(cloneNestedOrig.jsGet("top")), "original")
    failed += expect("clone.nestedSub", AnyToStr(AsDict(cloneNestedOrig.jsGet("sub")).jsGet("inner")), "original")
    failed += expect("clone.nestedCloneTop", AnyToStr(cloneNested.jsGet("top")), "cloned")
    // Port of test.extend.ts and test.deepExtend.ts (shallow merge/fresh result, recursive merge).
    let extEx = Exchange()
    let extBase = Dict([("a", Int64(1)), ("b", ArrayList<Any>([Int64(1), Int64(2)]))])
    let extPatch = Dict([("a", Int64(2)), ("c", "new")])
    let extRes = extEx.`extend`(extBase, extPatch)
    failed += expectJson("extend.basic", extRes, Dict([("a", Int64(2)), ("b", ArrayList<Any>([Int64(1), Int64(2)])), ("c", "new")]))
    failed += expect("extend.origA", AnyToStr(extBase.jsGet("a")), "1")
    let extRes2 = extEx.`extend`(extRes, Dict([("a", Int64(3)), ("d", "step3")]))
    failed += expect("extend.step2", AnyToStr(extRes2.jsGet("a")) + ":" + AnyToStr(extRes2.jsGet("d")) + ":" + AnyToStr(extRes2.jsGet("c")), "3:step3:new")
    failed += expect("extend.firstUnchanged", AnyToStr(extRes.jsGet("a")), "2")
    failed += expectBool("extend.step2NoLeak", !extRes.contains("d"), true)
    let extUndef = extEx.`extend`(Dict([("keep1", "A"), ("keep2", "B")]), Dict([("keep1", NULL), ("keep2", NULL), ("newKey", "C")]))
    failed += expectBool("extend.undefWins", IsNull(extUndef.jsGet("keep1")) && IsNull(extUndef.jsGet("keep2")) && Eq(extUndef.jsGet("newKey"), "C"), true)
    let deepEx = Exchange()
    let deep1 = Dict([("a", Int64(1)), ("b", ArrayList<Any>([Int64(1), Int64(2), Int64(3)])), ("d", NULL), ("e", "not_undefined"), ("other1", "x"), ("sub", Dict([("a", Int64(1)), ("b", ArrayList<Any>([Int64(1), Int64(2)])), ("d", NULL), ("e", "not_undefined"), ("other1", "x")]))])
    let deep2 = Dict([("a", Int64(2)), ("b", ArrayList<Any>([Int64(3), Int64(4)])), ("d", "not_undefined"), ("e", NULL), ("other2", "y"), ("sub", Dict([("a", Int64(2)), ("b", ArrayList<Any>([Int64(3), Int64(4)])), ("d", "not_undefined"), ("e", NULL), ("other2", "y")]))])
    let deepOut = deepEx.deepExtend(deep1, deep2)
    failed += expectJson("deepExtend.result", deepOut, Dict([("a", Int64(2)), ("b", ArrayList<Any>([Int64(3), Int64(4)])), ("d", "not_undefined"), ("e", NULL), ("other1", "x"), ("other2", "y"), ("sub", Dict([("a", Int64(2)), ("b", ArrayList<Any>([Int64(3), Int64(4)])), ("d", "not_undefined"), ("e", NULL), ("other1", "x"), ("other2", "y")]))]))
    failed += expectBool("deepExtend.eUndefined", deepOut.contains("e") && IsNull(deepOut.jsGet("e")), true)
    // Port of test.safeMethods.ts (supported subset: scalar/string/number/list readers).
    let safeEx = Exchange()
    let safeDictIn = Dict([
        ("i", Int64(1)), ("f", 0.123), ("str", "heLlo"), ("strNumber", "3"),
        ("zeroNumeric", Int64(0)), ("zeroString", "0"), ("emptyString", ""),
        ("floatNumeric", 0.123), ("floatString", "0.123"), ("longInt", Int64(123456789012345)),
        ("tiny", 0.5), ("d", Dict([("a", Int64(1))])), ("l", ArrayList<Any>([Int64(1), Int64(2), Int64(3)]))
    ])
    let safeListIn = ArrayList<Any>(["Hi", Int64(2)])
    failed += expect("safeString.int", safeEx.safeString(safeDictIn, "i", Option<String>.Some("-")).getOrThrow(), "1")
    failed += expect("safeString.float", safeEx.safeString(safeDictIn, "f", Option<String>.Some("-")).getOrThrow(), "0.123")
    failed += expect("safeString.str", safeEx.safeString(safeDictIn, "str", Option<String>.Some("-")).getOrThrow(), "heLlo")
    failed += expect("safeString.strNumber", safeEx.safeString(safeDictIn, "strNumber", Option<String>.Some("-")).getOrThrow(), "3")
    failed += expect("safeString.zeroNumeric", safeEx.safeString(safeDictIn, "zeroNumeric", Option<String>.Some("-")).getOrThrow(), "0")
    failed += expect("safeString.zeroString", safeEx.safeString(safeDictIn, "zeroString", Option<String>.Some("-")).getOrThrow(), "0")
    failed += expect("safeString.emptyStringDefault", safeEx.safeString(safeDictIn, "emptyString", Option<String>.Some("-")).getOrThrow(), "-")
    failed += expect("safeString.missingDefault", safeEx.safeString(safeDictIn, "nonexistent", Option<String>.Some("MiXed_Case")).getOrThrow(), "MiXed_Case")
    failed += expect("safeString.listElement", safeEx.safeString(safeListIn, Int64(0), Option<String>.Some("-")).getOrThrow(), "Hi")
    failed += expect("safeString.floatString", safeEx.safeString(safeDictIn, "floatString", Option<String>.Some("-")).getOrThrow(), "0.123")
    failed += expect("safeString.longInt", safeEx.safeString(safeDictIn, "longInt", Option<String>.Some("-")).getOrThrow(), "123456789012345")
    failed += expect("safeString2.fallback", safeEx.safeString2(safeListIn, Int64(2), Int64(0), Option<String>.Some("-")).getOrThrow(), "Hi")
    failed += expect("safeStringN.str", safeEx.safeStringN(safeDictIn, ArrayList<Any>(["a", "b", "str"]), Option<String>.Some("-")).getOrThrow(), "heLlo")
    failed += expect("safeStringN.strNumber", safeEx.safeStringN(safeDictIn, ArrayList<Any>(["a", "b", "strNumber"]), Option<String>.Some("-")).getOrThrow(), "3")
    failed += expect("safeStringN.default", safeEx.safeStringN(safeDictIn, ArrayList<Any>(["a", "b", "emptyString"]), Option<String>.Some("-")).getOrThrow(), "-")
    failed += expect("safeStringLower.str", safeEx.safeStringLower(safeDictIn, "str", Option<String>.Some("-")).getOrThrow(), "hello")
    failed += expect("safeStringLower.int", safeEx.safeStringLower(safeDictIn, "i", Option<String>.Some("-")).getOrThrow(), "1")
    failed += expect("safeStringLower.list", safeEx.safeStringLower(safeListIn, Int64(0), Option<String>.Some("-")).getOrThrow(), "hi")
    failed += expect("safeStringLower2.fallback", safeEx.safeStringLower2(safeListIn, Int64(2), Int64(0), Option<String>.Some("-")).getOrThrow(), "hi")
    failed += expect("safeStringLowerN.str", safeEx.safeStringLowerN(safeDictIn, ArrayList<Any>(["a", "b", "str"]), Option<String>.Some("-")).getOrThrow(), "hello")
    failed += expect("safeStringUpper.str", safeEx.safeStringUpper(safeDictIn, "str", Option<String>.Some("-")).getOrThrow(), "HELLO")
    failed += expect("safeStringUpper.list", safeEx.safeStringUpper(safeListIn, Int64(0), Option<String>.Some("-")).getOrThrow(), "HI")
    failed += expect("safeStringUpper2.fallback", safeEx.safeStringUpper2(safeListIn, Int64(2), Int64(0), Option<String>.Some("-")).getOrThrow(), "HI")
    failed += expect("safeStringUpperN.str", safeEx.safeStringUpperN(safeDictIn, ArrayList<Any>(["a", "b", "str"]), Option<String>.Some("-")).getOrThrow(), "HELLO")
    failed += expect("safeInteger.int", safeEx.safeInteger(safeDictIn, "i", Float64(-1.0)).toString(), "1")
    failed += expect("safeInteger.strNumber", safeEx.safeInteger(safeDictIn, "strNumber", Float64(-1.0)).toString(), "3")
    failed += expect("safeInteger.trunc", safeEx.safeInteger(Dict([("v", "3.9")]), "v", Float64(-1.0)).toString(), "3")
    failed += expect("safeInteger.missingDefault", safeEx.safeInteger(safeDictIn, "nonexistent", Float64(-1.0)).toString(), "-1")
    failed += expectNum("safeNumber.f", safeEx.safeNumber(safeDictIn, "f", Float64(-1.0)), 0.123)
    failed += expectNum("safeNumber.floatString", safeEx.safeNumber(safeDictIn, "floatString", Float64(-1.0)), 0.123)
    failed += expectNum("safeNumber.missingDefault", safeEx.safeNumber(safeDictIn, "nonexistent", Float64(-1.0)), -1.0)
    failed += expectBool("safeBool.false", safeEx.safeBool(Dict([("b", false)]), "b", true), false)
    failed += expectBool("safeBool.missingDefault", safeEx.safeBool(safeDictIn, "nonexistent", true), true)
    failed += expect("safeDict.missingDefault", safeEx.safeDict(safeDictIn, "nonexistent", Dict()).keys().size.toString(), "0")
    failed += expect("safeDict.present", AnyToStr(safeEx.safeDict(safeDictIn, "d", Dict()).jsGet("a")), "1")
    failed += expect("safeList.missingDefault", safeEx.safeList(safeDictIn, "nonexistent", ArrayList<Any>()).size.toString(), "0")
    failed += expect("safeList.present", safeEx.safeList(safeDictIn, "l", ArrayList<Any>()).size.toString(), "3")
    // -----------------------------------------------------------------------
    // Latest alignment round: batch parsers, collection helpers, accessors, book slice.
    // -----------------------------------------------------------------------
    let alignEx = Exchange()
    let alignSe = SelftestExchange()
    let trA = Dict([("id", "b"), ("symbol", "BTC/USDT"), ("timestamp", Int64(1000)), ("tag", "a")])
    let trB = Dict([("id", "a"), ("symbol", "BTC/USDT"), ("timestamp", Int64(3000)), ("tag", "b")])
    let trC = Dict([("id", "c"), ("symbol", "BTC/USDT"), ("timestamp", Int64(2000)), ("tag", "c")])
    let trIn = ArrayList<Any>([trA, trB, trC])
    let parsedTrades = alignSe.parseTrades(trIn, Option<Dict>.Some(Dict([("symbol", "BTC/USDT")])), None, None, Dict([("extra", Int64(42))]))
    failed += expect("parseTrades.sorted", "${parsedTrades.size}:${AnyToStr(parsedTrades[0].jsGet("timestamp"))}:${AnyToStr(parsedTrades[2].jsGet("timestamp"))}", "3:1000:3000")
    failed += expect("parseTrades.params", AnyToStr(parsedTrades[0].jsGet("extra")), "42")
    let parsedTradesWindow = alignSe.parseTrades(trIn, Option<Dict>.Some(Dict([("symbol", "BTC/USDT")])), Some(Int64(2500)), Some(Int64(1)), Dict())
    failed += expect("parseTrades.sinceLimit", "${parsedTradesWindow.size}:${AnyToStr(parsedTradesWindow[0].jsGet("timestamp"))}", "1:3000")
    let ordIn = ArrayList<Any>([Dict([("id", "o2"), ("symbol", "BTC/USDT"), ("timestamp", Int64(2000))]), Dict([("id", "o1"), ("symbol", "BTC/USDT"), ("timestamp", Int64(1000))]), Dict([("id", "o3"), ("symbol", "ETH/USDT"), ("timestamp", Int64(3000))])])
    let parsedOrders = alignSe.parseOrders(ordIn, Option<Dict>.Some(Dict([("symbol", "BTC/USDT")])), None, None, Dict([("extra", "yes")]))
    failed += expect("parseOrders.sorted", "${parsedOrders.size}:${AnyToStr(parsedOrders[0].jsGet("id"))}:${AnyToStr(parsedOrders[1].jsGet("id"))}", "2:o1:o2")
    failed += expect("parseOrders.params", AnyToStr(parsedOrders[0].jsGet("extra")), "yes")
    let ordDict = Dict([("o1", Dict([("symbol", "BTC/USDT"), ("timestamp", Int64(1000))])), ("o2", Dict([("symbol", "BTC/USDT"), ("timestamp", Int64(2000))]))])
    let parsedOrdersDict = alignSe.parseOrders(ordDict, Option<Dict>.Some(Dict([("symbol", "BTC/USDT")])), None, None, Dict())
    failed += expect("parseOrders.dict", "${parsedOrdersDict.size}:${AnyToStr(parsedOrdersDict[0].jsGet("id"))}:${AnyToStr(parsedOrdersDict[1].jsGet("id"))}", "2:o1:o2")
    let ledgerIn = ArrayList<Any>([Dict([("id", "l2"), ("currency", "ETH"), ("timestamp", Int64(2000))]), Dict([("id", "l1"), ("currency", "BTC"), ("timestamp", Int64(1000))]), Dict([("id", "l3"), ("currency", "BTC"), ("timestamp", Int64(3000))])])
    let parsedLedger = alignSe.parseLedger(ledgerIn, Option<Dict>.Some(Dict([("code", "BTC")])), Some(Int64(1500)), Some(Int64(1)), Dict([("extra", Int64(7))]))
    failed += expect("parseLedger.filtered", "${parsedLedger.size}:${AnyToStr(parsedLedger[0].jsGet("id"))}:${AnyToStr(parsedLedger[0].jsGet("extra"))}", "1:l3:7")
    let parsedTransfers = alignSe.parseTransfers(ledgerIn, Option<Dict>.Some(Dict([("code", "BTC")])), None, None, Dict())
    failed += expect("parseTransfers.sorted", "${parsedTransfers.size}:${AnyToStr(parsedTransfers[0].jsGet("id"))}:${AnyToStr(parsedTransfers[1].jsGet("id"))}", "2:l1:l3")
    let parsedTransactions = alignSe.parseTransactions(ledgerIn, Option<Dict>.Some(Dict([("code", "BTC")])), None, None, Dict([("extra", Int64(8))]))
    failed += expect("parseTransactions", "${parsedTransactions.size}:${AnyToStr(parsedTransactions[1].jsGet("timestamp"))}:${AnyToStr(parsedTransactions[1].jsGet("extra"))}", "2:3000:8")
    let wsTradesIn = ArrayList<Any>([Dict([("id", "w2"), ("symbol", "BTC/USDT"), ("timestamp", Int64(2000))]), Dict([("id", "w1"), ("symbol", "BTC/USDT"), ("timestamp", Int64(1000))])])
    let parsedWsTrades = alignSe.parseWsTrades(wsTradesIn, Option<Dict>.Some(Dict([("symbol", "BTC/USDT")])), None, None, Dict([("extra", "ws")]))
    failed += expect("parseWsTrades", "${parsedWsTrades.size}:${AnyToStr(parsedWsTrades[0].jsGet("id"))}:${AnyToStr(parsedWsTrades[0].jsGet("extra"))}", "2:w1:ws")
    let toArrDict = alignEx.toArray(Dict([("a", Int64(1)), ("b", Int64(2))]))
    failed += expect("toArray.dict", toArrDict.size.toString(), "2")
    let arrRows = ArrayList<Any>([ArrayList<Any>(["k1", Int64(1)]), ArrayList<Any>(["k2", Int64(2)])])
    let indexedRows = alignEx.indexBy(arrRows, Int64(0), Dict())
    failed += expect("indexBy.arrayRows", indexedRows.keys().jsJoin(","), "k1,k2")
    let sortIn = ArrayList<Any>([Dict([("x", Int64(2))]), Dict([("x", Int64(1))])])
    let sortOut = alignEx.sortBy(sortIn, "x", false, Int64(0), Float64(1.0))
    failed += expect("sortBy.noMutate", "${AnyToStr(AsDict(sortIn[0]).jsGet("x"))}:${AnyToStr(AsDict(sortOut[0]).jsGet("x"))}", "2:1")
    let slRaw = Dict([("bids", ArrayList<Any>([Dict([("price", "99.5"), ("amount", "2"), ("count", Int64(3))]), Dict([("price", "100.5"), ("amount", "1"), ("count", Int64(5))])]))])
    let slBook = alignEx.parseOrderBook(Option<Dict>.Some(slRaw), Option<String>.Some("BTC/USDT"), None, "bids", "asks", "price", "amount", "count")
    let sideSlice = alignEx.arraySlice(slBook.jsGet("bids"), 0.0, Some(Int64(2)))
    failed += expect("arraySlice.orderBookSide", sideSlice.size.toString(), "2")
    let safeExtra = Dict([("b", true), ("d", Dict([("a", Int64(1))])), ("num", 12.5), ("str", "ok")])
    failed += expect("safeString.boolDefault", alignEx.safeString(safeExtra, "b", Option<String>.Some("-")).getOrThrow(), "-")
    failed += expect("safeString.dictDefault", alignEx.safeString(safeExtra, "d", Option<String>.Some("-")).getOrThrow(), "-")
    failed += expect("safeStringN.number", alignEx.safeStringN(Dict([("num", 12.5)]), ArrayList<Any>(["num"]), Option<String>.Some("-")).getOrThrow(), "12.5")
    failed += expect("safeStringN.boolFirst", alignEx.safeStringN(safeExtra, ArrayList<Any>(["b", "str"]), Option<String>.Some("-")).getOrThrow(), "-")
    let sb = alignEx.safeBalance(Dict([("BTC", Dict([("free", "1"), ("used", "0.5"), ("total", "1.5"), ("debt", "0.25")]))]))
    failed += expect("safeBalance.debt", AnyToStr(AsDict(AsDict(sb.jsGet("debt"))).jsGet("BTC")), "0.25")
    failed += expect("safeOrder.tradeAverage", AnyToStr(ordTrades.jsGet("average")), "10")
    let typedSymbols = ArrayList<String>(["BTC/USDT"])
    let typedSymbolsAny: Any = typedSymbols
    let asArrTyped = AsArr(typedSymbolsAny)
    failed += expect("asArr.typedStrings", asArrTyped.size.toString(), "1")
    let tickersDictInput = Dict([("BTC/USDT", Dict([("symbol", "BTC/USDT")])), ("ETH/USDT", Dict([("symbol", "ETH/USDT")]))])
    let filteredTickers = alignSe.filterByArrayTickers(tickersDictInput, "symbol", typedSymbolsAny)
    failed += expect("filterByArrayTickers.dictTypedSymbols", filteredTickers.keys().jsJoin(","), "BTC/USDT")
    // Base behavior locked by the official static fixtures (bitstamp/coinbase/kraken).
    failed += expect("parseToInt.trunc", FloatStr(alignEx.parseToInt(1703148143.996)), "1703148143")
    failed += expectBool("rawValue.arrayStringKey", IsNull(SafeValue(ArrayList<Any>([Int64(7)]), "cost")), true)
    failed += expectBool("rawValue.arrayIndexKey", AnyToStr(SafeValue(ArrayList<Any>([Int64(7)]), Int64(0))) == "7", true)
    let curStruct = alignEx.safeCurrencyStructure(Dict([("id", "USDT"), ("code", "USDT")]))
    failed += expectBool("safeCurrencyStructure.fees", curStruct.contains("fees") && AsDict(curStruct.jsGet("fees")).keys().size == 0, true)
    failed += expectBool("safeCurrencyStructure.numericId", curStruct.contains("numericId"), true)
    let (defaultMarketType, _) = alignEx.handleMarketTypeAndParams("fetchTradingFees", None, Dict(), None)
    failed += expect("handleMarketTypeAndParams.default", defaultMarketType, "spot")
    let netEx = Exchange(Dict([("id", "netex"), ("options", Dict([("networks", Dict([("ERC20", "ethereum")]))]))]))
    netEx.ensureDescribed()
    failed += expect("networkIdToCode.invert", netEx.networkIdToCode(Some("ethereum"), None).getOrThrow(), "ERC20")
    let posSafe = alignEx.safePosition(Dict([("symbol", "X"), ("contracts", "2"), ("contractSize", "0.01"), ("markPrice", "71145"), ("side", "long")]))
    failed += expect("safePosition.notional", AnyToStr(posSafe.jsGet("notional")), "1422.9")
    failed += expectBool("safePosition.positionMargin", posSafe.contains("positionMargin"), true)
    // Arbitrary-precision convertToBigInt/modPow (TS bigint) and implicit-API list params.
    failed += expect("convertToBigInt.large", alignEx.convertToBigInt("3000000000000000000000"), "3000000000000000000000")
    failed += expect("convertToBigInt.hex", alignEx.convertToBigInt("0x10"), "16")
    failed += expect("convertToBigInt.negative", alignEx.convertToBigInt("-0x10"), "-16")
    let modSmall = alignEx.modPow(alignEx.convertToBigInt("4"), alignEx.convertToBigInt("13"), alignEx.convertToBigInt("497"))
    failed += expect("modPow.small", alignEx.intToBase16(modSmall), "1bd")
    let modBig = alignEx.modPow(alignEx.convertToBigInt("2"), alignEx.convertToBigInt("100"), alignEx.convertToBigInt("0x7fffffffffffffffffffffffffffffff"))
    failed += expect("modPow.big", alignEx.intToBase16(modBig), "10000000000000000000000000")
    let listParamsVal = ListParams(ArrayList<Any>([Dict([("a", Int64(1))])]))
    failed += expectBool("listParams.isArr", IsArr(listParamsVal), true)
    failed += expect("listParams.json", JsonStringify(listParamsVal, NULL), "[{\"a\":1}]")
    failed += expectBool("listParams.omit", alignEx.omit(listParamsVal, ArrayList<Any>(["missing"])) is ListParams, true)
    failed += expectBool("listParams.isEmpty", alignEx.isEmpty(ListParams(ArrayList<Any>())), true)
    let cfgCredEx = Exchange(Dict([("id", "cfgcred"), ("accountId", "12345"), ("login", "login")]))
    cfgCredEx.ensureDescribed()
    failed += expect("config.accountId", cfgCredEx.accountId, "12345")
    failed += expect("config.login", cfgCredEx.login, "login")
    // Cangjie `as` always yields an Option: `(x as Any) is Cls` tests the wrapper and is always
    // false, while the bare operand (and an implicit widening to Any) keeps the runtime type.
    // Generated `catch (e) { e instanceof X }` relies on this (printers/cangjie/expr.ts typeCheckExpr).
    var caughtOpt: ?Exception = None
    try {
        throw OrderNotFound("selftest")
    } catch (e: Exception) {
        caughtOpt = Some(e)
    }
    if (let Some(caught) <- caughtOpt) {
        failed += expectBool("instanceof.catchBare", (caught is OrderNotFound), true)
        failed += expectBool("instanceof.catchBase", (caught is ExchangeError), true)
        failed += expectBool("instanceof.catchUnrelated", (caught is NetworkError), false)
        failed += expectBool("instanceof.asAnyLosesType", ((caught as Any) is OrderNotFound), false)
        let widened: Any = caught
        failed += expectBool("instanceof.implicitAnyKeepsType", (widened is OrderNotFound), true)
    } else {
        failed += expectBool("instanceof.caught", false, true)
    }
    if (failed == 0) {
        println("selftest: all ok")
    } else {
        println("selftest: ${failed.toString()} failures")
    }
    if (failed == 0) {
        return 0
    }
    1
}
