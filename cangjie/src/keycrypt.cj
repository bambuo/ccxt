// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// AES-128/192/256 (encrypt/decrypt + CBC + PKCS#7), PBKDF2-HMAC and encrypted PKCS#8
// (PBES2) decryption for PEM `-----BEGIN ENCRYPTED PRIVATE KEY-----` files.

package ccxt

import std.collection.*

func kcGfMul(a: Int64, b: Int64): Int64 {
    var p: Int64 = 0
    var aa = a & 0xFF
    var bb = b & 0xFF
    for (i in 0..8) {
        if ((bb & 1) != 0) {
            p = p ^ aa
        }
        let hi = aa & 0x80
        aa = (aa << 1) & 0xFF
        if (hi != 0) {
            aa = aa ^ 0x1B
        }
        bb = bb >> 1
    }
    p
}

func kcRotl8(x: Int64, n: Int64): Int64 {
    ((x << n) | (x >> (8 - n))) & 0xFF
}

var kcSboxCache: ?Array<Int64> = None
var kcInvSboxCache: ?Array<Int64> = None

func kcSbox(): Array<Int64> {
    if (let Some(s) <- kcSboxCache) {
        return s
    }
    let sbox = Array<Int64>(256, repeat: 0)
    for (x in 0..256) {
        var inv: Int64 = 1
        if (x == 0) {
            inv = 0
        } else {
            var base = x
            var e: Int64 = 254
            inv = 1
            while (e > 0) {
                if ((e & 1) != 0) {
                    inv = kcGfMul(inv, base)
                }
                base = kcGfMul(base, base)
                e = e >> 1
            }
        }
        let s = inv ^ kcRotl8(inv, 1) ^ kcRotl8(inv, 2) ^ kcRotl8(inv, 3) ^ kcRotl8(inv, 4) ^ 0x63
        sbox[x] = s & 0xFF
    }
    kcSboxCache = Some(sbox)
    sbox
}

func kcInvSbox(): Array<Int64> {
    if (let Some(s) <- kcInvSboxCache) {
        return s
    }
    let box = kcSbox()
    let inv = Array<Int64>(256, repeat: 0)
    for (x in 0..256) {
        inv[box[x]] = x
    }
    kcInvSboxCache = Some(inv)
    inv
}

func kcSubWord(w: Int64, sbox: Array<Int64>): Int64 {
    let b0 = sbox[Int64((w >> 24) & 0xFF)]
    let b1 = sbox[Int64((w >> 16) & 0xFF)]
    let b2 = sbox[Int64((w >> 8) & 0xFF)]
    let b3 = sbox[Int64(w & 0xFF)]
    (b0 << 24) | (b1 << 16) | (b2 << 8) | b3
}

func kcExpandKey(key: Array<Byte>): (Array<Int64>, Int64) {
    let nk = key.size / 4
    if (nk != 4 && nk != 6 && nk != 8) {
        throw Exception("aes: invalid key size ${key.size}")
    }
    let nr = nk + 6
    let wCount = 4 * (nr + 1)
    let w = Array<Int64>(wCount, repeat: 0)
    for (i in 0..nk) {
        w[i] = (Int64(key[4 * i]) << 24) | (Int64(key[4 * i + 1]) << 16) | (Int64(key[4 * i + 2]) << 8) | Int64(key[4 * i + 3])
    }
    let sbox = kcSbox()
    let rcon = Array<Int64>(16, repeat: 0)
    rcon[1] = 1
    for (i in 2..16) {
        rcon[i] = kcGfMul(rcon[i - 1], 2)
    }
    var i = nk
    while (i < wCount) {
        var temp = w[i - 1]
        if (i % nk == 0) {
            let rot = ((temp << 8) | (temp >> 24)) & 0xFFFFFFFF
            temp = kcSubWord(rot, sbox) ^ (rcon[i / nk] << 24)
        } else if (nk > 6 && (i % nk == 4)) {
            temp = kcSubWord(temp, sbox)
        }
        w[i] = (w[i - nk] ^ temp) & 0xFFFFFFFF
        i += 1
    }
    (w, nr)
}

func kcAddRoundKey(st: Array<Int64>, w: Array<Int64>, round: Int64): Unit {
    for (c in 0..4) {
        let word = w[round * 4 + c]
        for (r in 0..4) {
            st[c * 4 + r] = st[c * 4 + r] ^ ((word >> (24 - 8 * r)) & 0xFF)
        }
    }
}

func kcShiftRows(st: Array<Int64>): Unit {
    let copy = Array<Int64>(16, repeat: 0)
    for (i in 0..16) {
        copy[i] = st[i]
    }
    for (r in 1..4) {
        for (c in 0..4) {
            st[c * 4 + r] = copy[((c + r) % 4) * 4 + r]
        }
    }
}

