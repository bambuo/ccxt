// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Crypto: the digest family (SHA-2 256/384/512, MD5), HMAC, and the hex/base64 renderings the
// venues sign with. Pure Cangjie — stdx.crypto.digest loads libcrypto through a native layer that
// aborts under macOS security policy (see cangjie-crypto), so the SHA-512 shape comes from there
// and the rest follows FIPS 180-4 / RFC 1321 structure.

package ccxt

import std.collection.*
import std.math.*
import std.math.numeric.BigInt

// ---------------------------------------------------------------------------
// SHA-2, 32-bit words (SHA-256)
// ---------------------------------------------------------------------------

let SHA256_IV: Array<UInt32> = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]

let SHA256_K: Array<UInt32> = [0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
    0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa,
    0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb,
    0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624,
    0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb,
    0xbef9a3f7, 0xc67178f2]

@OverflowWrapping
func rotr32(x: UInt32, n: Int64): UInt32 {
    let m = n & 31
    (x >> m) | ((x << (31 - m)) << 1)
}

func beU32(p: Array<Byte>, off: Int64): UInt32 {
    var v = UInt32(0)
    for (i in 0..4) {
        v = (v << 8) | UInt32(p[off + i])
    }
    v
}

@OverflowWrapping
func putBE32(out: Array<Byte>, off: Int64, v: UInt32): Unit {
    var t = v
    var i = off + 3
    while (i >= off) {
        out[i] = UInt8(t & 0xFF)
        t = t >> 8
        i -= 1
    }
}

@OverflowWrapping
func sha256Block(h: Array<UInt32>, p: Array<Byte>, off: Int64): Unit {
    let w = Array<UInt32>(64, repeat: 0)
    var a = h[0]
    var b = h[1]
    var c = h[2]
    var d = h[3]
    var e = h[4]
    var f = h[5]
    var g = h[6]
    var hh = h[7]
    for (i in 0..64) {
        var wi = UInt32(0)
        if (i < 16) {
            wi = beU32(p, off + i * 4)
        } else {
            let v1 = w[i - 2]
            let s1 = rotr32(v1, 17) ^ rotr32(v1, 19) ^ (v1 >> 10)
            let v2 = w[i - 15]
            let s0 = rotr32(v2, 7) ^ rotr32(v2, 18) ^ (v2 >> 3)
            wi = s1 + w[i - 7] + s0 + w[i - 16]
        }
        w[i] = wi
        let t1 = hh + (rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25)) + ((e & f) ^ (!e & g)) + SHA256_K[i] + wi
        let t2 = (rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22)) + ((a & b) ^ (a & c) ^ (b & c))
        hh = g
        g = f
        f = e
        e = d + t1
        d = c
        c = b
        b = a
        a = t1 + t2
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
    h[4] = h[4] + e
    h[5] = h[5] + f
    h[6] = h[6] + g
    h[7] = h[7] + hh
}

/** SHA-256 core: one-shot digest over whole bytes (64-byte blocks, 8-byte BE bit length). */
@OverflowWrapping
func sha256Core(data: Array<Byte>): Array<Byte> {
    let h = Array<UInt32>(8, repeat: 0)
    for (i in 0..8) {
        h[i] = SHA256_IV[i]
    }
    let fullBlocks = data.size / 64
    for (bi in 0..fullBlocks) {
        sha256Block(h, data, bi * 64)
    }
    let rem = data.size % 64
    let bitLen = UInt64(data.size) * 8
    let last = Array<Byte>(64, repeat: 0)
    for (i in 0..rem) {
        last[i] = data[fullBlocks * 64 + i]
    }
    last[rem] = 0x80
    if (rem < 56) {
        putBE64(last, 56, bitLen)
        sha256Block(h, last, 0)
    } else {
        sha256Block(h, last, 0)
        let lenBlock = Array<Byte>(64, repeat: 0)
        putBE64(lenBlock, 56, bitLen)
        sha256Block(h, lenBlock, 0)
    }
    let out = Array<Byte>(32, repeat: 0)
    for (i in 0..8) {
        putBE32(out, i * 4, h[i])
    }
    out
}

// ---------------------------------------------------------------------------
// SHA-2, 64-bit words (SHA-512 / SHA-384) — shape from cangjie-crypto (Go-checked vectors)
// ---------------------------------------------------------------------------

let SHA512_IV: Array<UInt64> = [0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
    0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179]

let SHA384_IV: Array<UInt64> = [0xcbbb9d5dc1059ed8, 0x629a292a367cd507, 0x9159015a3070dd17, 0x152fecd8f70e5939,
    0x67332667ffc00b31, 0x8eb44a8768581511, 0xdb0c2e0d64f98fa7, 0x47b5481dbefa4fa4]

