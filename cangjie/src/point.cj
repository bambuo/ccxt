/*
 * edwards25519 曲线点运算。
 * 移植自 Go 标准库 crypto/internal/fips140/edwards25519（BSD-3-Clause）。
 *
 * Point 用扩展坐标 (x, y, z, t) 表示，x = X/Z, y = Y/Z, xy = T/Z。
 * 仓颉 struct 为值语义，方法参数按值拷贝，天然规避 Go 版的别名问题。
 */

package ccxt

import std.collection.ArrayList

func feAddTwo(a: Element, b: Element): Element {
    var r = Element()
    r.add(a, b)
    return r
}

func pointFromLEBytes(b: Array<Byte>): Point {
    var p = Point()
    p.setBytes(b)
    return p
}

// checkPointInitialized 拒绝把零值 Point 当输入：曲线上不存在 x=y=0 的点，
// 所以 x、y 同时全零唯一标识未初始化（Go 原版同样在此 panic）。
// 该分支不依赖秘密（“是否初始化”不是秘密数据），不影响恒定时间性质。
//
// Throws:
// IllegalStateException - p 为未初始化的零值 Point
func checkPointInitialized(p: Point, what: String): Unit {
    if (p.x.isZero() && p.y.isZero()) {
        throw IllegalStateException("edwards25519: use of uninitialized Point (${what})")
    }
}

// d 是曲线方程常数（Go 源码字节）。
let FE_D: Element = feFromLEBytes(
    [0xa3, 0x78, 0x59, 0x13, 0xca, 0x4d, 0xeb, 0x75, 0xab, 0xd8, 0x41, 0x41, 0x4d, 0x0a, 0x70, 0x00, 0x98, 0xe8, 0x79,
        0x77, 0x79, 0x40, 0xc7, 0x8c, 0x73, 0xfe, 0x6f, 0x2b, 0xee, 0x6c, 0x03, 0x52])

// d2 = 2d。
let FE_D2: Element = feAddTwo(FE_D, FE_D)

// identity 是无穷远点。
let IDENTITY: Point = pointFromLEBytes([1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0])

// generator 是规范基点（RFC 8032）。
let GENERATOR: Point = pointFromLEBytes(
    [0x58, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66,
        0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x66])

struct ProjP1xP1 {
    var x: Element = Element()
    var y: Element = Element()
    var z: Element = Element()
    var t: Element = Element()

    // addP3Pc 置 v = p + q（P3 + projCached，输出 P1xP1）。
    mut func addP3Pc(p: Point, q: ProjCached): Unit {
        var yplusX = Element()
        var yminusX = Element()
        var pp = Element()
        var mm = Element()
        var tt2d = Element()
        var zz2 = Element()

        yplusX.add(p.y, p.x)
        yminusX.subtract(p.y, p.x)
        pp.multiply(yplusX, q.yplusX)
        mm.multiply(yminusX, q.yminusX)
        tt2d.multiply(p.t, q.t2d)
        zz2.multiply(p.z, q.z)
        zz2.add(zz2, zz2)

        this.x.subtract(pp, mm)
        this.y.add(pp, mm)
        this.z.add(zz2, tt2d)
        this.t.subtract(zz2, tt2d)
    }

    // subP3Pc 置 v = p - q（符号翻转版加法）。
    mut func subP3Pc(p: Point, q: ProjCached): Unit {
        var yplusX = Element()
        var yminusX = Element()
        var pp = Element()
        var mm = Element()
        var tt2d = Element()
        var zz2 = Element()

        yplusX.add(p.y, p.x)
        yminusX.subtract(p.y, p.x)
        pp.multiply(yplusX, q.yminusX)
        mm.multiply(yminusX, q.yplusX)
        tt2d.multiply(p.t, q.t2d)
        zz2.multiply(p.z, q.z)
        zz2.add(zz2, zz2)

        this.x.subtract(pp, mm)
        this.y.add(pp, mm)
        this.z.subtract(zz2, tt2d)
        this.t.add(zz2, tt2d)
    }