func kcInvShiftRows(st: Array<Int64>): Unit {
    let copy = Array<Int64>(16, repeat: 0)
    for (i in 0..16) {
        copy[i] = st[i]
    }
    for (r in 1..4) {
        for (c in 0..4) {
            st[c * 4 + r] = copy[((c - r + 4) % 4) * 4 + r]
        }
    }
}

func kcMixColumns(st: Array<Int64>): Unit {
    for (c in 0..4) {
        let a0 = st[c * 4]
        let a1 = st[c * 4 + 1]
        let a2 = st[c * 4 + 2]
        let a3 = st[c * 4 + 3]
        st[c * 4] = kcGfMul(a0, 2) ^ kcGfMul(a1, 3) ^ a2 ^ a3
        st[c * 4 + 1] = a0 ^ kcGfMul(a1, 2) ^ kcGfMul(a2, 3) ^ a3
        st[c * 4 + 2] = a0 ^ a1 ^ kcGfMul(a2, 2) ^ kcGfMul(a3, 3)
        st[c * 4 + 3] = kcGfMul(a0, 3) ^ a1 ^ a2 ^ kcGfMul(a3, 2)
    }
}

func kcInvMixColumns(st: Array<Int64>): Unit {
    for (c in 0..4) {
        let a0 = st[c * 4]
        let a1 = st[c * 4 + 1]
        let a2 = st[c * 4 + 2]
        let a3 = st[c * 4 + 3]
        st[c * 4] = kcGfMul(a0, 14) ^ kcGfMul(a1, 11) ^ kcGfMul(a2, 13) ^ kcGfMul(a3, 9)
        st[c * 4 + 1] = kcGfMul(a0, 9) ^ kcGfMul(a1, 14) ^ kcGfMul(a2, 11) ^ kcGfMul(a3, 13)
        st[c * 4 + 2] = kcGfMul(a0, 13) ^ kcGfMul(a1, 9) ^ kcGfMul(a2, 14) ^ kcGfMul(a3, 11)
        st[c * 4 + 3] = kcGfMul(a0, 11) ^ kcGfMul(a1, 13) ^ kcGfMul(a2, 9) ^ kcGfMul(a3, 14)
    }
}

func kcLoadState(block: Array<Byte>, offset: Int64): Array<Int64> {
    let st = Array<Int64>(16, repeat: 0)
    for (i in 0..16) {
        st[i] = Int64(block[offset + i])
    }
    st
}

func kcStoreState(st: Array<Int64>, out: Array<Byte>, offset: Int64): Unit {
    for (i in 0..16) {
        out[offset + i] = UInt8(st[i] & 0xFF)
    }
}

func kcEncryptBlock(st: Array<Int64>, w: Array<Int64>, nr: Int64): Unit {
    let sbox = kcSbox()
    kcAddRoundKey(st, w, 0)
    var round: Int64 = 1
    while (round < nr) {
        for (i in 0..16) {
            st[i] = sbox[st[i]]
        }
        kcShiftRows(st)
        kcMixColumns(st)
        kcAddRoundKey(st, w, round)
        round += 1
    }
    for (i in 0..16) {
        st[i] = sbox[st[i]]
    }
    kcShiftRows(st)
    kcAddRoundKey(st, w, nr)
}

func kcDecryptBlock(st: Array<Int64>, w: Array<Int64>, nr: Int64): Unit {
    let inv = kcInvSbox()
    kcAddRoundKey(st, w, nr)
    var round: Int64 = nr - 1
    while (round >= 1) {
        kcInvShiftRows(st)
        for (i in 0..16) {
            st[i] = inv[st[i]]
        }
        kcAddRoundKey(st, w, round)
        kcInvMixColumns(st)
        round -= 1
    }
    kcInvShiftRows(st)
    for (i in 0..16) {
        st[i] = inv[st[i]]
    }
    kcAddRoundKey(st, w, 0)
}

public func AesEncryptBlock(key: Array<Byte>, block: Array<Byte>): Array<Byte> {
    if (block.size != 16) {
        throw Exception("aes: block must be 16 bytes")
    }
    let expanded = kcExpandKey(key)
    let st = kcLoadState(block, 0)
    kcEncryptBlock(st, expanded[0], expanded[1])
    let out = Array<Byte>(16, repeat: 0)
    kcStoreState(st, out, 0)
    out
}