let SHA512_K: Array<UInt64> = [0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc,
    0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118, 0xd807aa98a3030242,
    0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2, 0x72be5d74f27b896f, 0x80deb1fe3b1696b1,
    0x9bdc06a725c71235, 0xc19bf174cf692694, 0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5,
    0x240ca1cc77ac9c65, 0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
    0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4, 0xc6e00bf33da88fc2,
    0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70, 0x27b70a8546d22ffc, 0x2e1b21385c26c926,
    0x4d2c6dfc5ac42aed, 0x53380d139d95b3df, 0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6,
    0x92722c851482353b, 0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30,
    0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8, 0x19a4c116b8d2d0c8,
    0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8, 0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb,
    0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3, 0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72,
    0x8cc702081a6439ec, 0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
    0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178, 0x06f067aa72176fba,
    0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b, 0x28db77f523047d84, 0x32caab7b40c72493,
    0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c, 0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec,
    0x6c44198c4a475817]

@OverflowWrapping
func rotr64(x: UInt64, n: Int64): UInt64 {
    let m = n & 63
    (x >> m) | ((x << (63 - m)) << 1)
}

func beU64(p: Array<Byte>, off: Int64): UInt64 {
    var v = UInt64(0)
    for (i in 0..8) {
        v = (v << 8) | UInt64(p[off + i])
    }
    v
}

@OverflowWrapping
func putBE64(out: Array<Byte>, off: Int64, v: UInt64): Unit {
    var t = v
    var i = off + 7
    while (i >= off) {
        out[i] = UInt8(t & 0xFF)
        t = t >> 8
        i -= 1
    }
}

@OverflowWrapping
func sha512Block(h: Array<UInt64>, p: Array<Byte>, off: Int64): Unit {
    let w = Array<UInt64>(80, repeat: 0)
    var a = h[0]
    var b = h[1]
    var c = h[2]
    var d = h[3]
    var e = h[4]
    var f = h[5]
    var g = h[6]
    var hh = h[7]
    for (i in 0..80) {
        var wi = UInt64(0)
        if (i < 16) {
            wi = beU64(p, off + i * 8)
        } else {
            let v1 = w[i - 2]
            let t1 = rotr64(v1, 19) ^ rotr64(v1, 61) ^ (v1 >> 6)
            let v2 = w[i - 15]
            let t2 = rotr64(v2, 1) ^ rotr64(v2, 8) ^ (v2 >> 7)
            wi = t1 + w[i - 7] + t2 + w[i - 16]
        }
        w[i] = wi
        let t1 = hh + (rotr64(e, 14) ^ rotr64(e, 18) ^ rotr64(e, 41)) + ((e & f) ^ (!e & g)) + SHA512_K[i] + wi
        let t2 = (rotr64(a, 28) ^ rotr64(a, 34) ^ rotr64(a, 39)) + ((a & b) ^ (a & c) ^ (b & c))
        hh = g
        g = f
        f = e
        e = d + t1
        d = c
        c = b
        b = a
        a = t1 + t2
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
    h[4] = h[4] + e
    h[5] = h[5] + f
    h[6] = h[6] + g
    h[7] = h[7] + hh
}

/** SHA-512/SHA-384 core: one-shot digest (128-byte blocks, 16-byte BE bit length). */
@OverflowWrapping
func sha512Core(data: Array<Byte>, truncate: Int64): Array<Byte> {
    let h = Array<UInt64>(8, repeat: 0)
    for (i in 0..8) {
        h[i] = SHA512_IV[i]
    }
    if (truncate == 48) {
        for (i in 0..8) {
            h[i] = SHA384_IV[i]
        }
    }
    let fullBlocks = data.size / 128
    for (bi in 0..fullBlocks) {
        sha512Block(h, data, bi * 128)
    }
    let rem = data.size % 128
    let bitLen = UInt64(data.size) * 8
    let last = Array<Byte>(128, repeat: 0)
    for (i in 0..rem) {
        last[i] = data[fullBlocks * 128 + i]
    }
    last[rem] = 0x80
    if (rem < 112) {
        putBE64(last, 112, UInt64(0))
        putBE64(last, 120, bitLen)
        sha512Block(h, last, 0)
    } else {
        sha512Block(h, last, 0)
        let lenBlock = Array<Byte>(128, repeat: 0)
        putBE64(lenBlock, 112, UInt64(0))
        putBE64(lenBlock, 120, bitLen)
        sha512Block(h, lenBlock, 0)
    }
    let out = Array<Byte>(truncate, repeat: 0)
    var off = 0
    var i = 0
    while (off < truncate) {
        putBE64(out, off, h[i])
        off += 8
        i += 1
    }
    out
}

// ---------------------------------------------------------------------------
// MD5 (RFC 1321)
// ---------------------------------------------------------------------------

let MD5_K: Array<UInt32> = [0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a,
    0xa8304613, 0xfd469501, 0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be, 0x6b901122, 0xfd987193,
    0xa679438e, 0x49b40821, 0xf61e2562, 0xc040b340, 0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453,
    0xd8a1e681, 0xe7d3fbc8, 0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8,
    0x676f02d9, 0x8d2a4c8a, 0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c, 0xa4beea44, 0x4bdecfa9,
    0xf6bb4b60, 0xbebfbc70, 0x289b7ec6, 0xeaa127fa, 0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5,
    0x1fa27cf8, 0xc4ac5665, 0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92,
    0xffeff47d, 0x85845dd1, 0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1, 0xf7537e82, 0xbd3af235,
    0x2ad7d2bb, 0xeb86d391]

let MD5_S: Array<Int64> = [7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
    5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
    4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
    6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21]

@OverflowWrapping
func putLE32(out: Array<Byte>, off: Int64, v: UInt32): Unit {
    var t = v
    for (i in 0..4) {
        out[off + i] = UInt8(t & 0xFF)
        t = t >> 8
    }
}

func leU32(p: Array<Byte>, off: Int64): UInt32 {
    var v = UInt32(0)
    var i = 3
    while (i >= 0) {
        v = (v << 8) | UInt32(p[off + i])
        i -= 1
    }
    v
}

@OverflowWrapping
func md5Core(data: Array<Byte>): Array<Byte> {
    let h: Array<UInt32> = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476]
    let fullBlocks = data.size / 64
    for (bi in 0..fullBlocks) {
        Md5Block(h, data, bi * 64)
    }
    let rem = data.size % 64
    let bitLen = UInt64(data.size) * 8
    let last = Array<Byte>(64, repeat: 0)
    for (i in 0..rem) {
        last[i] = data[fullBlocks * 64 + i]
    }
    last[rem] = 0x80
    if (rem < 56) {
        md5PutLE64(last, 56, bitLen)
        Md5Block(h, last, 0)
    } else {
        Md5Block(h, last, 0)
        let lenBlock = Array<Byte>(64, repeat: 0)
        md5PutLE64(lenBlock, 56, bitLen)
        Md5Block(h, lenBlock, 0)
    }
    let out = Array<Byte>(16, repeat: 0)
    for (i in 0..4) {
        putLE32(out, i * 4, h[i])
    }
    out
}