    // addP3Ac 置 v = p + q（P3 + affineCached）。
    mut func addP3Ac(p: Point, q: AffineCached): Unit {
        var yplusX = Element()
        var yminusX = Element()
        var pp = Element()
        var mm = Element()
        var tt2d = Element()
        var z2 = Element()

        yplusX.add(p.y, p.x)
        yminusX.subtract(p.y, p.x)
        pp.multiply(yplusX, q.yplusX)
        mm.multiply(yminusX, q.yminusX)
        tt2d.multiply(p.t, q.t2d)
        z2.add(p.z, p.z)

        this.x.subtract(pp, mm)
        this.y.add(pp, mm)
        this.z.add(z2, tt2d)
        this.t.subtract(z2, tt2d)
    }

    // subP3Ac 置 v = p - q（符号翻转版加法）。
    mut func subP3Ac(p: Point, q: AffineCached): Unit {
        var yplusX = Element()
        var yminusX = Element()
        var pp = Element()
        var mm = Element()
        var tt2d = Element()
        var z2 = Element()

        yplusX.add(p.y, p.x)
        yminusX.subtract(p.y, p.x)
        pp.multiply(yplusX, q.yminusX)
        mm.multiply(yminusX, q.yplusX)
        tt2d.multiply(p.t, q.t2d)
        z2.add(p.z, p.z)

        this.x.subtract(pp, mm)
        this.y.add(pp, mm)
        this.z.subtract(z2, tt2d)
        this.t.add(z2, tt2d)
    }

    // double 置 v = 2p（P2 输入）。
    mut func double(p: ProjP2): Unit {
        var xx = Element()
        var yy = Element()
        var zz2 = Element()
        var xplusYsq = Element()

        xx.square(p.x)
        yy.square(p.y)
        zz2.square(p.z)
        zz2.add(zz2, zz2)
        xplusYsq.add(p.x, p.y)
        xplusYsq.square(xplusYsq)

        this.y.add(yy, xx)
        this.z.subtract(yy, xx)
        this.x.subtract(xplusYsq, this.y)
        this.t.subtract(zz2, this.z)
    }
}

struct ProjP2 {
    var x: Element = Element()
    var y: Element = Element()
    var z: Element = Element()

    mut func zero(): Unit {
        this.x.zero()
        this.y.one()
        this.z.one()
    }

    mut func fromP3(p: Point): Unit {
        this.x.set(p.x)
        this.y.set(p.y)
        this.z.set(p.z)
    }

    mut func fromP1xP1(p: ProjP1xP1): Unit {
        this.x.multiply(p.x, p.t)
        this.y.multiply(p.y, p.z)
        this.z.multiply(p.z, p.t)
    }
}

struct ProjCached {
    var yplusX: Element = Element()
    var yminusX: Element = Element()
    var z: Element = Element()
    var t2d: Element = Element()

    mut func zero(): Unit {
        this.yplusX.one()
        this.yminusX.one()
        this.z.one()
        this.t2d.zero()
    }

    // fromP3 从 P3 点构造缓存表示。
    mut func fromP3(p: Point): Unit {
        this.yplusX.add(p.y, p.x)
        this.yminusX.subtract(p.y, p.x)
        this.z.set(p.z)
        this.t2d.multiply(p.t, FE_D2)
    }

    // select 置 v = (cond==1 ? a : b)，逐字段常量时间。
    mut func select(a: ProjCached, b: ProjCached, cond: Int64): Unit {
        this.yplusX.select(a.yplusX, b.yplusX, cond)
        this.yminusX.select(a.yminusX, b.yminusX, cond)
        this.z.select(a.z, b.z, cond)
        this.t2d.select(a.t2d, b.t2d, cond)
    }

    // condNeg 在 cond=1 时取 v = -v（常量时间：条件交换 yplusX/yminusX，t2d 取负）。
    mut func condNeg(cond: Int64): Unit {
        let aCopy = this.yplusX
        let bCopy = this.yminusX
        this.yplusX.select(bCopy, aCopy, cond)
        this.yminusX.select(aCopy, bCopy, cond)
        let negT = this.t2d
        var negT2 = Element()
        negT2.negate(negT)
        this.t2d.select(negT2, this.t2d, cond)
    }
}

