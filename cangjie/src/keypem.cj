// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// PEM/DER private-key parsing (SEC1 EC, PKCS#8, PKCS#1 RSA) plus RSA signing
// (RSASSA-PKCS1-v1_5 and RSASSA-PSS) and RSA PKCS#1 v1.5 decryption, covering the
// Exchange.rsa / Exchange.decryptPrivateKey / ES256 JWT surfaces.

package ccxt

import std.collection.*
import std.fs.*
import std.math.numeric.BigInt

// ---------------------------------------------------------------------------
// CSPRNG + small byte helpers
// ---------------------------------------------------------------------------

/** Cryptographically random bytes from the OS (`/dev/urandom`; macOS and Linux). */
public func SecureRandomBytes(n: Int64): Array<Byte> {
    let out = Array<Byte>(n, repeat: 0)
    if (n <= 0) { return out }
    let f = File("/dev/urandom", OpenMode.Read)
    try {
        var got: Int64 = 0
        while (got < n) {
            let chunk = Array<Byte>(n - got, repeat: 0)
            let r = f.read(chunk)
            if (r <= 0) {
                throw Exception("keypem: /dev/urandom read failed")
            }
            for (i in 0..r) {
                out[got + i] = chunk[i]
            }
            got += r
        }
    } finally {
        f.close()
    }
    out
}

func pemConcat(a: Array<Byte>, b: Array<Byte>): Array<Byte> {
    let out = Array<Byte>(a.size + b.size, repeat: 0)
    for (i in 0..a.size) {
        out[i] = a[i]
    }
    for (i in 0..b.size) {
        out[a.size + i] = b[i]
    }
    out
}

func pemPadLeft(bytes: Array<Byte>, len: Int64): Array<Byte> {
    if (bytes.size == len) { return bytes }
    if (bytes.size > len) {
        return bytes[(bytes.size - len)..bytes.size]
    }
    let out = Array<Byte>(len, repeat: 0)
    for (i in 0..bytes.size) {
        out[len - bytes.size + i] = bytes[i]
    }
    out
}

func pemDataBytes(x: Any): Array<Byte> {
    if (let Some(b) <- (x as Array<Byte>)) { return b }
    if (let Some(s) <- (x as String)) { return s.toArray() }
    AnyToStr(x).toArray()
}

// ---------------------------------------------------------------------------
// DER
// ---------------------------------------------------------------------------

class DerElement {
    var tag: Int64 = 0
    var content: Array<Byte> = Array<Byte>(0, repeat: 0)

    init(tag: Int64, content: Array<Byte>) {
        this.tag = tag
        this.content = content
    }
}

func derReadLength(bytes: Array<Byte>, offset: Int64): (Int64, Int64) {
    var length: Int64 = Int64(bytes[offset])
    var off = offset + 1
    if ((length & 0x80) != 0) {
        let numBytes = length & 0x7f
        length = 0
        var i: Int64 = 0
        while (i < numBytes && off < bytes.size) {
            length = length * 256 + Int64(bytes[off])
            off += 1
            i += 1
        }
    }
    (length, off)
}

func derParseElements(bytes: Array<Byte>): ArrayList<DerElement> {
    let elements = ArrayList<DerElement>()
    var offset: Int64 = 0
    while (offset < bytes.size) {
        let tag = Int64(bytes[offset])
        offset += 1
        if (offset > bytes.size) { break }
        let (length, next) = derReadLength(bytes, offset)
        offset = next
        var end = offset + length
        if (end > bytes.size) { end = bytes.size }
        let content = bytes[offset..end]
        elements.add(DerElement(tag, content))
        offset = end
    }
    elements
}

func derDecodeOid(bytes: Array<Byte>): String {
    if (bytes.size == 0) { return "" }
    let first = Int64(bytes[0])
    let parts = ArrayList<String>()
    parts.add((first / 40).toString())
    parts.add((first % 40).toString())
    var value: Int64 = 0
    var i: Int64 = 1
    while (i < bytes.size) {
        let b = Int64(bytes[i])
        value = value * 128 + (b & 0x7f)
        if ((b & 0x80) == 0) {
            parts.add(value.toString())
            value = 0
        }
        i += 1
    }
    parts.jsJoin(".")
}

