/*
 * GF(2^255 - 19) 有限域运算。
 * 移植自 Go 标准库 crypto/internal/fips140/edwards25519/field（BSD-3-Clause）。
 *
 * Element 用 5 个 51-bit limb 表示：
 *   值 = l0 + l1·2^51 + l2·2^102 + l3·2^153 + l4·2^204，运算间 limb 上界 2^52。
 * 仓颉无 UInt128 与 bits.Mul64，用 (lo, hi) 双 UInt64 软实现，
 * 并以 @OverflowWrapping 对应 Go uint64 的回绕语义。
 */

package ccxt

let MASK_LOW_51_BITS: UInt64 = 0x7FFFFFFFFFFFF

// 128 位中间量（值 = lo + hi·2^64）。
struct U128 {
    var lo: UInt64 = 0
    var hi: UInt64 = 0

    init(lo: UInt64, hi: UInt64) {
        this.lo = lo
        this.hi = hi
    }
}

// mul64 返回 a * b 的 128 位结果。32-bit 分块，进位全部用 ">> 32" 提取，全程无分支。
//
// 禁止用 `if (x < y) {1} else {0}` 判断进位：release 二进制会把它保留为 b.hs 条件分支
// （已反汇编验证），而本函数位于每次域乘的核心、每签名调用数万次，分支方向直接依赖秘密数据。
//
// 记 a = a1·2^32 + a0，b = b1·2^32 + b0，则
//   a·b = hh·2^64 + (lh + hl)·2^32 + ll，其中 ll=a0b0, lh=a0b1, hl=a1b0, hh=a1b1 均 < 2^64。
// 把 lh+hl 拆成 32 位低半与含进位的高半，再与 ll 的高半相加，每一步和都 < 2^34。
@OverflowWrapping
func mul64(a: UInt64, b: UInt64): U128 {
    let a0 = a & 0xFFFFFFFF
    let a1 = a >> 32
    let b0 = b & 0xFFFFFFFF
    let b1 = b >> 32
    let ll = a0 * b0
    let lh = a0 * b1
    let hl = a1 * b0
    let hh = a1 * b1
    let mid = (lh & 0xFFFFFFFF) + (hl & 0xFFFFFFFF)
    let midHi = (lh >> 32) + (hl >> 32) + (mid >> 32)
    let loSum = (ll >> 32) + (mid & 0xFFFFFFFF)
    let lo = ((loSum & 0xFFFFFFFF) << 32) | (ll & 0xFFFFFFFF)
    let hi = hh + midHi + (loSum >> 32)
    return U128(lo, hi)
}

// addMul 返回 v + a * b。进位同样用移位提取，无分支（理由见 mul64）。
@OverflowWrapping
func addMul(v: U128, a: UInt64, b: UInt64): U128 {
    let m = mul64(a, b)
    let loLo = (m.lo & 0xFFFFFFFF) + (v.lo & 0xFFFFFFFF)
    let loHi = (m.lo >> 32) + (v.lo >> 32) + (loLo >> 32)
    let lo = ((loHi & 0xFFFFFFFF) << 32) | (loLo & 0xFFFFFFFF)
    let hi = m.hi + v.hi + (loHi >> 32)
    return U128(lo, hi)
}

@OverflowWrapping
func mul19(v: UInt64): UInt64 {
    return v + ((v + (v << 3)) << 1)
}

// addMul19 返回 v + 19 * a * b，a、b 至多 52 bit。
@OverflowWrapping
func addMul19(v: U128, a: UInt64, b: UInt64): U128 {
    return addMul(v, mul19(a), b)
}

// addMul38 返回 v + 38 * a * b，a、b 至多 52 bit。
@OverflowWrapping
func addMul38(v: U128, a: UInt64, b: UInt64): U128 {
    return addMul(v, mul19(a), b << 1)
}

// shiftRightBy51 返回 a >> 51，a 至多 115 bit。
@OverflowWrapping
func shiftRightBy51(a: U128): UInt64 {
    return (a.hi << 13) | (a.lo >> 51)
}