@OverflowWrapping
func Md5Block(h: Array<UInt32>, p: Array<Byte>, off: Int64): Unit {
    var a = h[0]
    var b = h[1]
    var c = h[2]
    var d = h[3]
    for (i in 0..64) {
        var f = UInt32(0)
        var g = 0
        if (i < 16) {
            f = (b & c) | (!b & d)
            g = i
        } else if (i < 32) {
            f = (d & b) | (!d & c)
            g = (5 * i + 1) % 16
        } else if (i < 48) {
            f = b ^ c ^ d
            g = (3 * i + 5) % 16
        } else {
            f = c ^ (b | !d)
            g = (7 * i) % 16
        }
        let tmp = d
        d = c
        c = b
        let sum = a + f + MD5_K[i] + leU32(p, off + g * 4)
        b = b + rotl32(sum, MD5_S[i])
        a = tmp
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
}

@OverflowWrapping
func rotl32(x: UInt32, n: Int64): UInt32 {
    let m = n & 31
    if (m == 0) {
        return x
    }
    (x << m) | (x >> (32 - m))
}

@OverflowWrapping
func md5PutLE64(out: Array<Byte>, off: Int64, v: UInt64): Unit {
    var t = v
    var i = 0
    while (i < 8) {
        out[off + i] = UInt8(t & 0xFF)
        t = t >> 8
        i += 1
    }
}

// ---------------------------------------------------------------------------
// Digest dispatch + HMAC (RFC 2104)
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// SHA-1 (FIPS 180-4; TOTP secrets sign with HMAC-SHA1)
// ---------------------------------------------------------------------------

let SHA1_IV: Array<UInt32> = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]

@OverflowWrapping
func sha1Block(h: Array<UInt32>, p: Array<Byte>, off: Int64): Unit {
    let w = Array<UInt32>(80, repeat: 0)
    for (i in 0..16) {
        w[i] = beU32(p, off + i * 4)
    }
    for (i in 16..80) {
        w[i] = rotl32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)
    }
    var a = h[0]
    var b = h[1]
    var c = h[2]
    var d = h[3]
    var e = h[4]
    for (i in 0..80) {
        var f = UInt32(0)
        var k = UInt32(0)
        if (i < 20) {
            f = (b & c) | (!b & d)
            k = 0x5A827999
        } else if (i < 40) {
            f = b ^ c ^ d
            k = 0x6ED9EBA1
        } else if (i < 60) {
            f = (b & c) | (b & d) | (c & d)
            k = 0x8F1BBCDC
        } else {
            f = b ^ c ^ d
            k = 0xCA62C1D6
        }
        let temp = rotl32(a, 5) + f + e + k + w[i]
        e = d
        d = c
        c = rotl32(b, 30)
        b = a
        a = temp
    }
    h[0] = h[0] + a
    h[1] = h[1] + b
    h[2] = h[2] + c
    h[3] = h[3] + d
    h[4] = h[4] + e
}

