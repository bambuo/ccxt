// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// NIST P-256 (secp256r1 / prime256v1) ECDSA for ES256 JWTs: Jacobian point arithmetic over
// BigInt + RFC 6979 deterministic nonces with SHA-256, low-S, matching @noble/curves p256.

package ccxt

import std.collection.*
import std.math.numeric.BigInt

let P256_P: BigInt = BigInt.parse("FFFFFFFF00000001000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFF", radix: 16)
let P256_A: BigInt = BigInt.parse("FFFFFFFF00000001000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFC", radix: 16)
let P256_N: BigInt = BigInt.parse("FFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551", radix: 16)
let P256_HALF_N: BigInt = P256_N >> 1
let P256_GX: BigInt = BigInt.parse("6B17D1F2E12C4247F8BCE6E563A440F277037D812DEB33A0F4A13945D898C296", radix: 16)
let P256_GY: BigInt = BigInt.parse("4FE342E2FE1A7F9B8EE7EB4A7C0F9E162BCE33576B315ECECBB6406837BF51F5", radix: 16)

func p256Mod(a: BigInt, m: BigInt): BigInt {
    var r = a % m
    if (r < SECP_ZERO) {
        r = r + m
    }
    r
}

func p256ModP(a: BigInt): BigInt {
    p256Mod(a, P256_P)
}

func p256ModN(a: BigInt): BigInt {
    p256Mod(a, P256_N)
}

func p256InvP(a: BigInt): BigInt {
    p256ModP(a).modPow(P256_P - SECP_TWO, m: P256_P)
}

func p256InvN(a: BigInt): BigInt {
    p256ModN(a).modPow(P256_N - SECP_TWO, m: P256_N)
}

