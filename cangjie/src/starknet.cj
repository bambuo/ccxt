// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Starknet helpers: Pedersen hash, Poseidon hash, Stark curve ECDSA (RFC 6979 + SHA-256),
// Stark key derivation, SNIP-12 rev-0 message hashing and contract-address helpers, ported
// from @scure/starknet and ts/src/base/functions/starknet.ts.

package ccxt

import std.collection.*
import std.math.numeric.BigInt

let STARK_P: BigInt = BigInt.parse("800000000000011000000000000000000000000000000000000000000000001", radix: 16)
let STARK_N: BigInt = BigInt.parse("3618502788666131213697322783095070105526743751716087489154079457884512865583", radix: 10)
let STARK_A: BigInt = SECP_ONE
let STARK_B: BigInt = BigInt.parse("3141592653589793238462643383279502884197169399375105820974944592307816406665", radix: 10)
let STARK_GX: BigInt = BigInt.parse("874739451078007766457464989774322083649278607533249481151382481072868806602", radix: 10)
let STARK_GY: BigInt = BigInt.parse("152666792071518830868575557812948353041420400780739481342941381225525861407", radix: 10)
let STARK_FP: BigInt = BigInt.parse("3618502788666131213697322783095070105623107215331596699973092056135872020481", radix: 10)
let STARK_MAX_VALUE: BigInt = SECP_ONE << 251
let STARK_ADDR_BOUND: BigInt = (SECP_ONE << 251) - BigInt.parse("256", radix: 10)
let STARK_MASK_250: BigInt = (SECP_ONE << 250) - SECP_ONE

func starkMod(a: BigInt, m: BigInt): BigInt {
    var r = a % m
    if (r < SECP_ZERO) {
        r = r + m
    }
    r
}

func starkModP(a: BigInt): BigInt {
    starkMod(a, STARK_P)
}

func starkModN(a: BigInt): BigInt {
    starkMod(a, STARK_N)
}

func starkInvP(a: BigInt): BigInt {
    starkModP(a).modPow(STARK_P - SECP_TWO, m: STARK_P)
}

func starkInvN(a: BigInt): BigInt {
    starkModN(a).modPow(STARK_N - SECP_TWO, m: STARK_N)
}

func starkSmallHex(n: Int64): String {
    if (n == 0) { return "0" }
    let chars = "0123456789abcdef"
    var v = n
    var negative = false
    if (v < 0) {
        negative = true
        v = -v
    }
    var out = ""
    while (v > 0) {
        let d = v % 16
        out = chars[d..(d + 1)] + out
        v = v / 16
    }
    if (negative) {
        out = "-" + out
    }
    out
}

func starkHexUnpadded(x: BigInt): String {
    x.toString(radix: 16).toAsciiLower()
}

func starkHex0x(x: BigInt): String {
    "0x" + starkHexUnpadded(x)
}

// ---------------------------------------------------------------------------
// Stark curve point arithmetic (Jacobian coordinates, a = 1)
// ---------------------------------------------------------------------------