struct AffineCached {
    var yplusX: Element = Element()
    var yminusX: Element = Element()
    var t2d: Element = Element()

    mut func zero(): Unit {
        this.yplusX.one()
        this.yminusX.one()
        this.t2d.zero()
    }

    mut func fromP3(p: Point): Unit {
        this.yplusX.add(p.y, p.x)
        this.yminusX.subtract(p.y, p.x)
        this.t2d.multiply(p.t, FE_D2)
        var invZ = Element()
        invZ.invert(p.z)
        this.yplusX.multiply(this.yplusX, invZ)
        this.yminusX.multiply(this.yminusX, invZ)
        this.t2d.multiply(this.t2d, invZ)
    }

    mut func select(a: AffineCached, b: AffineCached, cond: Int64): Unit {
        this.yplusX.select(a.yplusX, b.yplusX, cond)
        this.yminusX.select(a.yminusX, b.yminusX, cond)
        this.t2d.select(a.t2d, b.t2d, cond)
    }

    mut func condNeg(cond: Int64): Unit {
        let aCopy = this.yplusX
        let bCopy = this.yminusX
        this.yplusX.select(bCopy, aCopy, cond)
        this.yminusX.select(aCopy, bCopy, cond)
        let negT = this.t2d
        var negT2 = Element()
        negT2.negate(negT)
        this.t2d.select(negT2, this.t2d, cond)
    }
}

struct Point {
    var x: Element = Element()
    var y: Element = Element()
    var z: Element = Element()
    var t: Element = Element()

    // set 置 v = u。
    mut func set(u: Point): Unit {
        this.x.set(u.x)
        this.y.set(u.y)
        this.z.set(u.z)
        this.t.set(u.t)
    }

    // copyOf 返回当前值的副本（mut func 内 this 不能作表达式，经此拷贝）。
    func copyOf(): Point {
        return this
    }

    // bytes 返回 v 按 RFC 8032 5.1.2 的规范 32 字节编码。
    // @OverflowWrapping 仅用于省去 UInt8(xSign) 的转换检查；本函数的位运算本身不会溢出。
    @OverflowWrapping
    func bytes(): Array<Byte> {
        checkPointInitialized(this, "receiver")
        var zInv = Element()
        zInv.invert(this.z)
        var x = Element()
        x.multiply(this.x, zInv)
        var y = Element()
        y.multiply(this.y, zInv)
        let out = y.bytes()
        let xSign = x.isNegative()
        out[31] = out[31] | (UInt8(xSign) << 7)
        return out
    }

    // setBytes 解码 32 字节编码的点，非法编码返回 false。
    // -x² + y² = 1 + dx²y² => x² = (y²-1)/(dy²+1)
    mut func setBytes(b: Array<Byte>): Bool {
        if (b.size != 32) {
            return false
        }
        var y = Element()
        y.setBytes(b)

        var one = Element()
        one.one()

        // u = y² - 1
        var y2 = Element()
        y2.square(y)
        var u = Element()
        u.subtract(y2, one)

        // v = d·y² + 1
        var vv = Element()
        vv.multiply(y2, FE_D)
        vv.add(vv, one)

        var xx = Element()
        let (_, wasSquare) = xx.sqrtRatio(u, vv)
        if (wasSquare == 0) {
            return false
        }

        // 符号位为 1 时取负平方根
        var xxNeg = Element()
        xxNeg.negate(xx)
        xx.select(xxNeg, xx, Int64(b[31] >> 7))

        this.x.set(xx)
        this.y.set(y)
        this.z.one()
        this.t.multiply(xx, y)
        return true
    }

    mut func fromP1xP1(p: ProjP1xP1): Unit {
        this.x.multiply(p.x, p.t)
        this.y.multiply(p.y, p.z)
        this.z.multiply(p.z, p.t)
        this.t.multiply(p.x, p.y)
    }

    mut func fromP2(p: ProjP2): Unit {
        this.x.multiply(p.x, p.z)
        this.y.multiply(p.y, p.z)
        this.z.square(p.z)
        this.t.multiply(p.x, p.y)
    }