@OverflowWrapping
func sha1Core(data: Array<Byte>): Array<Byte> {
    let h = Array<UInt32>(5, repeat: 0)
    for (i in 0..5) {
        h[i] = SHA1_IV[i]
    }
    let fullBlocks = data.size / 64
    for (bi in 0..fullBlocks) {
        sha1Block(h, data, bi * 64)
    }
    let rem = data.size % 64
    let bitLen = UInt64(data.size) * 8
    let last = Array<Byte>(64, repeat: 0)
    for (i in 0..rem) {
        last[i] = data[fullBlocks * 64 + i]
    }
    last[rem] = 0x80
    if (rem < 56) {
        putBE64(last, 56, bitLen)
        sha1Block(h, last, 0)
    } else {
        sha1Block(h, last, 0)
        let lenBlock = Array<Byte>(64, repeat: 0)
        putBE64(lenBlock, 56, bitLen)
        sha1Block(h, lenBlock, 0)
    }
    let out = Array<Byte>(20, repeat: 0)
    for (i in 0..5) {
        putBE32(out, i * 4, h[i])
    }
    out
}

func DigestBytes(algo: String, data: Array<Byte>): Array<Byte> {
    if (algo == "sha1") {
        return sha1Core(data)
    }
    if (algo == "sha256") {
        return sha256Core(data)
    }
    if (algo == "sha384") {
        return sha512Core(data, 48)
    }
    if (algo == "sha512") {
        return sha512Core(data, 64)
    }
    if (algo == "md5") {
        return md5Core(data)
    }
    if (algo == "keccak" || algo == "keccak256") {
        return Keccak256(data)
    }
    throw NotSupported("crypto: unsupported digest '${algo}'")
}

/** The dynamic `Any` input the exchanges pass: String (UTF-8 bytes) or a byte container. */
func CryptoBytes(x: Any): Array<Byte> {
    if (let Some(s) <- (x as String)) {
        return s.toArray()
    }
    if (let Some(b) <- (x as Array<Byte>)) {
        return b
    }
    if (let Some(l) <- (x as ArrayList<Any>)) {
        let out = Array<Byte>(l.size, repeat: 0)
        for (i in 0..l.size) {
            out[i] = UInt8(ToInt(l[i]) & 0xFF)
        }
        return out
    }
    AnyToStr(x).toArray()
}

/** HMAC over any supported digest (block 128 for the 64-bit SHA-2 words, else 64). */
@OverflowWrapping
func HmacBytes(data: Array<Byte>, key: Array<Byte>, algo: String): Array<Byte> {
    let wide = (algo == "sha384") || (algo == "sha512")
    let blockSize = if (wide) { 128 } else { 64 }
    var k = key
    if (k.size > blockSize) {
        k = DigestBytes(algo, k)
    }
    let innerInput = Array<Byte>(blockSize + data.size, repeat: 0)
    let outerInput = Array<Byte>(blockSize, repeat: 0)
    for (i in 0..blockSize) {
        let ki = if (i < k.size) { k[i] } else { b'\0' }
        innerInput[i] = ki ^ 0x36
        outerInput[i] = ki ^ 0x5c
    }
    for (i in 0..data.size) {
        innerInput[blockSize + i] = data[i]
    }
    let innerHash = DigestBytes(algo, innerInput)
    let outerFull = Array<Byte>(blockSize + innerHash.size, repeat: 0)
    for (i in 0..blockSize) {
        outerFull[i] = outerInput[i]
    }
    for (i in 0..innerHash.size) {
        outerFull[blockSize + i] = innerHash[i]
    }
    DigestBytes(algo, outerFull)
}

/** `sha256(x)` and friends as the generated code calls them (Any in, Any out). */
public func sha256(data: Any): Any {
    DigestBytes("sha256", CryptoBytes(data))
}

public func sha384(data: Any): Any {
    DigestBytes("sha384", CryptoBytes(data))
}

public func sha512(data: Any): Any {
    DigestBytes("sha512", CryptoBytes(data))
}

public func md5(data: Any): Any {
    DigestBytes("md5", CryptoBytes(data))
}

// ---------------------------------------------------------------------------
// Renderings
// ---------------------------------------------------------------------------

/** Lowercase hex of a byte string. */
public func BytesToHex(b: Array<Byte>): String {
    let hexChars = "0123456789abcdef".toArray()
    let out = ArrayList<Byte>(b.size * 2)
    for (i in 0..b.size) {
        out.add(hexChars[Int64(b[i] >> 4)])
        out.add(hexChars[Int64(b[i] & 0xF)])
    }
    String.fromUtf8(out.toArray())
}

/** Hex string (even length) to bytes; an odd tail is ignored. */
public func HexToBytes(s: String): Array<Byte> {
    let n = s.size / 2
    let out = Array<Byte>(n, repeat: 0)
    for (i in 0..n) {
        out[i] = UInt8(HexNibble(s[2 * i]) * 16 + HexNibble(s[2 * i + 1]))
    }
    out
}

func HexNibble(c: Byte): Int64 {
    if (c >= b'0' && c <= b'9') { return Int64(c - b'0') }
    if (c >= b'a' && c <= b'f') { return Int64(c - b'a') + 10 }
    if (c >= b'A' && c <= b'F') { return Int64(c - b'A') + 10 }
    throw Exception("crypto: invalid hex char")
}