class StarkPoint {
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

func starkInfPoint(): StarkPoint {
    StarkPoint(SECP_ZERO, SECP_ZERO, SECP_ONE, true)
}

func starkPointDouble(p: StarkPoint): StarkPoint {
    if (p.inf || starkModP(p.y) == SECP_ZERO) {
        return starkInfPoint()
    }
    let y2 = starkModP(p.y * p.y)
    let z2 = starkModP(p.z * p.z)
    let z4 = starkModP(z2 * z2)
    let m = starkModP(SECP_THREE * p.x * p.x + STARK_A * z4)
    let s = starkModP(SECP_FOUR * p.x * y2)
    let x3 = starkModP(m * m - SECP_TWO * s)
    let y4 = starkModP(y2 * y2)
    let y3 = starkModP(m * (s - x3) - SECP_EIGHT * y4)
    let z3 = starkModP(SECP_TWO * p.y * p.z)
    StarkPoint(x3, y3, z3, false)
}

func starkPointAdd(p: StarkPoint, q: StarkPoint): StarkPoint {
    if (p.inf) { return q }
    if (q.inf) { return p }
    let z1z1 = starkModP(p.z * p.z)
    let z2z2 = starkModP(q.z * q.z)
    let u1 = starkModP(p.x * z2z2)
    let u2 = starkModP(q.x * z1z1)
    let s1 = starkModP(p.y * q.z * z2z2)
    let s2 = starkModP(q.y * p.z * z1z1)
    if (u1 == u2) {
        if (s1 != s2) {
            return starkInfPoint()
        }
        return starkPointDouble(p)
    }
    let h = starkModP(u2 - u1)
    let r = starkModP(s2 - s1)
    let h2 = starkModP(h * h)
    let h3 = starkModP(h2 * h)
    let u1h2 = starkModP(u1 * h2)
    let x3 = starkModP(r * r - h3 - SECP_TWO * u1h2)
    let y3 = starkModP(r * (u1h2 - x3) - s1 * h3)
    let z3 = starkModP(h * p.z * q.z)
    StarkPoint(x3, y3, z3, false)
}

func starkPointMul(k: BigInt, px: BigInt, py: BigInt): StarkPoint {
    var result = starkInfPoint()
    var addend = StarkPoint(px, py, SECP_ONE, false)
    var kk = k
    while (kk > SECP_ZERO) {
        if ((kk & SECP_ONE) == SECP_ONE) {
            result = starkPointAdd(result, addend)
        }
        addend = starkPointDouble(addend)
        kk = kk >> 1
    }
    result
}

func starkToAffine(p: StarkPoint): (BigInt, BigInt, Bool) {
    if (p.inf) {
        return (SECP_ZERO, SECP_ZERO, true)
    }
    let zinv = starkInvP(p.z)
    let zinv2 = starkModP(zinv * zinv)
    let zinv3 = starkModP(zinv2 * zinv)
    let x = starkModP(p.x * zinv2)
    let y = starkModP(p.y * zinv3)
    return (x, y, false)
}

// ---------------------------------------------------------------------------
// Pedersen hash
// ---------------------------------------------------------------------------

let STARK_PED_P0X: BigInt = BigInt.parse("2089986280348253421170679821480865132823066470938446095505822317253594081284", radix: 10)
let STARK_PED_P0Y: BigInt = BigInt.parse("1713931329540660377023406109199410414810705867260802078187082345529207694986", radix: 10)
let STARK_PED_P1X: BigInt = BigInt.parse("996781205833008774514500082376783249102396023663454813447423147977397232763", radix: 10)
let STARK_PED_P1Y: BigInt = BigInt.parse("1668503676786377725805489344771023921079126552019160156920634619255970485781", radix: 10)
let STARK_PED_P2X: BigInt = BigInt.parse("2251563274489750535117886426533222435294046428347329203627021249169616184184", radix: 10)
let STARK_PED_P2Y: BigInt = BigInt.parse("1798716007562728905295480679789526322175868328062420237419143593021674992973", radix: 10)
let STARK_PED_P3X: BigInt = BigInt.parse("2138414695194151160943305727036575959195309218611738193261179310511854807447", radix: 10)
let STARK_PED_P3Y: BigInt = BigInt.parse("113410276730064486255102093846540133784865286929052426931474106396135072156", radix: 10)
let STARK_PED_P4X: BigInt = BigInt.parse("2379962749567351885752724891227938183011949129833673362440656643086021394946", radix: 10)
let STARK_PED_P4Y: BigInt = BigInt.parse("776496453633298175483985398648758586525933812536653089401905292063708816422", radix: 10)

var starkPedersenCache: ?(ArrayList<StarkPoint>, ArrayList<StarkPoint>) = None

func starkPedersenPrecompute(p1x: BigInt, p1y: BigInt, p2x: BigInt, p2y: BigInt): ArrayList<StarkPoint> {
    let out = ArrayList<StarkPoint>()
    var p = StarkPoint(p1x, p1y, SECP_ONE, false)
    var i: Int64 = 0
    while (i < 248) {
        out.add(p)
        p = starkPointDouble(p)
        i += 1
    }
    p = StarkPoint(p2x, p2y, SECP_ONE, false)
    i = 0
    while (i < 4) {
        out.add(p)
        p = starkPointDouble(p)
        i += 1
    }
    out
}

func starkPedersenTables(): (ArrayList<StarkPoint>, ArrayList<StarkPoint>) {
    if (let Some(cached) <- starkPedersenCache) {
        return cached
    }
    let t1 = starkPedersenPrecompute(STARK_PED_P1X, STARK_PED_P1Y, STARK_PED_P2X, STARK_PED_P2Y)
    let t2 = starkPedersenPrecompute(STARK_PED_P3X, STARK_PED_P3Y, STARK_PED_P4X, STARK_PED_P4Y)
    starkPedersenCache = Some((t1, t2))
    (t1, t2)
}

func starkPedersenWalk(point: StarkPoint, value: BigInt, table: ArrayList<StarkPoint>): StarkPoint {
    var acc = point
    var val = value
    var j: Int64 = 0
    while (j < 252) {
        if ((val & SECP_ONE) == SECP_ONE) {
            acc = starkPointAdd(acc, table[j])
        }
        val = val >> 1
        j += 1
    }
    acc
}

func starkPedersenBig(x: BigInt, y: BigInt): BigInt {
    if (x < SECP_ZERO || x >= STARK_P || y < SECP_ZERO || y >= STARK_P) {
        throw Exception("PedersenArg should be 0 <= value < CURVE.P")
    }
    let tables = starkPedersenTables()
    var acc = StarkPoint(STARK_PED_P0X, STARK_PED_P0Y, SECP_ONE, false)
    acc = starkPedersenWalk(acc, x, tables[0])
    acc = starkPedersenWalk(acc, y, tables[1])
    let (ax, ay, _afInf) = starkToAffine(acc)
    ax
}

// ---------------------------------------------------------------------------
// Poseidon hash (Starknet width-3, rate 2, capacity 1, 8 full + 83 partial rounds)
// ---------------------------------------------------------------------------

var starkPoseidonRcCache: ?ArrayList<BigInt> = None

func starkPoseidonConstants(): ArrayList<BigInt> {
    if (let Some(cached) <- starkPoseidonRcCache) {
        return cached
    }
    let list = ArrayList<BigInt>()
    for (i in 0..91) {
        for (j in 0..3) {
            let text = "Hades${3 * i + j}"
            let h = DigestBytes("sha256", text.toArray())
            list.add(starkMod(BigIntFromBytesUnsigned(h), STARK_FP))
        }
    }
    starkPoseidonRcCache = Some(list)
    list
}

let STARK_MDS_00: BigInt = BigInt.parse("3", radix: 10)
let STARK_MDS_11: BigInt = STARK_FP - SECP_ONE
let STARK_MDS_22: BigInt = STARK_FP - SECP_TWO
let STARK_MDS_01: BigInt = SECP_ONE
let STARK_MDS_02: BigInt = SECP_ONE
let STARK_MDS_10: BigInt = SECP_ONE
let STARK_MDS_12: BigInt = SECP_ONE
let STARK_MDS_20: BigInt = SECP_ONE
let STARK_MDS_21: BigInt = SECP_ONE

func starkPoseidonSbox(v: BigInt): BigInt {
    let x2 = starkMod(v * v, STARK_FP)
    starkMod(x2 * v, STARK_FP)
}

func starkPoseidonPermute(stateIn: ArrayList<BigInt>): ArrayList<BigInt> {
    var v = ArrayList<BigInt>()
    for (x in stateIn) {
        v.add(starkMod(x, STARK_FP))
    }
    let rc = starkPoseidonConstants()
    var rcIdx: Int64 = 0
    for (roundIdx in 0..91) {
        let isFull = roundIdx < 4 || roundIdx >= 87
        for (j in 0..3) {
            v[j] = starkMod(v[j] + rc[rcIdx * 3 + j], STARK_FP)
        }
        if (isFull) {
            for (j in 0..3) {
                v[j] = starkPoseidonSbox(v[j])
            }
        } else {
            v[2] = starkPoseidonSbox(v[2])
        }
        rcIdx += 1
        let nv = ArrayList<BigInt>()
        let s0 = starkMod(STARK_MDS_00 * v[0] + STARK_MDS_01 * v[1] + STARK_MDS_02 * v[2], STARK_FP)
        let s1 = starkMod(STARK_MDS_10 * v[0] + STARK_MDS_11 * v[1] + STARK_MDS_12 * v[2], STARK_FP)
        let s2 = starkMod(STARK_MDS_20 * v[0] + STARK_MDS_21 * v[1] + STARK_MDS_22 * v[2], STARK_FP)
        nv.add(s0)
        nv.add(s1)
        nv.add(s2)
        v = nv
    }
    v
}

public func StarkPoseidonHashMany(values: ArrayList<BigInt>): BigInt {
    let padded = ArrayList<BigInt>()
    for (x in values) {
        padded.add(starkMod(x, STARK_FP))
    }
    padded.add(SECP_ONE)
    while (padded.size % 2 != 0) {
        padded.add(SECP_ZERO)
    }
    var state = ArrayList<BigInt>()
    state.add(SECP_ZERO)
    state.add(SECP_ZERO)
    state.add(SECP_ZERO)
    var i: Int64 = 0
    while (i < padded.size) {
        state[0] = starkMod(state[0] + padded[i], STARK_FP)
        state[1] = starkMod(state[1] + padded[i + 1], STARK_FP)
        state = starkPoseidonPermute(state)
        i += 2
    }
    state[0]
}

// ---------------------------------------------------------------------------
// Distinct helpers
// ---------------------------------------------------------------------------

func starkEnsureHexBytes(hex0: String): Array<Byte> {
    var h = hex0
    if (h.startsWith("0x") || h.startsWith("0X")) {
        h = h[2..h.size]
    }
    if (h.size % 2 == 1) {
        h = "0" + h
    }
    HexToBytes(h)
}

func starkStrip0x(s: String): String {
    if (s.startsWith("0x") || s.startsWith("0X")) {
        return s[2..s.size]
    }
    s
}

func starkNormalizePrivateHex(priv0: String): String {
    let bytes = starkEnsureHexBytes(priv0)
    var h = BytesToHex(bytes)
    while (h.size < 64) {
        h = "0" + h
    }
    h
}

func starkVarBytesBE(i: Int64): Array<Byte> {
    if (i == 0) {
        let out = Array<Byte>(1, repeat: 0)
        return out
    }
    let rev = ArrayList<Byte>()
    var v = i
    while (v > 0) {
        rev.add(UInt8(v & 0xff))
        v = v >> 8
    }
    let out = Array<Byte>(rev.size, repeat: 0)
    var k: Int64 = 0
    while (k < rev.size) {
        out[k] = rev[rev.size - 1 - k]
        k += 1
    }
    out
}

/** `ethSigToPrivate`: r-seed grind into a Stark private key hex (unpadded, no 0x). */
public func StarkEthSigToPrivate(signature0: String): String {
    let sig = starkStrip0x(signature0)
    if (sig.size != 130) {
        throw Exception("Wrong ethereum signature")
    }
    HexToBytes(sig) // validates hex
    let seedHex = sig[0..64]
    let seed = HexToBytes(seedHex)
    let two256 = SECP_ONE << 256
    let limit = two256 - starkMod(two256, STARK_N)
    var i: Int64 = 0
    while (i <= 100000) {
        let msg = secpBytesConcat(seed, starkVarBytesBE(i))
        let key = BigIntFromBytesUnsigned(DigestBytes("sha256", msg))
        if (key < limit) {
            return starkHexUnpadded(starkMod(key, STARK_N))
        }
        i += 1
    }
    throw Exception("grindKey is broken: tried 100k vals")
}

/** `getStarkKey`: canonical unpadded 0x-hex x-coordinate of priv * G. */
public func StarkGetStarkKey(privateKey0: String): String {
    let privHex = starkNormalizePrivateHex(privateKey0)
    let d = BigIntFromBytesUnsigned(HexToBytes(privHex))
    if (!(d > SECP_ZERO && d < STARK_N)) {
        throw Exception("wrong secret scalar")
    }
    let q = starkPointMul(d, STARK_GX, STARK_GY)
    let (qx, qy, inf) = starkToAffine(q)
    if (inf) {
        throw Exception("invalid stark public key")
    }
    starkHex0x(qx)
}

// ---------------------------------------------------------------------------
// Stark ECDSA sign (non-low-S, Stark-specific bits2int truncation)
// ---------------------------------------------------------------------------

func starkBits2Int(bytesIn: Array<Byte>): BigInt {
    var start: Int64 = 0
    while (start < bytesIn.size && bytesIn[start] == 0) {
        start += 1
    }
    let bytes = bytesIn[start..bytesIn.size]
    var num: BigInt = SECP_ZERO
    if (bytes.size > 0) {
        num = BigIntFromBytesUnsigned(bytes)
    }
    let delta = bytes.size * 8 - 252
    if (delta > 0) {
        num = num >> delta
    }
    num
}

func starkBits2IntModN(bytesIn: Array<Byte>): BigInt {
    var bytes = bytesIn
    let num0 = BigIntFromBytesUnsigned(bytes)
    let hex = starkHexUnpadded(num0)
    if (hex.size == 63) {
        bytes = HexToBytes(hex + "0")
    }
    starkModN(starkBits2Int(bytes))
}

func starkCheckMessage(msgHashHex: String): Array<Byte> {
    let bytes = starkEnsureHexBytes(msgHashHex)
    let num = BigIntFromBytesUnsigned(bytes)
    if (num >= STARK_MAX_VALUE) {
        throw Exception("msgHash should be [0, 2^251)")
    }
    bytes
}

func starkCurveSignOnce(d: BigInt, h1int: BigInt): (BigInt, BigInt) {
    let seed = secpBytesConcat(secpBigToBytes32(d), secpBigToBytes32(h1int))
    var v = Array<Byte>(32, repeat: 1)
    var k = Array<Byte>(32, repeat: 0)
    let zeroByte = Array<Byte>(1, repeat: 0)
    let oneByte = Array<Byte>(1, repeat: 1)
    k = HmacBytes(secpBytesConcat(secpBytesConcat(v, zeroByte), seed), k, "sha256")
    v = HmacBytes(v, k, "sha256")
    k = HmacBytes(secpBytesConcat(secpBytesConcat(v, oneByte), seed), k, "sha256")
    v = HmacBytes(v, k, "sha256")
    while (true) {
        v = HmacBytes(v, k, "sha256")
        let candidate = starkBits2Int(v)
        if (candidate > SECP_ZERO && candidate < STARK_N) {
            let q = starkPointMul(candidate, STARK_GX, STARK_GY)
            let (qx, qy, qinf) = starkToAffine(q)
            if (!qinf) {
                let r = starkModN(qx)
                if (r != SECP_ZERO) {
                    let kInv = starkInvN(candidate)
                    let s = starkModN(kInv * starkModN(h1int + r * d))
                    if (s != SECP_ZERO) {
                        return (r, s)
                    }
                }
            }
        }
        k = HmacBytes(secpBytesConcat(v, zeroByte), k, "sha256")
        v = HmacBytes(v, k, "sha256")
    }
    throw Exception("stark: signing failed")
}

/** Stark curve ECDSA `sign(msgHash, privKey)` → (r, s). High-S signatures are preserved. */
public func StarkCurveSign(msgHashHex: String, privateKey0: String): (BigInt, BigInt) {
    let msgBytes = starkCheckMessage(msgHashHex)
    let privHex = starkNormalizePrivateHex(privateKey0)
    let privBytes = HexToBytes(privHex)
    let d = BigIntFromBytesUnsigned(privBytes)
    if (!(d > SECP_ZERO && d < STARK_N)) {
        throw Exception("wrong secret scalar")
    }
    let h1int = starkBits2IntModN(msgBytes)
    let sig = starkCurveSignOnce(d, h1int)
    let r = sig[0]
    let s = sig[1]
    if (r < SECP_ZERO || r >= STARK_MAX_VALUE) {
        throw Exception("Signature.r should be in [1, 2^251)")
    }
    let w = starkInvN(s)
    if (w < SECP_ZERO || w >= STARK_MAX_VALUE) {
        throw Exception("inv(Signature.s) should be in [1, 2^251)")
    }
    (r, s)
}

// ---------------------------------------------------------------------------
// starknet.ts helpers (felt / calldata / selectors / SNIP-12 message hash)
// ---------------------------------------------------------------------------

func starkIsHexString(s: String): Bool {
    if (!(s.startsWith("0x") || s.startsWith("0X"))) {
        return false
    }
    let body = s[2..s.size]
    for (c in body.toArray()) {
        let ok = (c >= b'0' && c <= b'9') || (c >= b'a' && c <= b'f') || (c >= b'A' && c <= b'F')
        if (!ok) { return false }
    }
    true
}

func starkIsWholeDigits(s: String): Bool {
    if (s.size == 0) { return false }
    for (c in s.toArray()) {
        if (c < b'0' || c > b'9') { return false }
    }
    true
}

public func StarknetEncodeShortString(str: String): String {
    var hex = ""
    for (b in str.toArray()) {
        if (b > 0x7f) {
            throw Exception("${str} is not an ASCII string")
        }
        let h = starkSmallHex(Int64(b))
        if (h.size == 1) {
            hex += "0" + h
        } else {
            hex += h
        }
    }
    if (str.size > 31) {
        throw Exception("${str} is too long")
    }
    "0x" + hex
}

/** BigInt value of a felt-like value (decimal/hex string, integer number, Bool). */
public func StarknetBigNum(v: Any): BigInt {
    if (let Some(b) <- (v as BigInt)) { return b }
    if (let Some(n) <- (v as Int64)) { return BigInt.parse(n.toString(), radix: 10) }
    if (let Some(f) <- (v as Float64)) {
        if (f.isNaN() || f.isInf() || f != Float64(Int64(f))) {
            throw Exception("can't be computed by felt()")
        }
        return BigInt.parse(Int64(f).toString(), radix: 10)
    }
    if (let Some(b) <- (v as Bool)) {
        if (b) { return SECP_ONE }
        return SECP_ZERO
    }
    if (let Some(s) <- (v as String)) {
        if (starkIsHexString(s)) {
            let body = s[2..s.size]
            if (body.size == 0) { return SECP_ZERO }
            return BigInt.parse(body, radix: 16)
        }
        if (starkIsWholeDigits(s)) {
            return BigInt.parse(s, radix: 10)
        }
        throw Exception("can't be computed by felt()")
    }
    throw Exception("can't be computed by felt()")
}

/** TS `felt(it)` → decimal string. */
public func StarknetFelt(v: Any): String {
    if (let Some(b) <- (v as BigInt)) { return b.toString(radix: 10) }
    if (let Some(n) <- (v as Int64)) { return n.toString() }
    if (let Some(f) <- (v as Float64)) {
        if (f != Float64(Int64(f))) {
            throw Exception("can't be computed by felt()")
        }
        return Int64(f).toString()
    }
    if (let Some(b) <- (v as Bool)) {
        if (b) { return "1" }
        return "0"
    }
    if (let Some(s) <- (v as String)) {
        if (starkIsHexString(s)) {
            return StarknetBigNum(s).toString(radix: 10)
        }
        if (starkIsWholeDigits(s)) {
            return s
        }
        if (s.size > 31) {
            throw Exception("${s} is a long string > 31 chars.")
        }
        return StarknetBigNum(StarknetEncodeShortString(s)).toString(radix: 10)
    }
    throw Exception("can't be computed by felt()")
}

func starkGetHex(v: Any): String {
    if (let Some(n) <- (v as Int64)) {
        return "0x" + starkSmallHex(n)
    }
    if (let Some(f) <- (v as Float64)) {
        let i = Int64(f)
        return "0x" + starkSmallHex(i)
    }
    if (let Some(b) <- (v as Bool)) {
        if (b) { return "0x1" }
        return "0x0"
    }
    if (let Some(s) <- (v as String)) {
        if (starkIsHexString(s)) {
            let body = s[2..s.size]
            if (body.size == 0) { return "0x0" }
            return "0x" + BigInt.parse(body, radix: 16).toString(radix: 16).toAsciiLower()
        }
        if (starkIsWholeDigits(s)) {
            return "0x" + BigInt.parse(s, radix: 10).toString(radix: 16).toAsciiLower()
        }
        return StarknetEncodeShortString(s)
    }
    if (let Some(b) <- (v as BigInt)) {
        return starkHex0x(b)
    }
    throw Exception("Invalid BigNumberish")
}

/** Low-250-bit keccak of the UTF-8 string as an unpadded lowercase hex selector. */
public func StarknetGetSelectorFromName(name: String): String {
    let digest = Keccak256(name.toArray())
    let n = BigIntFromBytesUnsigned(digest)
    starkHex0x(n & STARK_MASK_250)
}

public func StarknetComputeHashOnElements(data: ArrayList<Any>): String {
    var acc = SECP_ZERO
    for (e in data) {
        acc = starkPedersenBig(acc, StarknetBigNum(e))
    }
    acc = starkPedersenBig(acc, BigInt.parse(data.size.toString(), radix: 10))
    starkHex0x(acc)
}

func starkCompileVisit(raw: Any, out: ArrayList<String>): Unit {
    if (let Some(list) <- (raw as ArrayList<Any>)) {
        out.add(StarknetFelt(list.size))
        for (e in list) {
            starkCompileVisit(e, out)
        }
        return
    }
    if (let Some(list) <- (raw as ArrayList<String>)) {
        out.add(StarknetFelt(list.size))
        for (e in list) {
            out.add(StarknetFelt(e))
        }
        return
    }
    if (let Some(d) <- (raw as Dict)) {
        for (k in d.keys()) {
            starkCompileVisit(d.jsGet(k), out)
        }
        return
    }
    out.add(StarknetFelt(raw))
}

public func StarknetCompileCalldata(rawArgs: Any): ArrayList<String> {
    let out = ArrayList<String>()
    if (let Some(list) <- (rawArgs as ArrayList<Any>)) {
        for (e in list) {
            starkCompileVisit(e, out)
        }
        return out
    }
    if (let Some(list) <- (rawArgs as ArrayList<String>)) {
        for (e in list) {
            out.add(StarknetFelt(e))
        }
        return out
    }
    starkCompileVisit(rawArgs, out)
    out
}

public func StarknetCalculateContractAddressFromHash(salt: Any, classHash: Any, constructorCalldata: Any, deployerAddress: Any): String {
    let calldata = StarknetCompileCalldata(constructorCalldata)
    let calldataHash = StarknetComputeHashOnElements(AnyList(calldata))
    let values = ArrayList<Any>()
    values.add(StarknetFelt("0x535441524b4e45545f434f4e54524143545f41444452455353"))
    values.add(deployerAddress)
    values.add(salt)
    values.add(classHash)
    values.add(calldataHash)
    let h = StarknetBigNum(StarknetComputeHashOnElements(values))
    starkHex0x(starkMod(h, STARK_ADDR_BOUND))
}

func starkTypeFields(types: Dict, typeName: String): ArrayList<Any> {
    let raw = types.jsGet(typeName)
    if (let Some(list) <- (raw as ArrayList<Any>)) {
        return list
    }
    throw Exception("unknown type: " + typeName)
}

func starkEncodeTypeName(types: Dict, type0: String): String {
    var deps = ArrayList<String>()
    starkEncodeTypeWalk(types, type0, deps)
    if (deps.size == 0) {
        throw Exception("unknown type: " + type0)
    }
    let primary = deps[0]
    let rest = ArrayList<String>()
    var i: Int64 = 1
    while (i < deps.size) {
        rest.add(deps[i])
        i += 1
    }
    // simple insertion sort (ASCII)
    var si: Int64 = 1
    while (si < rest.size) {
        let key = rest[si]
        var sj = si - 1
        while (sj >= 0 && (rest[sj] > key)) {
            rest[sj + 1] = rest[sj]
            sj -= 1
        }
        rest[sj + 1] = key
        si += 1
    }
    var out = ""
    var idx: Int64 = 0
    while (idx < 1 + rest.size) {
        let d = if (idx == 0) { primary } else { rest[idx - 1] }
        let fields = starkTypeFields(types, d)
        var fstr = ""
        for (fi in 0..fields.size) {
            let fd = AsDict(fields[fi])
            if (fi > 0) { fstr += "," }
            fstr += AnyToStr(fd.jsGet("name")) + ":" + AnyToStr(fd.jsGet("type"))
        }
        out += d + "(" + fstr + ")"
        idx += 1
    }
    out
}

func starkEncodeTypeWalk(types: Dict, typeIn: String, deps: ArrayList<String>): Unit {
    var t = typeIn
    if (t.endsWith("*")) {
        t = t[0..(t.size - 1)]
    }
    for (x in deps) {
        if (x == t) { return }
    }
    if (!types.contains(t)) { return }
    deps.add(t)
    for (f in starkTypeFields(types, t)) {
        let fd = AsDict(f)
        starkEncodeTypeWalk(types, AnyToStr(fd.jsGet("type")), deps)
    }
}

func starkGetStructHash(types: Dict, typeName: String, data: Dict): String {
    let values = ArrayList<Any>()
    values.add(StarknetGetSelectorFromName(starkEncodeTypeName(types, typeName)))
    for (f in starkTypeFields(types, typeName)) {
        let fd = AsDict(f)
        let fname = AnyToStr(fd.jsGet("name"))
        let ftype = AnyToStr(fd.jsGet("type"))
        if (!data.contains(fname) || IsNull(data.jsGet(fname))) {
            throw Exception("Cannot encode data: missing data for '" + fname + "'")
        }
        values.add(starkEncodeValue(types, ftype, data.jsGet(fname)))
    }
    StarknetComputeHashOnElements(values)
}

func starkEncodeValue(types: Dict, typeName: String, data: Any): String {
    if (types.contains(typeName)) {
        if (let Some(d) <- (data as Dict)) {
            return starkGetStructHash(types, typeName, d)
        }
        throw Exception("expected object for " + typeName)
    }
    if (typeName.endsWith("*")) {
        let inner = typeName[0..(typeName.size - 1)]
        let values = ArrayList<Any>()
        if (let Some(list) <- (data as ArrayList<Any>)) {
            for (e in list) {
                values.add(starkEncodeValue(types, inner, e))
            }
        } else if (let Some(list) <- (data as ArrayList<String>)) {
            for (e in list) {
                values.add(starkEncodeValue(types, inner, e))
            }
        } else {
            throw Exception("expected array for " + typeName)
        }
        return StarknetComputeHashOnElements(values)
    }
    if (typeName == "selector") {
        if (let Some(s) <- (data as String)) {
            if (starkIsHexString(s)) {
                return s
            }
            return StarknetGetSelectorFromName(s)
        }
        return StarknetGetSelectorFromName(AnyToStr(data))
    }
    starkGetHex(data)
}

/** SNIP-12 revision 0 message hash from a typed-data request dict (decimal string). */
public func StarknetGetMessageHash(typedData: Dict, account: Any): String {
    let messageRaw = typedData.jsGet("message")
    let primaryRaw = typedData.jsGet("primaryType")
    let typesRaw = typedData.jsGet("types")
    let domainRaw = typedData.jsGet("domain")
    if (IsNull(messageRaw) || IsNull(primaryRaw) || !(typesRaw is Dict) || !(domainRaw is Dict)) {
        throw Exception("Typed data does not match JSON schema")
    }
    let types = AsDict(typesRaw)
    let domain = AsDict(domainRaw)
    if (!types.contains("StarkNetDomain")) {
        throw Exception("Typed data does not match JSON schema")
    }
    let revision = domain.jsGet("revision")
    if (!IsNull(revision) && AnyToStr(revision) != "0") {
        throw Exception("Typed data does not match JSON schema")
    }
    let values = ArrayList<Any>()
    values.add(StarknetEncodeShortString("StarkNet Message"))
    values.add(starkGetStructHash(types, "StarkNetDomain", domain))
    values.add(account)
    let primaryType = AnyToStr(primaryRaw)
    let message = AsDict(messageRaw)
    values.add(starkGetStructHash(types, primaryType, message))
    StarknetComputeHashOnElements(values)
}
