// PLEASE DO NOT EDIT: hand-written Cangjie equivalents of the official base tests that the
// transpiler cannot lower (test.cryptography.ts is NO_AUTO_TRANSPILE and imports @noble/*).
//
// Uses runtime primitives from exchange_base.cj (hash/hmac/ecdsa/jwt/crc32) and builds its
// dummy signing key at runtime instead of embedding a private-key literal.

package ccxt

func baseRepeatText(text: String, count: Int64): String {
    var out = ""
    var i: Int64 = 0
    while (i < count) {
        out += text
        i += 1
    }
    out
}

func testCryptography(): Unit {
    let exchange = Exchange(Dict([("id", "sampleexchange")]))
    // hash: sha256/md5/sha1 hex digests
    assert(AnyToStr(exchange.hash(exchange.encode(""), sha256Algo, Some("hex"))) == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", "sha256 empty")
    assert(AnyToStr(exchange.hash(exchange.encode("cheese"), sha256Algo, Some("hex"))) == "873ac9ffea4dd04fa719e8920cd6938f0c23cd678af330939cff53c3d2855f34", "sha256 cheese")
    assert(AnyToStr(exchange.hash(exchange.encode(""), md5Algo, Some("hex"))) == "d41d8cd98f00b204e9800998ecf8427e", "md5 empty")
    assert(AnyToStr(exchange.hash(exchange.encode("sexyfish"), md5Algo, Some("hex"))) == "c8a35464aa9d5683585786f44d5889f8", "md5 sexyfish")
    assert(AnyToStr(exchange.hash(exchange.encode(""), sha1Algo, Some("hex"))) == "da39a3ee5e6b4b0d3255bfef95601890afd80709", "sha1 empty")
    assert(AnyToStr(exchange.hash(exchange.encode("nutella"), sha1Algo, Some("hex"))) == "b3d60a34b744159793c483b067c56d8affc5111a", "sha1 nutella")
    // hmac
    assert(AnyToStr(exchange.hmac(exchange.encode("hello"), exchange.encode("there"), sha256Algo, Some("hex"))) == "551e1c1ecbce0fe9b643745a376584a6289f5f43a46861b315fac9edc8d52a26", "hmac sha256")
    assert(AnyToStr(exchange.hmac(exchange.encode("a message"), exchange.encode("a secret"), md5Algo, Some("hex"))) == "0bfa503bdbc7358185fcd49b4869e23d", "hmac md5")
    // ecdsa (RFC 6979 secp256k1)
    let privateKey = baseRepeatText("1a", 32)
    let sig1 = exchange.ecdsa("1a", privateKey, secp256k1, sha256Algo, false)
    assert((exchange.safeString(sig1, "r", None) ?? "") == "23dcb2a2a3728a35eb1a35cc01743c4609550d9cceaf2083550f13a9eb135f9f", "ecdsa r1")
    assert((exchange.safeString(sig1, "s", None) ?? "") == "317963fcac18e4ec9f7921b97d7ea0c82a873dd6299cbfb6af016e08ef5ed667", "ecdsa s1")
    assert((exchange.safeInteger(sig1, "v", None) ?? Int64(-1)) == 0, "ecdsa v1")
    let sig2 = exchange.ecdsa(privateKey, privateKey, secp256k1, NULL, false)
    assert((exchange.safeString(sig2, "r", None) ?? "") == "b84a36a6fbabd5277ede578448b93d48e70b38efb5b15b1d4e2a298accf938b1", "ecdsa r2")
    assert((exchange.safeString(sig2, "s", None) ?? "") == "66ebfb8221cda925526e699a59cd221bb4cc84bdc563024b1802c4d9e1d8bbe9", "ecdsa s2")
    assert((exchange.safeInteger(sig2, "v", None) ?? Int64(-1)) == 1, "ecdsa v2")
    // HS256 jwt
    let token = exchange.jwt(Dict([("lil", "xan")]), exchange.encode("betrayed"), sha256Algo, false, Dict())
    assert(token == "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJsaWwiOiJ4YW4ifQ.md-oFvZagA-NXmZoRNyJOQ7zwK-PWUMmMQ_LI9ZOKaM", "jwt hs256")
    // crc32
    assert(exchange.crc32("hello", true) == 907060870.0, "crc32 hello")
    assert(exchange.crc32("tasty chicken breast :)", true) == 825820175.0, "crc32 tasty")
    assert(exchange.crc32("21101:0.00123125:21102:-0.001:21100:0.710705:21103:-0.001:21096:0.71076:21104:-0.001:21094:1.0746:21105:-0.001:21093:0.710854:21106:-0.419:21092:0.01368102:21107:-0.001:21090:0.710975:21109:-0.001:21089:0.63586344:21110:-1.186213:21087:0.299:21111:-0.48751202:21086:0.9493:21112:-0.03702409:21082:0.03537667:21113:-0.712385:21081:0.00101366:21114:-0.2903:21079:0.710713:21115:-0.001:21078:0.997048:21116:-0.60089827:21077:0.23770225:21117:-0.83201:21076:0.03619135:21118:-0.09996142:21075:0.1272433:21119:-1.09681107:21074:0.7447885:21120:-0.04771792:21073:0.0011:21121:-0.91495684:21072:0.73311632:21122:-0.07940416:21071:0.09817:21123:-0.39376843:21070:0.19101052:21124:-1.51692599:21069:0.2757:21125:-0.11107322:21068:0.12480303:21126:-0.12704666:21067:0.4201:21128:-0.12804666", true) == -51055998.0, "crc32 orderbook")
}

// Cangjie equivalent of the portable pieces of language_specific/test.languageSpecific.ts
// (the Node/prototype reflection and local HTTP/TLS server subtests do not apply to Cangjie).
func testLanguageSpecific(): Unit {
    let exchange = Exchange(Dict([
        ("id", "sample"),
        ("markets", Dict([("ETH/BTC", Dict([("id", "ETH/BTC"), ("symbol", "ETH/BTC"), ("base", "ETH"), ("quote", "BTC")]))]))
    ]))
    exchange.ensureDescribed()
    let input = Dict([
        ("ETH", Dict([("free", 10), ("used", 10), ("total", 20)])),
        ("ZEC", Dict([("free", 0), ("used", 0), ("total", 0)]))
    ])
    let actual = exchange.safeBalance(input)
    let eth = exchange.safeDict(actual, "ETH", Dict())
    assert(exchange.safeNumber(eth, "free", None) == Some(10.0), "safeBalance ETH free")
    assert(exchange.safeNumber(eth, "used", None) == Some(10.0), "safeBalance ETH used")
    assert(exchange.safeNumber(eth, "total", None) == Some(20.0), "safeBalance ETH total")
    let zec = exchange.safeDict(actual, "ZEC", Dict())
    assert(exchange.safeNumber(zec, "free", None) == Some(0.0), "safeBalance ZEC free")
    assert(exchange.safeNumber(exchange.safeDict(actual, "free", Dict()), "ETH", None) == Some(10.0), "safeBalance free.ETH")
    assert(exchange.safeNumber(exchange.safeDict(actual, "total", Dict()), "ZEC", None) == Some(0.0), "safeBalance total.ZEC")
    // precisionFromString with exponent zero is positive zero
    for (text in ["1e0", "-1e0", "1E+00", "1e-0"]) {
        assert(exchange.precisionFromString(Some(text)) == Some(Int64(0)), "precisionFromString zero " + text)
    }
    // wrong-typed bool option throws BadRequest
    let optExchange = Exchange(Dict([("id", "sampleexchange"), ("options", Dict([("fetchX", Dict([("wrongBool", "yes")]))]))]))
    let threw = try {
        optExchange.handleOptionBoolAndParams(Dict(), "fetchX", "wrongBool", false)
        false
    } catch (_: Exception) {
        true
    }
    assert(threw, "wrong bool option should throw")
}