/** Standard base64 decode (padding optional); throws on invalid characters. */
public func Base64Decode(s: String): Array<Byte> {
    let out = ArrayList<Byte>()
    let bytes = s.toArray()
    var buffer: Int64 = 0
    var bits = 0
    for (i in 0..bytes.size) {
        let c = bytes[i]
        if (c == b'=' || c == b' ' || c == b'\n' || c == b'\r' || c == b'\t') { continue }
        var v: Int64 = -1
        if (c >= b'A' && c <= b'Z') { v = Int64(c - b'A') }
        else if (c >= b'a' && c <= b'z') { v = Int64(c - b'a') + 26 }
        else if (c >= b'0' && c <= b'9') { v = Int64(c - b'0') + 52 }
        else if (c == b'+') { v = 62 }
        else if (c == b'/') { v = 63 }
        else { throw Exception("base64: invalid character") }
        buffer = (buffer << 6) | v
        bits += 6
        if (bits >= 8) {
            bits -= 8
            out.add(UInt8((buffer >> bits) & 0xFF))
            buffer = buffer & ((Int64(1) << bits) - 1)
        }
    }
    out.toArray()
}
/** RFC 4648 base32 decode (A-Z2-7, padding optional); used by TOTP secrets. */
public func Base32Decode(s: String): Array<Byte> {
    let out = ArrayList<Byte>()
    let bytes = s.toArray()
    var buffer: Int64 = 0
    var bits = 0
    for (i in 0..bytes.size) {
        let c = bytes[i]
        if (c == b'=' || c == b' ' || c == b'\n' || c == b'\r' || c == b'\t') { continue }
        var v: Int64 = -1
        if (c >= b'A' && c <= b'Z') { v = Int64(c - b'A') }
        else if (c >= b'a' && c <= b'z') { v = Int64(c - b'a') }
        else if (c >= b'2' && c <= b'7') { v = Int64(c - b'2') + 26 }
        else { throw Exception("base32: invalid character") }
        buffer = (buffer << 5) | v
        bits += 5
        if (bits >= 8) {
            bits -= 8
            out.add(UInt8((buffer >> bits) & 0xFF))
            buffer = buffer & ((Int64(1) << bits) - 1)
        }
    }
    out.toArray()
}

/** Standard base64 encode with `=` padding. */
public func Base64Encode(b: Array<Byte>): String {
    let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".toArray()
    let out = ArrayList<Byte>()
    var i = 0
    while (i + 2 < b.size) {
        let n = (Int64(b[i]) << 16) | (Int64(b[i + 1]) << 8) | Int64(b[i + 2])
        out.add(alphabet[(n >> 18) & 0x3F])
        out.add(alphabet[(n >> 12) & 0x3F])
        out.add(alphabet[(n >> 6) & 0x3F])
        out.add(alphabet[n & 0x3F])
        i += 3
    }
    let rem = b.size - i
    if (rem == 1) {
        let n = Int64(b[i]) << 16
        out.add(alphabet[(n >> 18) & 0x3F])
        out.add(alphabet[(n >> 12) & 0x3F])
        out.add(b'=')
        out.add(b'=')
    } else if (rem == 2) {
        let n = (Int64(b[i]) << 16) | (Int64(b[i + 1]) << 8)
        out.add(alphabet[(n >> 18) & 0x3F])
        out.add(alphabet[(n >> 12) & 0x3F])
        out.add(alphabet[(n >> 6) & 0x3F])
        out.add(b'=')
    }
    String.fromUtf8(out.toArray())
}

// ---------------------------------------------------------------------------
// Keccak-256 (Ethereum flavour: pad 0x01 .. 0x80 rather than SHA3's 0x06)
// ---------------------------------------------------------------------------

let KECCAK_RC: Array<UInt64> = [
    0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000,
    0x000000000000808B, 0x0000000080000001, 0x8000000080008081, 0x8000000000008009,
    0x000000000000008A, 0x0000000000000088, 0x0000000080008009, 0x000000008000000A,
    0x000000008000808B, 0x800000000000008B, 0x8000000000008089, 0x8000000000008003,
    0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
    0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]

/** Rotation offsets r[x][y] of the rho step, lane index = x + 5 * y (listed by y rows). */
let KECCAK_ROT: Array<Int64> = [
    0, 1, 62, 28, 27,
    36, 44, 6, 55, 20,
    3, 10, 43, 25, 39,
    41, 45, 15, 21, 8,
    18, 2, 61, 56, 14]

func keccakRotl64(v: UInt64, n: Int64): UInt64 {
    let m = n & 63
    if (m == 0) { return v }
    (v << m) | (v >> (64 - m))
}

func keccakXorLanes(state: Array<UInt64>, data: Array<Byte>, offset: Int64, lanes: Int64): Unit {
    for (i in 0..lanes) {
        var lane: UInt64 = 0
        for (j in 0..8) {
            lane = lane | (UInt64(Int64(data[offset + i * 8 + j])) << (j * 8))
        }
        state[i] = state[i] ^ lane
    }
}