func derBigInt(bytes: Array<Byte>): BigInt {
    // DER INTEGER is two's complement big-endian; key material is always positive.
    BigIntFromBytesUnsigned(bytes)
}

func pemToDer(pem: String): Array<Byte> {
    let out = ArrayList<Byte>()
    for (line in pem.jsSplit("\n")) {
        let t = line.trim()
        if (t.startsWith("-----BEGIN ") || t.startsWith("-----END ")) { continue }
        for (c in t.toArray()) {
            if (c != b' ' && c != b'\r' && c != b'\t') {
                out.add(c)
            }
        }
    }
    Base64Decode(String.fromUtf8(out.toArray()))
}

// ---------------------------------------------------------------------------
// EC private keys (SEC1 "EC PRIVATE KEY" and PKCS#8 "PRIVATE KEY")
// ---------------------------------------------------------------------------

func pemEcCurveName(oid: String): String {
    if (oid == "1.2.840.10045.3.1.7") { return "p256" }
    if (oid == "1.3.132.0.10") { return "secp256k1" }
    throw Exception("Unsupported curve: " + oid)
}

func pemEcPrivateOctet(fields: ArrayList<DerElement>): Array<Byte> {
    for (f in fields) {
        if (f.tag == 0x04) {
            return f.content
        }
    }
    throw Exception("Unsupported EC key format")
}

func pemEcCurveOidFromSec1(fields: ArrayList<DerElement>): String {
    for (f in fields) {
        if (f.tag == 0xa0 && f.content.size > 0) {
            let inner = derParseElements(f.content)
            if (inner.size > 0 && inner[0].tag == 0x06) {
                return derDecodeOid(inner[0].content)
            }
        }
    }
    return ""
}