class P256Point {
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

func p256InfPoint(): P256Point {
    P256Point(SECP_ZERO, SECP_ZERO, SECP_ONE, true)
}

func p256Double(p: P256Point): P256Point {
    if (p.inf || p256ModP(p.y) == SECP_ZERO) {
        return p256InfPoint()
    }
    let y2 = p256ModP(p.y * p.y)
    let z2 = p256ModP(p.z * p.z)
    let z4 = p256ModP(z2 * z2)
    // M = 3*X^2 + a*Z^4 (a = -3 for P-256)
    let m = p256ModP(SECP_THREE * p.x * p.x + P256_A * z4)
    let s = p256ModP(SECP_FOUR * p.x * y2)
    let x3 = p256ModP(m * m - SECP_TWO * s)
    let y4 = p256ModP(y2 * y2)
    let y3 = p256ModP(m * (s - x3) - SECP_EIGHT * y4)
    let z3 = p256ModP(SECP_TWO * p.y * p.z)
    P256Point(x3, y3, z3, false)
}

func p256Add(p: P256Point, q: P256Point): P256Point {
    if (p.inf) { return q }
    if (q.inf) { return p }
    let z1z1 = p256ModP(p.z * p.z)
    let z2z2 = p256ModP(q.z * q.z)
    let u1 = p256ModP(p.x * z2z2)
    let u2 = p256ModP(q.x * z1z1)
    let s1 = p256ModP(p.y * q.z * z2z2)
    let s2 = p256ModP(q.y * p.z * z1z1)
    if (u1 == u2) {
        if (s1 != s2) {
            return p256InfPoint()
        }
        return p256Double(p)
    }
    let h = p256ModP(u2 - u1)
    let r = p256ModP(s2 - s1)
    let h2 = p256ModP(h * h)
    let h3 = p256ModP(h2 * h)
    let u1h2 = p256ModP(u1 * h2)
    let x3 = p256ModP(r * r - h3 - SECP_TWO * u1h2)
    let y3 = p256ModP(r * (u1h2 - x3) - s1 * h3)
    let z3 = p256ModP(h * p.z * q.z)
    P256Point(x3, y3, z3, false)
}

func p256Mul(k: BigInt, px: BigInt, py: BigInt): P256Point {
    var result = p256InfPoint()
    var addend = P256Point(px, py, SECP_ONE, false)
    var kk = k
    while (kk > SECP_ZERO) {
        if ((kk & SECP_ONE) == SECP_ONE) {
            result = p256Add(result, addend)
        }
        addend = p256Double(addend)
        kk = kk >> 1
    }
    result
}

func p256ToAffine(p: P256Point): (BigInt, BigInt, Bool) {
    if (p.inf) {
        return (SECP_ZERO, SECP_ZERO, true)
    }
    let zinv = p256InvP(p.z)
    let zinv2 = p256ModP(zinv * zinv)
    let zinv3 = p256ModP(zinv2 * zinv)
    let x = p256ModP(p.x * zinv2)
    let y = p256ModP(p.y * zinv3)
    return (x, y, false)
}

func p256Bits2Int(bytes: Array<Byte>): BigInt {
    var num = BigIntFromBytesUnsigned(bytes)
    let delta = bytes.size * 8 - 256
    if (delta > 0) {
        num = num >> delta
    }
    num
}

func p256HmacSha256(key: Array<Byte>, data: Array<Byte>): Array<Byte> {
    HmacBytes(data, key, "sha256")
}

func p256SignOnce(d: BigInt, h1int: BigInt, extraEntropy: ?Array<Byte>): (BigInt, BigInt, Int64) {
    var seed = secpBytesConcat(secpBigToBytes32(d), secpBigToBytes32(h1int))
    if (let Some(extra) <- extraEntropy) {
        seed = secpBytesConcat(seed, extra)
    }
    var v = Array<Byte>(32, repeat: 1)
    var k = Array<Byte>(32, repeat: 0)
    let zeroByte = Array<Byte>(1, repeat: 0)
    let oneByte = Array<Byte>(1, repeat: 1)
    k = p256HmacSha256(k, secpBytesConcat(secpBytesConcat(v, zeroByte), seed))
    v = p256HmacSha256(k, v)
    k = p256HmacSha256(k, secpBytesConcat(secpBytesConcat(v, oneByte), seed))
    v = p256HmacSha256(k, v)
    while (true) {
        v = p256HmacSha256(k, v)
        let candidate = BigIntFromBytesUnsigned(v)
        if (candidate > SECP_ZERO && candidate < P256_N) {
            let q = p256Mul(candidate, P256_GX, P256_GY)
            let (qx, qy, qinf) = p256ToAffine(q)
            if (!qinf) {
                let r = p256ModN(qx)
                if (r != SECP_ZERO) {
                    let kInv = p256InvN(candidate)
                    var s = p256ModN(kInv * p256ModN(h1int + r * d))
                    if (s != SECP_ZERO) {
                        var rec: Int64 = 0
                        if (qx != r) { rec = 2 }
                        if ((qy & SECP_ONE) == SECP_ONE) { rec = rec | 1 }
                        if (s > P256_HALF_N) {
                            s = P256_N - s
                            rec = rec ^ 1
                        }
                        return (r, s, rec)
                    }
                }
            }
        }
        k = p256HmacSha256(k, secpBytesConcat(v, zeroByte))
        v = p256HmacSha256(k, v)
    }
    throw Exception("p256: signing failed")
}

/** RFC 6979 deterministic P-256 signature: { r, s (lowercase hex), v (recovery id) }. */
public func P256Sign(request: Any, secret: Any, fixedLength: Bool): Dict {
    let (curveName, keyBytes) = PemEcPrivateKeyInfo(secret)
    if (curveName.size > 0 && curveName != "p256") {
        throw Exception("p256: secret key is on curve '${curveName}'")
    }
    if (keyBytes.size != 32) {
        throw Exception("p256: expected a 32-byte private key")
    }
    let d = BigIntFromBytesUnsigned(keyBytes)
    if (!(d > SECP_ZERO && d < P256_N)) {
        throw Exception("p256: invalid private key")
    }
    let msgBytes = secpInputBytes(request)
    let h1int = p256ModN(p256Bits2Int(msgBytes))
    var sig = p256SignOnce(d, h1int, None)
    var r = sig[0]
    var s = sig[1]
    var rec = sig[2]
    let minSize = (SECP_ONE << 248) - SECP_ONE
    var counter: Int64 = 0
    while (fixedLength && (r > P256_HALF_N || r <= minSize || s <= minSize)) {
        let extra = secpNumberToBytesLE(counter, 32)
        let again = p256SignOnce(d, h1int, Some(extra))
        r = again[0]
        s = again[1]
        rec = again[2]
        counter += 1
    }
    Dict([("r", r.toString(radix: 16).toAsciiLower()), ("s", s.toString(radix: 16).toAsciiLower()), ("v", rec)])
}