// 常量时间字节比较：相等返回 1，否则 0。
// 长度不同时立即返回（长度非秘密）；之后全程无分支——折叠所有位到 bit0 再取反。
@OverflowWrapping
func constantTimeEqual(a: Array<Byte>, b: Array<Byte>): Int64 {
    if (a.size != b.size) {
        return 0
    }
    var v: UInt8 = 0
    for (i in 0..a.size) {
        v = v | (a[i] ^ b[i])
    }
    v = v | (v >> 4)
    v = v | (v >> 2)
    v = v | (v >> 1)
    return 1 - Int64(v & 1)
}

// 常量时间字节等值：a == b 返回 1，否则 0。无分支版本，用于秘密标量的查表路径。
// 注意：不可写成 if 表达式——release 二进制会保留为 tbnz 条件分支（已反汇编验证）。
@OverflowWrapping
func ctByteEq(a: UInt8, b: UInt8): Int64 {
    var d: UInt8 = a ^ b
    d = d | (d >> 4)
    d = d | (d >> 2)
    d = d | (d >> 1)
    return 1 - Int64(d & 1)
}

// mask64Bits 在 cond=1 时返回全 1 掩码，cond=0 时返回 0。
@OverflowWrapping
func mask64Bits(cond: Int64): UInt64 {
    return UInt64(0) - UInt64(cond)
}

// leU64 按 little-endian 读取 8 字节。
func leU64(x: Array<Byte>, off: Int64): UInt64 {
    var v = UInt64(0)
    for (i in 0..8) {
        v = v | (UInt64(x[off + i]) << ((i * 8)))
    }
    return v
}

// putLE64 按 little-endian 写入 8 字节。
@OverflowWrapping
func putLE64(out: Array<Byte>, off: Int64, v: UInt64) {
    var t = v
    for (i in 0..8) {
        out[off + i] = UInt8(t & 0xFF)
        t = t >> 8
    }
}

// feFromLEBytes 从 32 字节 little-endian 构造 Element。
func feFromLEBytes(b: Array<Byte>): Element {
    var e = Element()
    e.setBytes(b)
    return e
}

// sqrtM1 = 2^((p-1)/4)，平方为 -1（Euler 判据）。字节值由 Go oracle 生成。
let SQRT_M1: Element = feFromLEBytes(
    [0xb0, 0xa0, 0x0e, 0x4a, 0x27, 0x1b, 0xee, 0xc4, 0x78, 0xe4, 0x2f, 0xad, 0x06, 0x18, 0x43, 0x2f, 0xa7, 0xd7, 0xfb,
        0x3d, 0x99, 0x00, 0x4d, 0x2b, 0x0b, 0xdf, 0xc1, 0x4f, 0x80, 0x24, 0x83, 0x2b])

struct Element {
    var l0: UInt64 = 0
    var l1: UInt64 = 0
    var l2: UInt64 = 0
    var l3: UInt64 = 0
    var l4: UInt64 = 0

    // zero 置 v = 0。
    mut func zero(): Unit {
        this.l0 = 0
        this.l1 = 0
        this.l2 = 0
        this.l3 = 0
        this.l4 = 0
    }

    // one 置 v = 1。
    mut func one(): Unit {
        this.l0 = 1
        this.l1 = 0
        this.l2 = 0
        this.l3 = 0
        this.l4 = 0
    }

    // set 置 v = a。
    mut func set(a: Element): Unit {
        this.l0 = a.l0
        this.l1 = a.l1
        this.l2 = a.l2
        this.l3 = a.l3
        this.l4 = a.l4
    }

    // copyOf 返回当前值的副本（mut func 内 this 不能作表达式，经此拷贝）。
    func copyOf(): Element {
        return this
    }

    // isZero 判断 v 是否为全零 limb（用于识别未初始化的 Point）。
    func isZero(): Bool {
        return (this.l0 | this.l1 | this.l2 | this.l3 | this.l4) == 0
    }

    // carryPropagate 用归约恒等式（a·2^255 + b = a·19 + b）把 limb 压回 52 bit 以内。
    @OverflowWrapping
    mut func carryPropagate(): Unit {
        let l0 = this.l0
        this.l0 = (this.l0 & MASK_LOW_51_BITS) + mul19(this.l4 >> 51)
        this.l4 = (this.l4 & MASK_LOW_51_BITS) + (this.l3 >> 51)
        this.l3 = (this.l3 & MASK_LOW_51_BITS) + (this.l2 >> 51)
        this.l2 = (this.l2 & MASK_LOW_51_BITS) + (this.l1 >> 51)
        this.l1 = (this.l1 & MASK_LOW_51_BITS) + (l0 >> 51)
    }