func keccakF1600(state: Array<UInt64>): Unit {
    let c = Array<UInt64>(5, repeat: 0)
    let d = Array<UInt64>(5, repeat: 0)
    let b = Array<UInt64>(25, repeat: 0)
    for (round in 0..24) {
        for (x in 0..5) {
            c[x] = state[x] ^ state[x + 5] ^ state[x + 10] ^ state[x + 15] ^ state[x + 20]
        }
        for (x in 0..5) {
            d[x] = c[(x + 4) % 5] ^ keccakRotl64(c[(x + 1) % 5], 1)
        }
        for (x in 0..5) {
            for (y in 0..5) {
                let idx = x + 5 * y
                state[idx] = state[idx] ^ d[x]
            }
        }
        for (x in 0..5) {
            for (y in 0..5) {
                let idx = x + 5 * y
                let nx = y
                let ny = (2 * x + 3 * y) % 5
                b[nx + 5 * ny] = keccakRotl64(state[idx], KECCAK_ROT[idx])
            }
        }
        for (x in 0..5) {
            for (y in 0..5) {
                state[x + 5 * y] = b[x + 5 * y] ^ ((!b[((x + 1) % 5) + 5 * y]) & b[((x + 2) % 5) + 5 * y])
            }
        }
        state[0] = state[0] ^ KECCAK_RC[round]
    }
}

public func Keccak256(data: Array<Byte>): Array<Byte> {
    let rate = 136
    let state = Array<UInt64>(25, repeat: 0)
    var offset = 0
    while (offset + rate <= data.size) {
        keccakXorLanes(state, data, offset, 17)
        keccakF1600(state)
        offset += rate
    }
    let block = Array<Byte>(rate, repeat: 0)
    let remaining = data.size - offset
    for (i in 0..remaining) {
        block[i] = data[offset + i]
    }
    block[remaining] = block[remaining] ^ 0x01
    block[rate - 1] = block[rate - 1] ^ 0x80
    keccakXorLanes(state, block, 0, 17)
    keccakF1600(state)
    let out = Array<Byte>(32, repeat: 0)
    for (i in 0..32) {
        let lane = state[i / 8]
        let shift = (i % 8) * 8
        out[i] = UInt8(Int64((lane >> shift) & 0xFF))
    }
    out
}

// ---------------------------------------------------------------------------
// secp256k1 ECDSA (RFC 6979 deterministic nonce, low-S, noble-compatible)
// ---------------------------------------------------------------------------

let SECP_ZERO: BigInt = BigInt.parse("0", radix: 10)
let SECP_ONE: BigInt = BigInt.parse("1", radix: 10)
let SECP_TWO: BigInt = BigInt.parse("2", radix: 10)
let SECP_THREE: BigInt = BigInt.parse("3", radix: 10)
let SECP_FOUR: BigInt = BigInt.parse("4", radix: 10)
let SECP_EIGHT: BigInt = BigInt.parse("8", radix: 10)
let SECP_P: BigInt = BigInt.parse("FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC2F", radix: 16)
let SECP_N: BigInt = BigInt.parse("FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141", radix: 16)
let SECP_HALF_N: BigInt = SECP_N >> 1
let SECP_GX: BigInt = BigInt.parse("79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798", radix: 16)
let SECP_GY: BigInt = BigInt.parse("483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8", radix: 16)

func secpMod(a: BigInt, m: BigInt): BigInt {
    var r = a % m
    if (r < SECP_ZERO) {
        r = r + m
    }
    r
}

func secpModP(a: BigInt): BigInt {
    secpMod(a, SECP_P)
}

func secpModN(a: BigInt): BigInt {
    secpMod(a, SECP_N)
}

func secpInvP(a: BigInt): BigInt {
    secpModP(a).modPow(SECP_P - SECP_TWO, m: SECP_P)
}

func secpInvN(a: BigInt): BigInt {
    secpModN(a).modPow(SECP_N - SECP_TWO, m: SECP_N)
}

class SecpPoint {
    var x: BigInt = SECP_ZERO
    var y: BigInt = SECP_ZERO
    var z: BigInt = SECP_ONE
    var inf: Bool = true

    init(x: BigInt, y: BigInt, z: BigInt, inf: Bool) {
        this.x = x
        this.y = y
        this.z = z
        this.inf = inf
    }
}

func secpInfPoint(): SecpPoint {
    SecpPoint(SECP_ZERO, SECP_ZERO, SECP_ONE, true)
}

func secpDouble(p: SecpPoint): SecpPoint {
    if (p.inf || secpModP(p.y) == SECP_ZERO) {
        return secpInfPoint()
    }
    let y2 = secpModP(p.y * p.y)
    let s = secpModP(SECP_FOUR * p.x * y2)
    let m = secpModP(SECP_THREE * p.x * p.x)
    let x3 = secpModP(m * m - SECP_TWO * s)
    let y4 = secpModP(y2 * y2)
    let y3 = secpModP(m * (s - x3) - SECP_EIGHT * y4)
    let z3 = secpModP(SECP_TWO * p.y * p.z)
    SecpPoint(x3, y3, z3, false)
}