    // add 置 v = p + q。
    mut func add(p: Point, q: Point): Unit {
        checkPointInitialized(p, "addend p")
        checkPointInitialized(q, "addend q")
        var qCached = ProjCached()
        qCached.fromP3(q)
        var result = ProjP1xP1()
        result.addP3Pc(p, qCached)
        this.fromP1xP1(result)
    }

    // subtract 置 v = p - q。
    mut func subtract(p: Point, q: Point): Unit {
        checkPointInitialized(p, "minuend p")
        checkPointInitialized(q, "subtrahend q")
        var qCached = ProjCached()
        qCached.fromP3(q)
        var result = ProjP1xP1()
        result.subP3Pc(p, qCached)
        this.fromP1xP1(result)
    }

    // negate 置 v = -p。
    mut func negate(p: Point): Unit {
        checkPointInitialized(p, "operand p")
        this.x.negate(p.x)
        this.y.set(p.y)
        this.z.set(p.z)
        this.t.negate(p.t)
    }

    // equal 返回 1 表示 v 与 u 等价。
    func equal(u: Point): Int64 {
        checkPointInitialized(this, "receiver")
        checkPointInitialized(u, "operand u")
        var t1 = Element()
        var t2 = Element()
        var t3 = Element()
        var t4 = Element()
        t1.multiply(this.x, u.z)
        t2.multiply(u.x, this.z)
        t3.multiply(this.y, u.z)
        t4.multiply(u.y, this.z)
        return t1.equal(t2) & t3.equal(t4)
    }

    // scalarBaseMult 置 v = x·B（恒定时间，B 为规范生成元）。
    mut func scalarBaseMult(x: Scalar): Unit {
        let table = basepointTable()
        let digits = x.signedRadix16()

        var multiple = AffineCached()
        var tmp1 = ProjP1xP1()
        var tmp2 = ProjP2()

        // 先累加奇数位
        this.set(IDENTITY)
        var i = 1
        while (i < 64) {
            multiple = table[i / 2].selectInto(digits[i])
            tmp1.addP3Ac(this.copyOf(), multiple)
            this.fromP1xP1(tmp1)
            i += 2
        }

        // 乘 16
        tmp2.fromP3(this.copyOf())
        tmp1.double(tmp2)
        tmp2.fromP1xP1(tmp1)
        tmp1.double(tmp2)
        tmp2.fromP1xP1(tmp1)
        tmp1.double(tmp2)
        tmp2.fromP1xP1(tmp1)
        tmp1.double(tmp2)
        this.fromP1xP1(tmp1)

        // 累加偶数位
        i = 0
        while (i < 64) {
            multiple = table[i / 2].selectInto(digits[i])
            tmp1.addP3Ac(this.copyOf(), multiple)
            this.fromP1xP1(tmp1)
            i += 2
        }
    }

    // scalarMult 置 v = x·q（恒定时间）。
    mut func scalarMult(x: Scalar, q: Point): Unit {
        checkPointInitialized(q, "base point q")
        var table = ProjLookupTable()
        table.fromP3(q)

        let digits = x.signedRadix16()

        var multiple = ProjCached()
        var tmp1 = ProjP1xP1()
        var tmp2 = ProjP2()
        multiple = table.selectInto(digits[63])

        this.set(IDENTITY)
        tmp1.addP3Pc(this.copyOf(), multiple)
        var i = 62
        while (i >= 0) {
            tmp2.fromP1xP1(tmp1)
            tmp1.double(tmp2)
            tmp2.fromP1xP1(tmp1)
            tmp1.double(tmp2)
            tmp2.fromP1xP1(tmp1)
            tmp1.double(tmp2)
            tmp2.fromP1xP1(tmp1)
            tmp1.double(tmp2)
            this.fromP1xP1(tmp1)
            multiple = table.selectInto(digits[i])
            tmp1.addP3Pc(this.copyOf(), multiple)
            i -= 1
        }
        this.fromP1xP1(tmp1)
    }