public func AesDecryptBlock(key: Array<Byte>, block: Array<Byte>): Array<Byte> {
    if (block.size != 16) {
        throw Exception("aes: block must be 16 bytes")
    }
    let expanded = kcExpandKey(key)
    let st = kcLoadState(block, 0)
    kcDecryptBlock(st, expanded[0], expanded[1])
    let out = Array<Byte>(16, repeat: 0)
    kcStoreState(st, out, 0)
    out
}

public func AesCbcEncrypt(key: Array<Byte>, iv: Array<Byte>, plain: Array<Byte>): Array<Byte> {
    if (iv.size != 16) { throw Exception("aes: IV must be 16 bytes") }
    if (plain.size % 16 != 0) { throw Exception("aes: plaintext must be block aligned") }
    let expanded = kcExpandKey(key)
    let out = Array<Byte>(plain.size, repeat: 0)
    var prev = iv
    var off: Int64 = 0
    while (off < plain.size) {
        let st = Array<Int64>(16, repeat: 0)
        for (i in 0..16) {
            st[i] = Int64(plain[off + i] ^ prev[i])
        }
        kcEncryptBlock(st, expanded[0], expanded[1])
        kcStoreState(st, out, off)
        prev = out[off..(off + 16)]
        off += 16
    }
    out
}

public func AesCbcDecrypt(key: Array<Byte>, iv: Array<Byte>, cipher: Array<Byte>): Array<Byte> {
    if (iv.size != 16) { throw Exception("aes: IV must be 16 bytes") }
    if (cipher.size % 16 != 0) { throw Exception("aes: ciphertext must be block aligned") }
    let expanded = kcExpandKey(key)
    let out = Array<Byte>(cipher.size, repeat: 0)
    var prev = iv
    var off: Int64 = 0
    while (off < cipher.size) {
        let st = kcLoadState(cipher, off)
        kcDecryptBlock(st, expanded[0], expanded[1])
        for (i in 0..16) {
            out[off + i] = UInt8((st[i] & 0xFF) ^ Int64(prev[i]))
        }
        prev = cipher[off..(off + 16)]
        off += 16
    }
    out
}

public func AesCbcEncryptPkcs7(key: Array<Byte>, iv: Array<Byte>, plain: Array<Byte>): Array<Byte> {
    let pad = 16 - (plain.size % 16)
    let buf = ArrayList<Byte>()
    for (b in plain) {
        buf.add(b)
    }
    var i: Int64 = 0
    while (i < pad) {
        buf.add(UInt8(pad))
        i += 1
    }
    AesCbcEncrypt(key, iv, buf.toArray())
}

public func AesCbcDecryptPkcs7(key: Array<Byte>, iv: Array<Byte>, cipher: Array<Byte>): Array<Byte> {
    let plain = AesCbcDecrypt(key, iv, cipher)
    if (plain.size == 0 || plain.size % 16 != 0) {
        throw Exception("aes: invalid padded plaintext")
    }
    let pad = Int64(plain[plain.size - 1])
    if (pad < 1 || pad > 16) {
        throw Exception("aes: invalid PKCS7 padding")
    }
    var i = plain.size - pad
    while (i < plain.size) {
        if (Int64(plain[i]) != pad) {
            throw Exception("aes: invalid PKCS7 padding")
        }
        i += 1
    }
    plain[0..(plain.size - pad)]
}

/** PBKDF2 with the given HMAC digest ("sha1" | "sha256" | "sha384" | "sha512"). */
public func Pbkdf2Hmac(prfAlgo: String, password: Array<Byte>, salt: Array<Byte>, iterations: Int64, dkLen: Int64): Array<Byte> {
    if (iterations < 1) { throw Exception("pbkdf2: iterations must be >= 1") }
    let hLen = Int64(DigestBytes(prfAlgo, Array<Byte>(0, repeat: 0)).size)
    let out = ArrayList<Byte>()
    var block: Int64 = 1
    while (out.size < dkLen) {
        let ctr = Array<Byte>(4, repeat: 0)
        ctr[0] = UInt8((block >> 24) & 0xFF)
        ctr[1] = UInt8((block >> 16) & 0xFF)
        ctr[2] = UInt8((block >> 8) & 0xFF)
        ctr[3] = UInt8(block & 0xFF)
        var u = HmacBytes(secpBytesConcat(salt, ctr), password, prfAlgo)
        let t = Array<Byte>(u.size, repeat: 0)
        for (i in 0..u.size) {
            t[i] = u[i]
        }
        var j: Int64 = 1
        while (j < iterations) {
            u = HmacBytes(u, password, prfAlgo)
            for (i in 0..u.size) {
                t[i] = t[i] ^ u[i]
            }
            j += 1
        }
        for (b in t) {
            out.add(b)
        }
        block += 1
    }
    out.toArray()[0..dkLen]
}