func pemEcInfoFromPem(pem: String): (String, Array<Byte>) {
    let der = pemToDer(pem)
    let top = derParseElements(der)
    if (top.size == 0 || top[0].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    if (pem.jsIndexOf("-----BEGIN EC PRIVATE KEY-----") >= 0) {
        let fields = derParseElements(top[0].content)
        let key = pemEcPrivateOctet(fields)
        let oid = pemEcCurveOidFromSec1(fields)
        let curve = if (oid.size > 0) { pemEcCurveName(oid) } else { "p256" }
        return (curve, pemPadLeft(key, 32))
    }
    if (pem.jsIndexOf("-----BEGIN PRIVATE KEY-----") >= 0) {
        let fields = derParseElements(top[0].content)
        if (fields.size < 3 || fields[1].tag != 0x30) {
            throw Exception("Unsupported key format")
        }
        let algFields = derParseElements(fields[1].content)
        if (algFields.size < 2 || algFields[0].tag != 0x06) {
            throw Exception("Unsupported key format")
        }
        let algOid = derDecodeOid(algFields[0].content)
        if (algOid != "1.2.840.10045.2.1") {
            throw Exception("Unsupported key format")
        }
        let curveOid = derDecodeOid(algFields[1].content)
        let curve = pemEcCurveName(curveOid)
        let innerBytes = fields[2].content
        let innerTop = derParseElements(innerBytes)
        var key: Array<Byte>
        if (innerTop.size > 0 && innerTop[0].tag == 0x30) {
            let innerFields = derParseElements(innerTop[0].content)
            key = pemEcPrivateOctet(innerFields)
        } else {
            key = innerBytes
        }
        return (curve, pemPadLeft(key, 32))
    }
    throw Exception("Unsupported key format")
}

/**
 * EC private key info from any accepted secret shape: PEM string, PEM bytes, hex string,
 * or 32 raw bytes. Returns (curveName ["p256"|"secp256k1"|""], 32-byte private key).
 */
public func PemEcPrivateKeyInfo(secret: Any): (String, Array<Byte>) {
    if (let Some(b) <- (secret as Array<Byte>)) {
        let text = String.fromUtf8(b)
        if (text.jsIndexOf("-----BEGIN") >= 0) {
            return pemEcInfoFromPem(text)
        }
        return ("", pemPadLeft(b, 32))
    }
    if (let Some(s0) <- (secret as String)) {
        if (s0.jsIndexOf("-----BEGIN") >= 0) {
            return pemEcInfoFromPem(s0)
        }
        var h = s0
        if (h.startsWith("0x") || h.startsWith("0X")) { h = h[2..h.size] }
        if (h.size % 2 == 1) { h = "0" + h }
        return ("", pemPadLeft(HexToBytes(h), 32))
    }
    throw Exception("invalid EC private key")
}

// ---------------------------------------------------------------------------
// RSA private keys (PKCS#1 "RSA PRIVATE KEY" and PKCS#8 "PRIVATE KEY")
// ---------------------------------------------------------------------------

class RsaPrivateKey {
    var n: BigInt = SECP_ZERO
    var d: BigInt = SECP_ZERO
    var digits: Int64 = 0
    var bits: Int64 = 0

    init(n: BigInt, d: BigInt) {
        this.n = n
        this.d = d
        let raw = n.toBytes()
        // leading zero bytes would not be part of the modulus
        var start: Int64 = 0
        while (start < raw.size - 1 && raw[start] == 0) {
            start += 1
        }
        this.digits = raw.size - start
        var first = Int64(raw[start])
        var lead = 0
        while (first > 0 && (first & 0x80) == 0) {
            first = first * 2
            lead += 1
        }
        this.bits = this.digits * 8 - lead
    }
}

func pemRsaFromPkcs1(seqContent: Array<Byte>): RsaPrivateKey {
    let fields = derParseElements(seqContent)
    if (fields.size < 4) {
        throw Exception("Unsupported key format")
    }
    RsaPrivateKey(derBigInt(fields[1].content), derBigInt(fields[3].content))
}

func pemRsaKeyFromPem(pem: String): RsaPrivateKey {
    let der = pemToDer(pem)
    let top = derParseElements(der)
    if (top.size == 0 || top[0].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    if (pem.jsIndexOf("-----BEGIN RSA PRIVATE KEY-----") >= 0) {
        return pemRsaFromPkcs1(top[0].content)
    }
    if (pem.jsIndexOf("-----BEGIN PRIVATE KEY-----") >= 0) {
        let fields = derParseElements(top[0].content)
        if (fields.size < 3 || fields[1].tag != 0x30) {
            throw Exception("Unsupported key format")
        }
        let algFields = derParseElements(fields[1].content)
        if (algFields.size < 1 || algFields[0].tag != 0x06) {
            throw Exception("Unsupported key format")
        }
        let algOid = derDecodeOid(algFields[0].content)
        if (algOid != "1.2.840.113549.1.1.1") {
            throw Exception("Unsupported key format")
        }
        let innerTop = derParseElements(fields[2].content)
        if (innerTop.size == 0 || innerTop[0].tag != 0x30) {
            throw Exception("Unsupported key format")
        }
        return pemRsaFromPkcs1(innerTop[0].content)
    }
    throw Exception("Unsupported key format")
}

func pemRsaKeyOf(secret: Any): RsaPrivateKey {
    if (let Some(s) <- (secret as String)) {
        return pemRsaKeyFromPem(s)
    }
    if (let Some(b) <- (secret as Array<Byte>)) {
        return pemRsaKeyFromPem(String.fromUtf8(b))
    }
    throw Exception("rsa: unsupported private key type")
}

// ---------------------------------------------------------------------------
// RSA sign / decrypt
// ---------------------------------------------------------------------------

func rsaI2osp(x: BigInt, k: Int64): Array<Byte> {
    let out = Array<Byte>(k, repeat: 0)
    let raw = x.toBytes()
    var n = raw.size
    if (n > k) { n = k }
    for (i in 0..n) {
        out[k - n + i] = raw[raw.size - n + i]
    }
    out
}

func rsaDigestPrefix(hashAlgo: String): String {
    if (hashAlgo == "sha1") { return "3021300906052b0e03021a05000414" }
    if (hashAlgo == "sha256") { return "3031300d060960864801650304020105000420" }
    if (hashAlgo == "sha384") { return "3041300d060960864801650304020205000430" }
    if (hashAlgo == "sha512") { return "3051300d060960864801650304020305000440" }
    if (hashAlgo == "md5") { return "3020300c06082a864886f70d020505000410" }
    throw NotSupported("rsa: unsupported hash '${hashAlgo}'")
}

func rsaEmsaPkcs1(digest: Array<Byte>, hashAlgo: String, k: Int64): Array<Byte> {
    let prefix = HexToBytes(rsaDigestPrefix(hashAlgo))
    let tLen = prefix.size + digest.size
    if (k < tLen + 11) {
        throw Exception("rsa: key too short for PKCS1 v1.5")
    }
    let em = Array<Byte>(k, repeat: 0)
    em[0] = 0
    em[1] = 1
    for (i in 2..(k - tLen - 1)) {
        em[i] = 0xff
    }
    em[k - tLen - 1] = 0
    for (i in 0..prefix.size) {
        em[(k - tLen) + i] = prefix[i]
    }
    for (i in 0..digest.size) {
        em[(k - digest.size) + i] = digest[i]
    }
    em
}

func rsaMgf1(seed: Array<Byte>, maskLen: Int64, hashAlgo: String): Array<Byte> {
    let out = ArrayList<Byte>()
    var counter: Int64 = 0
    while (out.size < maskLen) {
        let ctr = Array<Byte>(4, repeat: 0)
        ctr[0] = UInt8((counter >> 24) & 0xff)
        ctr[1] = UInt8((counter >> 16) & 0xff)
        ctr[2] = UInt8((counter >> 8) & 0xff)
        ctr[3] = UInt8(counter & 0xff)
        let block = DigestBytes(hashAlgo, pemConcat(seed, ctr))
        for (b in block) {
            out.add(b)
        }
        counter += 1
    }
    out.toArray()[0..maskLen]
}

func rsaEmsaPss(digest: Array<Byte>, hashAlgo: String, key: RsaPrivateKey): Array<Byte> {
    let hLen = digest.size
    let emBits = key.bits - 1
    let emLen = (emBits + 7) / 8
    let salt = SecureRandomBytes(hLen)
    let mPrime = ArrayList<Byte>()
    for (i in 0..8) {
        mPrime.add(0)
    }
    for (b in digest) {
        mPrime.add(b)
    }
    for (b in salt) {
        mPrime.add(b)
    }
    let h = DigestBytes(hashAlgo, mPrime.toArray())
    let psLen = emLen - salt.size - h.size - 2
    if (psLen < 0) {
        throw Exception("rsa: key too small for PSS")
    }
    let db = ArrayList<Byte>()
    for (i in 0..psLen) {
        db.add(0)
    }
    db.add(1)
    for (b in salt) {
        db.add(b)
    }
    let dbBytes = db.toArray()
    let dbMask = rsaMgf1(h, dbBytes.size, hashAlgo)
    let maskedDB = Array<Byte>(dbBytes.size, repeat: 0)
    for (i in 0..dbBytes.size) {
        maskedDB[i] = dbBytes[i] ^ dbMask[i]
    }
    let clearBits = 8 * emLen - emBits
    if (clearBits > 0) {
        let mask = (0xff >> clearBits)
        maskedDB[0] = UInt8(Int64(maskedDB[0]) & mask)
    }
    let em = Array<Byte>(emLen, repeat: 0)
    for (i in 0..maskedDB.size) {
        em[i] = maskedDB[i]
    }
    for (i in 0..h.size) {
        em[maskedDB.size + i] = h[i]
    }
    em[emLen - 1] = 0xbc
    em
}

/** RSASSA-PKCS1-v1_5 (`padding="pkcs1"`) or RSASSA-PSS (`padding="pss"`) → base64 signature. */
public func RsaSign(request: Any, secret: Any, hashAlgo: String, padding: String): String {
    let key = pemRsaKeyOf(secret)
    let data = pemDataBytes(request)
    let digest = DigestBytes(hashAlgo, data)
    var em: Array<Byte>
    if (padding == "pss") {
        em = rsaEmsaPss(digest, hashAlgo, key)
    } else {
        em = rsaEmsaPkcs1(digest, hashAlgo, key.digits)
    }
    let m = BigIntFromBytesUnsigned(em)
    let s = secpMod(m, key.n).modPow(key.d, m: key.n)
    Base64Encode(rsaI2osp(s, key.digits))
}

/** RSA privateDecrypt with PKCS#1 v1.5 padding (TS `crypto.privateDecrypt`). */
public func RsaDecryptPkcs1(encryptionPrivKey: Any, encryptionSecret: String): Array<Byte> {
    let key = pemRsaKeyOf(encryptionPrivKey)
    let cipher = Base64Decode(encryptionSecret)
    let c = BigIntFromBytesUnsigned(cipher)
    let m = secpMod(c, key.n).modPow(key.d, m: key.n)
    let em = rsaI2osp(m, key.digits)
    if (em.size < 11 || em[0] != 0 || em[1] != 2) {
        throw Exception("rsa: invalid PKCS1 padding")
    }
    var i: Int64 = 2
    while (i < em.size && em[i] != 0) {
        i += 1
    }
    if (i < 10 || i >= em.size) {
        throw Exception("rsa: invalid PKCS1 padding")
    }
    em[(i + 1)..em.size]
}

// ---------------------------------------------------------------------------
// Ed25519 private keys (PKCS#8 "PRIVATE KEY" with OID 1.3.101.112)
// ---------------------------------------------------------------------------

func pemEd25519SeedFromPem(pem: String): Array<Byte> {
    let der = pemToDer(pem)
    let top = derParseElements(der)
    if (top.size == 0 || top[0].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    let fields = derParseElements(top[0].content)
    for (f in fields) {
        if (f.tag == 0x30) {
            let algFields = derParseElements(f.content)
            if (algFields.size > 0 && algFields[0].tag == 0x06) {
                let oid = derDecodeOid(algFields[0].content)
                if (oid != "1.3.101.112") {
                    throw Exception("Unsupported key format")
                }
            }
        }
    }
    for (f in fields) {
        if (f.tag == 0x04) {
            let content = f.content
            if (content.size == 32) {
                return content
            }
            let inner = derParseElements(content)
            for (g in inner) {
                if (g.tag == 0x04 && g.content.size == 32) {
                    return g.content
                }
            }
            if (content.size > 32) {
                return content[(content.size - 32)..content.size]
            }
        }
    }
    if (der.size >= 32) {
        return der[(der.size - 32)..der.size]
    }
    throw Exception("Unsupported key format")
}

/** 32-byte ed25519 seed from a seed/64-byte keypair, hex string, or PKCS#8 PEM. */
public func PemEd25519Seed(secret: Any): Array<Byte> {
    if (let Some(b) <- (secret as Array<Byte>)) {
        if (b.size == 32) { return b }
        if (b.size == 64) { return b[0..32] }
        let text = String.fromUtf8(b)
        if (text.jsIndexOf("-----BEGIN") >= 0) {
            return pemEd25519SeedFromPem(text)
        }
        throw Exception("eddsa: expected a 32-byte ed25519 seed, got ${b.size} bytes")
    }
    if (let Some(l) <- (secret as ArrayList<Any>)) {
        let b = CryptoBytes(l)
        if (b.size == 32) { return b }
        if (b.size == 64) { return b[0..32] }
        throw Exception("eddsa: expected a 32-byte ed25519 seed, got ${b.size} bytes")
    }
    if (let Some(s0) <- (secret as String)) {
        if (s0.jsIndexOf("-----BEGIN") >= 0) {
            return pemEd25519SeedFromPem(s0)
        }
        if (s0.toArray().size == 32) {
            return s0.toArray()
        }
        var h = s0
        if (h.startsWith("0x") || h.startsWith("0X")) { h = h[2..h.size] }
        if (h.size == 64) {
            return HexToBytes(h)
        }
        throw Exception("eddsa: expected a 32-byte ed25519 seed or PEM key")
    }
    throw Exception("eddsa: unsupported secret type")
}