    // reduce 把 v 归约到 [0, 2^255-19) 的规范表示。
    @OverflowWrapping
    mut func reduce(): Unit {
        this.carryPropagate()
        // 此时 v < 2^255 + 2^13·19；若 v >= 2^255-19 则 c=1
        var c = (this.l0 + 19) >> 51
        c = (this.l1 + c) >> 51
        c = (this.l2 + c) >> 51
        c = (this.l3 + c) >> 51
        c = (this.l4 + c) >> 51
        this.l0 += 19 * c
        this.l1 += this.l0 >> 51
        this.l0 = this.l0 & MASK_LOW_51_BITS
        this.l2 += this.l1 >> 51
        this.l1 = this.l1 & MASK_LOW_51_BITS
        this.l3 += this.l2 >> 51
        this.l2 = this.l2 & MASK_LOW_51_BITS
        this.l4 += this.l3 >> 51
        this.l3 = this.l3 & MASK_LOW_51_BITS
        this.l4 = this.l4 & MASK_LOW_51_BITS
    }

    // add 置 v = a + b。
    @OverflowWrapping
    mut func add(a: Element, b: Element): Unit {
        this.l0 = a.l0 + b.l0
        this.l1 = a.l1 + b.l1
        this.l2 = a.l2 + b.l2
        this.l3 = a.l3 + b.l3
        this.l4 = a.l4 + b.l4
        this.carryPropagate()
    }

    // subtract 置 v = a - b（先加 2p 保证不减溢出）。
    @OverflowWrapping
    mut func subtract(a: Element, b: Element): Unit {
        this.l0 = (a.l0 + 0xFFFFFFFFFFFDA) - b.l0
        this.l1 = (a.l1 + 0xFFFFFFFFFFFFE) - b.l1
        this.l2 = (a.l2 + 0xFFFFFFFFFFFFE) - b.l2
        this.l3 = (a.l3 + 0xFFFFFFFFFFFFE) - b.l3
        this.l4 = (a.l4 + 0xFFFFFFFFFFFFE) - b.l4
        this.carryPropagate()
    }

    // negate 置 v = -a。
    mut func negate(a: Element): Unit {
        var zero = Element()
        zero.zero()
        this.subtract(zero, a)
    }

    // multiply 置 v = x * y。
    mut func multiply(x: Element, y: Element): Unit {
        this.set(feMul(x, y))
    }

    // square 置 v = x²。
    mut func square(x: Element): Unit {
        this.set(feSquare(x))
    }

    // squareN 置 v = x^(2^n)，n 必须为正。
    mut func squareN(x: Element, n: Int64): Unit {
        var cur = x
        for (_ in 0..n) {
            var t = Element()
            t.square(cur)
            cur = t
        }
        this.set(cur)
    }

    // mult32 置 v = x * y，y 为 UInt32。
    @OverflowWrapping
    mut func mult32(x: Element, y: UInt32): Unit {
        let (x0lo, x0hi) = mul51(x.l0, y)
        let (x1lo, x1hi) = mul51(x.l1, y)
        let (x2lo, x2hi) = mul51(x.l2, y)
        let (x3lo, x3hi) = mul51(x.l3, y)
        let (x4lo, x4hi) = mul51(x.l4, y)
        this.l0 = x0lo + mul19(x4hi)
        this.l1 = x1lo + x0hi
        this.l2 = x2lo + x1hi
        this.l3 = x3lo + x2hi
        this.l4 = x4lo + x3hi
    }