func kcDerIntToInt64(content: Array<Byte>): Int64 {
    var v: Int64 = 0
    for (b in content) {
        v = v * 256 + Int64(b)
    }
    v
}

/**
 * Decrypt a PEM `-----BEGIN ENCRYPTED PRIVATE KEY-----` (PKCS#8 PBES2: PBKDF2 + AES-CBC)
 * and return the inner PrivateKeyInfo DER bytes.
 */
public func PemDecryptEncryptedPkcs8(pem: String, password: String): Array<Byte> {
    if (pem.jsIndexOf("-----BEGIN ENCRYPTED PRIVATE KEY-----") < 0) {
        throw Exception("Unsupported key format")
    }
    let der = pemToDer(pem)
    let top = derParseElements(der)
    if (top.size == 0 || top[0].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    let fields = derParseElements(top[0].content)
    if (fields.size < 2 || fields[0].tag != 0x30 || fields[1].tag != 0x04) {
        throw Exception("Unsupported key format")
    }
    let algFields = derParseElements(fields[0].content)
    if (algFields.size < 2 || algFields[0].tag != 0x06 || algFields[1].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    let algOid = derDecodeOid(algFields[0].content)
    if (algOid != "1.2.840.113549.1.5.13") {
        throw NotSupported("encrypted PKCS#8: unsupported algorithm ${algOid}")
    }
    let params = derParseElements(algFields[1].content)
    if (params.size < 2 || params[0].tag != 0x30 || params[1].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    let kdf = derParseElements(params[0].content)
    if (kdf.size < 2 || kdf[0].tag != 0x06 || kdf[1].tag != 0x30) {
        throw Exception("Unsupported key format")
    }
    let kdfOid = derDecodeOid(kdf[0].content)
    if (kdfOid != "1.2.840.113549.1.5.12") {
        throw NotSupported("encrypted PKCS#8: unsupported KDF ${kdfOid}")
    }
    let kdfParams = derParseElements(kdf[1].content)
    if (kdfParams.size < 2 || kdfParams[0].tag != 0x04 || kdfParams[1].tag != 0x02) {
        throw Exception("Unsupported key format")
    }
    let salt = kdfParams[0].content
    let iterations = kcDerIntToInt64(kdfParams[1].content)
    var keyLen: Int64 = -1
    var prfAlgo = "sha1"
    var idx: Int64 = 2
    if (idx < kdfParams.size && kdfParams[idx].tag == 0x02) {
        keyLen = kcDerIntToInt64(kdfParams[idx].content)
        idx += 1
    }
    if (idx < kdfParams.size && kdfParams[idx].tag == 0x30) {
        let prfFields = derParseElements(kdfParams[idx].content)
        if (prfFields.size > 0 && prfFields[0].tag == 0x06) {
            let prfOid = derDecodeOid(prfFields[0].content)
            if (prfOid == "1.2.840.113549.2.7") {
                prfAlgo = "sha1"
            } else if (prfOid == "1.2.840.113549.2.9") {
                prfAlgo = "sha256"
            } else if (prfOid == "1.2.840.113549.2.10") {
                prfAlgo = "sha384"
            } else if (prfOid == "1.2.840.113549.2.11") {
                prfAlgo = "sha512"
            } else {
                throw NotSupported("encrypted PKCS#8: unsupported PRF ${prfOid}")
            }
        }
    }
    let encScheme = derParseElements(params[1].content)
    if (encScheme.size < 2 || encScheme[0].tag != 0x06 || encScheme[1].tag != 0x04) {
        throw Exception("Unsupported key format")
    }
    let encOid = derDecodeOid(encScheme[0].content)
    var cipherKeyLen: Int64 = 0
    if (encOid == "2.16.840.1.101.3.4.1.2") {
        cipherKeyLen = 16
    } else if (encOid == "2.16.840.1.101.3.4.1.22") {
        cipherKeyLen = 24
    } else if (encOid == "2.16.840.1.101.3.4.1.42") {
        cipherKeyLen = 32
    } else {
        throw NotSupported("encrypted PKCS#8: unsupported cipher ${encOid}")
    }
    if (keyLen <= 0) {
        keyLen = cipherKeyLen
    }
    if (keyLen != cipherKeyLen) {
        throw Exception("encrypted PKCS#8: key length mismatch")
    }
    let iv = encScheme[1].content
    let key = Pbkdf2Hmac(prfAlgo, password.toArray(), salt, iterations, keyLen)
    AesCbcDecryptPkcs7(key, iv, fields[1].content)
}