    // varTimeDoubleScalarBaseMult 置 v = a·A + b·B（耗时依赖输入，仅用于验签）。
    mut func varTimeDoubleScalarBaseMult(a: Scalar, pA: Point, b: Scalar): Unit {
        checkPointInitialized(pA, "point A")
        var aTable = NafLookupTable5()
        aTable.fromP3(pA)
        let basepointNaf = basepointNafTable()
        let aNaf = a.nonAdjacentForm(5)
        let bNaf = b.nonAdjacentForm(8)

        // 找首个非零系数
        var i = 255
        while (i >= 0) {
            if (aNaf[i] != 0 || bNaf[i] != 0) {
                break
            }
            i -= 1
        }

        var multA = ProjCached()
        var multB = AffineCached()
        var tmp1 = ProjP1xP1()
        var tmp2 = ProjP2()
        tmp2.zero()

        while (i >= 0) {
            tmp1.double(tmp2)

            if (aNaf[i] > 0) {
                this.fromP1xP1(tmp1)
                multA = aTable.selectInto(aNaf[i])
                tmp1.addP3Pc(this.copyOf(), multA)
            } else if (aNaf[i] < 0) {
                this.fromP1xP1(tmp1)
                multA = aTable.selectInto(-aNaf[i])
                tmp1.subP3Pc(this.copyOf(), multA)
            }

            if (bNaf[i] > 0) {
                this.fromP1xP1(tmp1)
                multB = basepointNaf.selectInto(bNaf[i])
                tmp1.addP3Ac(this.copyOf(), multB)
            } else if (bNaf[i] < 0) {
                this.fromP1xP1(tmp1)
                multB = basepointNaf.selectInto(-bNaf[i])
                tmp1.subP3Ac(this.copyOf(), multB)
            }

            tmp2.fromP1xP1(tmp1)
            i -= 1
        }

        this.fromP2(tmp2)
    }
}

// ==================== 查找表 ====================

// 变基、恒定时间标量乘的动态查找表。
struct ProjLookupTable {
    var points: Array<ProjCached> = Array<ProjCached>(8, repeat: ProjCached())

    // fromP3 构造表 points[i] = (i+1)·Q，即 Q..8Q。
    mut func fromP3(q: Point): Unit {
        var first = this.points[0]
        first.fromP3(q)
        this.points[0] = first
        var tmpP3 = Point()
        var tmpP1xP1 = ProjP1xP1()
        for (i in 0..7) {
            tmpP1xP1.addP3Pc(q, this.points[i])
            tmpP3.fromP1xP1(tmpP1xP1)
            var next = this.points[i + 1]
            next.fromP3(tmpP3)
            this.points[i + 1] = next
        }
    }

    // selectInto 返回 x·Q，-8 <= x <= 8（常量时间）。
    // @OverflowWrapping：使 Int64→UInt8 转换成为无检查截断。默认模式下该转换带
    // `cmp #255; b.hi` 范围检查，而 xabs 是秘密标量的 digit 绝对值；xabs ∈ [0,8] 恒在
    // 范围内，截断与检查结果相同，但消除了分支。
    @OverflowWrapping
    func selectInto(x: Int64): ProjCached {
        var xmask = x >> 7 // Int64 算术移位：x<0 时为 -1
        let xabs = UInt8((x + xmask) ^ xmask) // |x|
        var dest = ProjCached()
        dest.zero()
        for (j in 1..=8) {
            let cond = ctByteEq(xabs, UInt8(j))
            dest.select(this.points[j - 1], dest, cond)
        }
        dest.condNeg(xmask & 1)
        return dest
    }
}

// 固定基、恒定时间标量乘的预计算表。
struct AffineLookupTable {
    var points: Array<AffineCached> = Array<AffineCached>(8, repeat: AffineCached())

    mut func fromP3(q: Point): Unit {
        var first = this.points[0]
        first.fromP3(q)
        this.points[0] = first
        var tmpP3 = Point()
        var tmpP1xP1 = ProjP1xP1()
        for (i in 0..7) {
            tmpP1xP1.addP3Ac(q, this.points[i])
            tmpP3.fromP1xP1(tmpP1xP1)
            var next = this.points[i + 1]
            next.fromP3(tmpP3)
            this.points[i + 1] = next
        }
    }