    // invert 置 v = 1/z mod p（z=0 时返回 0）。
    mut func invert(z: Element): Unit {
        var z11 = Element()
        var t0 = Element()
        var t1 = Element()
        var t2 = Element()
        var t = Element()

        t1.square(z) // 2
        t.square(t1) // 4
        t.square(t) // 8
        t2.multiply(t, z) // 9
        z11.multiply(t2, t1) // 11
        t.square(z11) // 22
        t0.multiply(t, t2) // 31 = 2^5 - 2^0

        t.squareN(t0, 5) // 2^10 - 2^5
        t2.multiply(t, t0) // 2^10 - 1

        t.squareN(t2, 5) // 2^15 - 2^5
        t0.multiply(t, t0) // 2^15 - 1

        t.squareN(t0, 15) // 2^30 - 2^15
        t1.multiply(t, t0) // 2^30 - 1

        t.squareN(t1, 30) // 2^60 - 2^30
        t0.multiply(t, t1) // 2^60 - 1

        t.squareN(t0, 60) // 2^120 - 2^60
        t1.multiply(t, t0) // 2^120 - 1

        t.squareN(t1, 120) // 2^240 - 2^120
        t.multiply(t, t1) // 2^240 - 1

        t.squareN(t, 10) // 2^250 - 2^10
        t.multiply(t, t2) // 2^250 - 1

        t.squareN(t, 5) // 2^255 - 2^5

        this.multiply(t, z11) // 2^255 - 21
    }

    // setBytes 置 v 为 32 字节 little-endian 编码的 x，高 bit 忽略。
    // 长度非 32 时抛 IllegalArgumentException。
    @OverflowWrapping
    mut func setBytes(x: Array<Byte>): Unit {
        if (x.size != 32) {
            throw IllegalArgumentException("ed25519: invalid field element input size")
        }
        this.l0 = leU64(x, 0) & MASK_LOW_51_BITS
        this.l1 = (leU64(x, 6) >> 3) & MASK_LOW_51_BITS
        this.l2 = (leU64(x, 12) >> 6) & MASK_LOW_51_BITS
        this.l3 = (leU64(x, 19) >> 1) & MASK_LOW_51_BITS
        this.l4 = (leU64(x, 24) >> 12) & MASK_LOW_51_BITS
    }

    // bytes 返回 v 的规范 32 字节 little-endian 编码。
    @OverflowWrapping
    func bytes(): Array<Byte> {
        var t = this
        t.reduce()
        let out = Array<Byte>(32, repeat: 0)
        // 5 个 51-bit limb 装进 4 个 64-bit 字
        let u0 = (t.l1 << 51) | t.l0
        let u1 = (t.l2 << 38) | (t.l1 >> 13)
        let u2 = (t.l3 << 25) | (t.l2 >> 26)
        let u3 = (t.l4 << 12) | (t.l3 >> 39)
        putLE64(out, 0, u0)
        putLE64(out, 8, u1)
        putLE64(out, 16, u2)
        putLE64(out, 24, u3)
        return out
    }

    // equal 常量时间比较 v 与 u，相等返回 1。
    func equal(u: Element): Int64 {
        let sa = u.bytes()
        let sv = this.bytes()
        return constantTimeEqual(sa, sv)
    }

    // select 置 v = (cond==1 ? a : b)。
    @OverflowWrapping
    mut func select(a: Element, b: Element, cond: Int64): Unit {
        let m = mask64Bits(cond)
        this.l0 = (m & a.l0) | (!m & b.l0)
        this.l1 = (m & a.l1) | (!m & b.l1)
        this.l2 = (m & a.l2) | (!m & b.l2)
        this.l3 = (m & a.l3) | (!m & b.l3)
        this.l4 = (m & a.l4) | (!m & b.l4)
    }

    // isNegative 返回 v 规范编码的最低 bit（奇数返回 1）。
    func isNegative(): Int64 {
        return Int64(this.bytes()[0] & 1)
    }

    // absolute 置 v = |u|。
    mut func absolute(u: Element): Unit {
        var negU = Element()
        negU.negate(u)
        this.select(negU, u, u.isNegative())
    }

    // pow22523 置 v = x^((p-5)/8)。
    mut func pow22523(x: Element): Unit {
        var t0 = Element()
        var t1 = Element()
        var t2 = Element()

        t0.square(x) // x^2
        t1.multiply(x, t0) // x^3
        t0.square(t1) // x^6
        t0.square(t0) // x^12
        t0.multiply(t1, t0) // x^15
        t0.square(t0) // x^30
        t0.multiply(x, t0) // x^31 = 2^5 - 1

        t1.squareN(t0, 5) // 2^10 - 2^5
        t1.multiply(t1, t0) // 2^10 - 1

        t2.squareN(t1, 5) // 2^15 - 2^5
        t0.multiply(t2, t0) // 2^15 - 1

        t2.squareN(t0, 15) // 2^30 - 2^15
        t2.multiply(t2, t0) // 2^30 - 1

        t0.squareN(t2, 30) // 2^60 - 2^30
        t0.multiply(t0, t2) // 2^60 - 1

        t2.squareN(t0, 60) // 2^120 - 2^60
        t2.multiply(t2, t0) // 2^120 - 1

        t0.squareN(t2, 120) // 2^240 - 2^120
        t0.multiply(t0, t2) // 2^240 - 1

        t0.squareN(t0, 10) // 2^250 - 2^10
        t0.multiply(t0, t1) // 2^250 - 1

        t0.squareN(t0, 2) // 2^252 - 4
        this.multiply(t0, x) // 2^252 - 3
    }