func secpAdd(p: SecpPoint, q: SecpPoint): SecpPoint {
    if (p.inf) { return q }
    if (q.inf) { return p }
    let z1z1 = secpModP(p.z * p.z)
    let z2z2 = secpModP(q.z * q.z)
    let u1 = secpModP(p.x * z2z2)
    let u2 = secpModP(q.x * z1z1)
    let s1 = secpModP(p.y * q.z * z2z2)
    let s2 = secpModP(q.y * p.z * z1z1)
    if (u1 == u2) {
        if (s1 != s2) {
            return secpInfPoint()
        }
        return secpDouble(p)
    }
    let h = secpModP(u2 - u1)
    let r = secpModP(s2 - s1)
    let h2 = secpModP(h * h)
    let h3 = secpModP(h2 * h)
    let u1h2 = secpModP(u1 * h2)
    let x3 = secpModP(r * r - h3 - SECP_TWO * u1h2)
    let y3 = secpModP(r * (u1h2 - x3) - s1 * h3)
    let z3 = secpModP(h * p.z * q.z)
    SecpPoint(x3, y3, z3, false)
}

func secpMul(k: BigInt, px: BigInt, py: BigInt): SecpPoint {
    var result = secpInfPoint()
    var addend = SecpPoint(px, py, SECP_ONE, false)
    var kk = k
    while (kk > SECP_ZERO) {
        if ((kk & SECP_ONE) == SECP_ONE) {
            result = secpAdd(result, addend)
        }
        addend = secpDouble(addend)
        kk = kk >> 1
    }
    result
}

func secpToAffine(p: SecpPoint): (BigInt, BigInt, Bool) {
    if (p.inf) {
        return (SECP_ZERO, SECP_ZERO, true)
    }
    let zinv = secpInvP(p.z)
    let zinv2 = secpModP(zinv * zinv)
    let zinv3 = secpModP(zinv2 * zinv)
    let x = secpModP(p.x * zinv2)
    let y = secpModP(p.y * zinv3)
    return (x, y, false)
}

func secpBigToBytes32(x: BigInt): Array<Byte> {
    let out = Array<Byte>(32, repeat: 0)
    let raw = x.toBytes()
    var n = raw.size
    if (n > 32) { n = 32 }
    for (i in 0..n) {
        out[32 - n + i] = raw[raw.size - n + i]
    }
    out
}

func secpBytesConcat(a: Array<Byte>, b: Array<Byte>): Array<Byte> {
    let out = Array<Byte>(a.size + b.size, repeat: 0)
    for (i in 0..a.size) {
        out[i] = a[i]
    }
    for (i in 0..b.size) {
        out[a.size + i] = b[i]
    }
    out
}

func secpHmacSha256(key: Array<Byte>, data: Array<Byte>): Array<Byte> {
    HmacBytes(data, key, "sha256")
}

func secpInputBytes(x: Any): Array<Byte> {
    if (let Some(b) <- (x as Array<Byte>)) {
        return b
    }
    if (let Some(s) <- (x as String)) {
        var h = s
        if (h.startsWith("0x") || h.startsWith("0X")) {
            h = h[2..h.size]
        }
        if (h.size % 2 == 1) {
            h = "0" + h
        }
        return HexToBytes(h)
    }
    throw Exception("secp256k1: invalid hex input")
}

/**
 * Big-endian unsigned value of `b`. Cangjie's `BigInt(bytes)` reads two's complement (a high
 * bit set makes it negative), so prefix a zero byte to keep every byte string non-negative.
 */
public func BigIntFromBytesUnsigned(b: Array<Byte>): BigInt {
    let prefixed = Array<Byte>(b.size + 1, repeat: 0)
    for (i in 0..b.size) {
        prefixed[i + 1] = b[i]
    }
    BigInt(prefixed)
}

func secpBits2Int(bytes: Array<Byte>): BigInt {
    var num = BigIntFromBytesUnsigned(bytes)
    let delta = bytes.size * 8 - 256
    if (delta > 0) {
        num = num >> delta
    }
    num
}