    // @OverflowWrapping 的理由同 ProjLookupTable.selectInto：消除 UInt8(xabs) 的范围检查分支。
    @OverflowWrapping
    func selectInto(x: Int64): AffineCached {
        var xmask = x >> 7
        let xabs = UInt8((x + xmask) ^ xmask)
        var dest = AffineCached()
        dest.zero()
        for (j in 1..=8) {
            let cond = ctByteEq(xabs, UInt8(j))
            dest.select(this.points[j - 1], dest, cond)
        }
        dest.condNeg(xmask & 1)
        return dest
    }
}

// 变基、变时标量乘的 NAF 查找表（宽 5）。
struct NafLookupTable5 {
    var points: Array<ProjCached> = Array<ProjCached>(8, repeat: ProjCached())

    // fromP3 构造表 points[i] = (2i+1)·Q，即 Q, 3Q, ..., 15Q。
    mut func fromP3(q: Point): Unit {
        var first = this.points[0]
        first.fromP3(q)
        this.points[0] = first
        var q2 = Point()
        q2.add(q, q)
        var tmpP3 = Point()
        var tmpP1xP1 = ProjP1xP1()
        for (i in 0..7) {
            tmpP1xP1.addP3Pc(q2, this.points[i])
            tmpP3.fromP1xP1(tmpP1xP1)
            var next = this.points[i + 1]
            next.fromP3(tmpP3)
            this.points[i + 1] = next
        }
    }

    // selectInto 返回奇数 x·Q，0 < x < 2^4（变时）。
    func selectInto(x: Int64): ProjCached {
        return this.points[x / 2]
    }
}

// 固定基、变时标量乘的 NAF 查找表（宽 8）。
struct NafLookupTable8 {
    var points: Array<AffineCached> = Array<AffineCached>(64, repeat: AffineCached())

    mut func fromP3(q: Point): Unit {
        var first = this.points[0]
        first.fromP3(q)
        this.points[0] = first
        var q2 = Point()
        q2.add(q, q)
        var tmpP3 = Point()
        var tmpP1xP1 = ProjP1xP1()
        for (i in 0..63) {
            tmpP1xP1.addP3Ac(q2, this.points[i])
            tmpP3.fromP1xP1(tmpP1xP1)
            var next = this.points[i + 1]
            next.fromP3(tmpP3)
            this.points[i + 1] = next
        }
    }

    // selectInto 返回奇数 x·Q，0 < x < 2^7（变时）。
    func selectInto(x: Int64): AffineCached {
        return this.points[x / 2]
    }
}

// ==================== 基点预计算表（不可变） ====================
//
// 两张表在包初始化阶段（main 之前、运行时单线程顺序执行）急切构建为不可变 let，
// 之后只读。热路径无锁、无可变共享状态，并发签名/验签不存在初始化竞争。
// 替代了原先的 `var cache: ?T` 惰性方案——那种写法在多线程首次并发调用时
// 会因 Option 的 tag+payload 非原子写入而读到撕裂状态。

func buildBasepointTable(): Array<AffineLookupTable> {
    // 第 i 张表由 256^i·B 生成（Go basepointTable 同构）
    let tables = ArrayList<AffineLookupTable>()
    var p = GENERATOR
    for (_ in 0..32) {
        var t = AffineLookupTable()
        t.fromP3(p)
        tables.add(t)
        for (_ in 0..8) {
            let tmp = p
            p.add(tmp, tmp)
        }
    }
    return tables.toArray()
}

func buildBasepointNafTable(): NafLookupTable8 {
    var t = NafLookupTable8()
    t.fromP3(GENERATOR)
    return t
}

let BASEPOINT_TABLE: Array<AffineLookupTable> = buildBasepointTable()
let BASEPOINT_NAF_TABLE: NafLookupTable8 = buildBasepointNafTable()

func basepointTable(): Array<AffineLookupTable> {
    return BASEPOINT_TABLE
}

func basepointNafTable(): NafLookupTable8 {
    return BASEPOINT_NAF_TABLE
}