    // sqrtRatio 置 r = ±sqrt(u/v)：u/v 为二次剩余时返回 (r, 1)，否则返回按
    // ristretto255 草案 4.3 节选取的 r 与 0。
    mut func sqrtRatio(u: Element, v: Element): (Element, Int64) {
        var t0 = Element()

        // r = (u·v³)·(u·v⁷)^((p-5)/8)
        var v2r = Element()
        v2r.square(v)
        t0.multiply(v2r, v)
        var uv3 = Element()
        uv3.multiply(u, t0)
        t0.square(v2r)
        var uv7 = Element()
        uv7.multiply(uv3, t0)
        t0.pow22523(uv7)
        var rr = Element()
        rr.multiply(uv3, t0)

        t0.square(rr)
        var check = Element()
        check.multiply(v, t0) // check = v·r²

        var uNeg = Element()
        uNeg.negate(u)
        let correctSignSqrt = check.equal(u)
        let flippedSignSqrt = check.equal(uNeg)
        var uNegSqrtM1 = Element()
        uNegSqrtM1.multiply(uNeg, SQRT_M1)
        let flippedSignSqrtI = check.equal(uNegSqrtM1)

        var rPrimeR = Element()
        rPrimeR.multiply(rr, SQRT_M1) // r' = SQRT_M1·r

        // r = CT_SELECT(r' IF flipped|flippedI ELSE r)
        rr.select(rPrimeR, rr, flippedSignSqrt | flippedSignSqrtI)

        this.absolute(rr)
        return (this.copyOf(), correctSignSqrt | flippedSignSqrt)
    }
}

// mul51 返回 (lo, hi)，满足 lo + hi·2^51 = a * b。
@OverflowWrapping
func mul51(a: UInt64, b: UInt32): (UInt64, UInt64) {
    let m = mul64(a, UInt64(b))
    return (m.lo & MASK_LOW_51_BITS, (m.hi << 13) | (m.lo >> 51))
}