func secpSignOnce(d: BigInt, h1int: BigInt, extraEntropy: ?Array<Byte>): (BigInt, BigInt, Int64) {
    var seed = secpBytesConcat(secpBigToBytes32(d), secpBigToBytes32(h1int))
    if (let Some(extra) <- extraEntropy) {
        seed = secpBytesConcat(seed, extra)
    }
    var v = Array<Byte>(32, repeat: 1)
    var k = Array<Byte>(32, repeat: 0)
    let zeroByte = Array<Byte>(1, repeat: 0)
    let oneByte = Array<Byte>(1, repeat: 1)
    k = secpHmacSha256(k, secpBytesConcat(secpBytesConcat(v, zeroByte), seed))
    v = secpHmacSha256(k, v)
    k = secpHmacSha256(k, secpBytesConcat(secpBytesConcat(v, oneByte), seed))
    v = secpHmacSha256(k, v)
    while (true) {
        v = secpHmacSha256(k, v)
        let candidate = BigIntFromBytesUnsigned(v)
        if (candidate > SECP_ZERO && candidate < SECP_N) {
            let q = secpMul(candidate, SECP_GX, SECP_GY)
            let (qx, qy, qinf) = secpToAffine(q)
            if (!qinf) {
                let r = secpModN(qx)
                if (r != SECP_ZERO) {
                    let kInv = secpInvN(candidate)
                    var s = secpModN(kInv * secpModN(h1int + r * d))
                    if (s != SECP_ZERO) {
                        var rec: Int64 = 0
                        if (qx != r) { rec = 2 }
                        if ((qy & SECP_ONE) == SECP_ONE) { rec = rec | 1 }
                        if (s > SECP_HALF_N) {
                            s = SECP_N - s
                            rec = rec ^ 1
                        }
                        return (r, s, rec)
                    }
                }
            }
        }
        k = secpHmacSha256(k, secpBytesConcat(v, zeroByte))
        v = secpHmacSha256(k, v)
    }
    throw Exception("secp256k1: signing failed")
}

func secpNumberToBytesLE(n: Int64, length: Int64): Array<Byte> {
    let out = Array<Byte>(length, repeat: 0)
    var value = n
    var i: Int64 = 0
    while (i < length && value > 0) {
        out[i] = UInt8(value & 0xFF)
        value = value >> 8
        i += 1
    }
    out
}

/** RFC 6979 deterministic secp256k1 signature: { r, s (hex), v (recovery id) }. */
public func Secp256k1Sign(request: Any, secret: Any, fixedLength: Bool): Dict {
    let msgBytes = secpInputBytes(request)
    let secretBytes = secpInputBytes(secret)
    let d = BigIntFromBytesUnsigned(secretBytes)
    if (!(d > SECP_ZERO && d < SECP_N)) {
        throw Exception("secp256k1: invalid private key")
    }
    let h1int = secpModN(secpBits2Int(msgBytes))
    var sig = secpSignOnce(d, h1int, None)
    var r = sig[0]
    var s = sig[1]
    var rec = sig[2]
    let minSize = (SECP_ONE << 248) - SECP_ONE
    var counter: Int64 = 0
    while (fixedLength && (r > SECP_HALF_N || r <= minSize || s <= minSize)) {
        let extra = secpNumberToBytesLE(counter, 32)
        let again = secpSignOnce(d, h1int, Some(extra))
        r = again[0]
        s = again[1]
        rec = again[2]
        counter += 1
    }
    Dict([("r", r.toString(radix: 16).toAsciiLower()), ("s", s.toString(radix: 16).toAsciiLower()), ("v", rec)])
}

/** The last 20 bytes of keccak256(uncompressed pubkey x || y) as a lowercase 0x address. */
public func EthAddressFromPrivateKey(privateKey: Array<Byte>): String {
    let d = BigIntFromBytesUnsigned(privateKey)
    if (!(d > SECP_ZERO && d < SECP_N)) {
        throw Exception("secp256k1: invalid private key")
    }
    let q = secpMul(d, SECP_GX, SECP_GY)
    let (qx, qy, qinf) = secpToAffine(q)
    if (qinf) {
        throw Exception("secp256k1: invalid private key")
    }
    let pubKey = secpBytesConcat(secpBigToBytes32(qx), secpBigToBytes32(qy))
    let h = Keccak256(pubKey)
    let addr = ArrayList<Byte>()
    for (i in 12..32) {
        addr.add(h[i])
    }
    "0x" + BytesToHex(addr.toArray())
}

/** SEC1 compressed secp256k1 public key (0x02/0x03 || 32-byte X) from a private key. */
public func Secp256k1PublicKeyCompressed(privateKey: Any): Array<Byte> {
    let keyBytes: Array<Byte>
    if (let Some(b) <- (privateKey as Array<Byte>)) {
        keyBytes = b
    } else if (let Some(s) <- (privateKey as String)) {
        var h = s
        if (h.startsWith("0x") || h.startsWith("0X")) {
            h = h[2..h.size]
        }
        if (h.size % 2 == 1) {
            h = "0" + h
        }
        keyBytes = HexToBytes(h)
    } else {
        throw Exception("secp256k1: invalid private key")
    }
    let d = BigIntFromBytesUnsigned(keyBytes)
    if (!(d > SECP_ZERO && d < SECP_N)) {
        throw Exception("secp256k1: invalid private key")
    }
    let q = secpMul(d, SECP_GX, SECP_GY)
    let (qx, qy, qinf) = secpToAffine(q)
    if (qinf) {
        throw Exception("secp256k1: invalid private key")
    }
    let out = Array<Byte>(33, repeat: 0)
    if ((qy & SECP_ONE) == SECP_ONE) {
        out[0] = 0x03
    } else {
        out[0] = 0x02
    }
    let xb = secpBigToBytes32(qx)
    for (i in 0..32) {
        out[1 + i] = xb[i]
    }
    out
}