// feMul 返回 x * y mod p（列式乘法 + 边乘边约减，见 Go fe_generic.go）。
@OverflowWrapping
func feMul(x: Element, y: Element): Element {
    let a0 = x.l0
    let a1 = x.l1
    let a2 = x.l2
    let a3 = x.l3
    let a4 = x.l4
    let b0 = y.l0
    let b1 = y.l1
    let b2 = y.l2
    let b3 = y.l3
    let b4 = y.l4

    // r0 = a0b0 + 19(a1b4 + a2b3 + a3b2 + a4b1)
    var r0 = mul64(a0, b0)
    r0 = addMul19(r0, a1, b4)
    r0 = addMul19(r0, a2, b3)
    r0 = addMul19(r0, a3, b2)
    r0 = addMul19(r0, a4, b1)

    // r1 = a0b1 + a1b0 + 19(a2b4 + a3b3 + a4b2)
    var r1 = mul64(a0, b1)
    r1 = addMul(r1, a1, b0)
    r1 = addMul19(r1, a2, b4)
    r1 = addMul19(r1, a3, b3)
    r1 = addMul19(r1, a4, b2)

    // r2 = a0b2 + a1b1 + a2b0 + 19(a3b4 + a4b3)
    var r2 = mul64(a0, b2)
    r2 = addMul(r2, a1, b1)
    r2 = addMul(r2, a2, b0)
    r2 = addMul19(r2, a3, b4)
    r2 = addMul19(r2, a4, b3)

    // r3 = a0b3 + a1b2 + a2b1 + a3b0 + 19a4b4
    var r3 = mul64(a0, b3)
    r3 = addMul(r3, a1, b2)
    r3 = addMul(r3, a2, b1)
    r3 = addMul(r3, a3, b0)
    r3 = addMul19(r3, a4, b4)

    // r4 = a0b4 + a1b3 + a2b2 + a3b1 + a4b0
    var r4 = mul64(a0, b4)
    r4 = addMul(r4, a1, b3)
    r4 = addMul(r4, a2, b2)
    r4 = addMul(r4, a3, b1)
    r4 = addMul(r4, a4, b0)

    let c0 = shiftRightBy51(r0)
    let c1 = shiftRightBy51(r1)
    let c2 = shiftRightBy51(r2)
    let c3 = shiftRightBy51(r3)
    let c4 = shiftRightBy51(r4)

    let rr0 = (r0.lo & MASK_LOW_51_BITS) + mul19(c4)
    let rr1 = (r1.lo & MASK_LOW_51_BITS) + c0
    let rr2 = (r2.lo & MASK_LOW_51_BITS) + c1
    let rr3 = (r3.lo & MASK_LOW_51_BITS) + c2
    let rr4 = (r4.lo & MASK_LOW_51_BITS) + c3

    var v = Element()
    v.l0 = (rr0 & MASK_LOW_51_BITS) + mul19(rr4 >> 51)
    v.l1 = (rr1 & MASK_LOW_51_BITS) + (rr0 >> 51)
    v.l2 = (rr2 & MASK_LOW_51_BITS) + (rr1 >> 51)
    v.l3 = (rr3 & MASK_LOW_51_BITS) + (rr2 >> 51)
    v.l4 = (rr4 & MASK_LOW_51_BITS) + (rr3 >> 51)
    return v
}

// feSquare 返回 x²（利用对称性合并同类项）。
@OverflowWrapping
func feSquare(a: Element): Element {
    let l0 = a.l0
    let l1 = a.l1
    let l2 = a.l2
    let l3 = a.l3
    let l4 = a.l4

    // r0 = l0² + 38(l1l4 + l2l3)
    var r0 = mul64(l0, l0)
    r0 = addMul38(r0, l1, l4)
    r0 = addMul38(r0, l2, l3)

    // r1 = 2l0l1 + 38l2l4 + 19l3²
    var r1 = mul64(l0 << 1, l1)
    r1 = addMul38(r1, l2, l4)
    r1 = addMul19(r1, l3, l3)

    // r2 = 2l0l2 + l1² + 38l3l4
    var r2 = mul64(l0 << 1, l2)
    r2 = addMul(r2, l1, l1)
    r2 = addMul38(r2, l3, l4)

    // r3 = 2l0l3 + 2l1l2 + 19l4²
    var r3 = mul64(l0 << 1, l3)
    r3 = addMul(r3, l1 << 1, l2)
    r3 = addMul19(r3, l4, l4)

    // r4 = 2l0l4 + 2l1l3 + l2²
    var r4 = mul64(l0 << 1, l4)
    r4 = addMul(r4, l1 << 1, l3)
    r4 = addMul(r4, l2, l2)

    let c0 = shiftRightBy51(r0)
    let c1 = shiftRightBy51(r1)
    let c2 = shiftRightBy51(r2)
    let c3 = shiftRightBy51(r3)
    let c4 = shiftRightBy51(r4)

    let rr0 = (r0.lo & MASK_LOW_51_BITS) + mul19(c4)
    let rr1 = (r1.lo & MASK_LOW_51_BITS) + c0
    let rr2 = (r2.lo & MASK_LOW_51_BITS) + c1
    let rr3 = (r3.lo & MASK_LOW_51_BITS) + c2
    let rr4 = (r4.lo & MASK_LOW_51_BITS) + c3

    var v = Element()
    v.l0 = (rr0 & MASK_LOW_51_BITS) + mul19(rr4 >> 51)
    v.l1 = (rr1 & MASK_LOW_51_BITS) + (rr0 >> 51)
    v.l2 = (rr2 & MASK_LOW_51_BITS) + (rr1 >> 51)
    v.l3 = (rr3 & MASK_LOW_51_BITS) + (rr2 >> 51)
    v.l4 = (rr4 & MASK_LOW_51_BITS) + (rr3 >> 51)
    return v
}
