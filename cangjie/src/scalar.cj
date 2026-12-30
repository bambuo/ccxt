/*
 * mod L 标量算术，L = 2^252 + 27742317777372353535851937790883648493，为 edwards25519 群的素阶。
 *
 * ============================ 恒定时间声明 ============================
 * Scalar 层已是恒定时间实现：
 *   - mod L 的加、减、乘、Montgomery 域转换、字节序列化/反序列化，全部由 fiat-crypto
 *     生成并经形式化验证的直线代码完成（fiat_scalar.cj，tools/translate_fiat.py 机械
 *     翻译自 Go 标准库 crypto/internal/fips140/edwards25519/scalar_fiat.go）；
 *   - Go 的 bits.Mul64/Add64/Sub64 由 scMul64/scAdd64/scSub64 替代，三者均为无分支位运算；
 *   - 不使用 std.math.numeric.BigInt（其 %、*、toBytes 耗时随值变化）。
 * 因此私钥标量 s 与每次签名的 nonce r 不再经过任何随值变时的运算。
 *
 * 复查方法（任何改动后必须重跑）：按下一个符号地址截取函数反汇编，用含
 * b.hs/lo/hi/ls 的正则统计条件分支并排除 cmp sp 栈探测——fiat* 与 sc* 函数应为 0。
 * 允许存在且与数据无关的分支：数组边界检查（常量或循环变量索引）、输入长度检查、
 * setCanonicalBytes 末尾"是否已归约"的判断（其减法链本身恒定时间，且该入口仅用于验签的公开 S）。
 * ============================================================================
 */

package ccxt

// scMul64 返回 (hi, lo) = a * b 的 128 位积，对应 Go bits.Mul64。复用 field.cj 的无分支 mul64。
@OverflowWrapping
func scMul64(a: UInt64, b: UInt64): (UInt64, UInt64) {
    let p = mul64(a, b)
    return (p.hi, p.lo)
}

// scAdd64 返回 (sum, carry) = a + b + c，对应 Go bits.Add64。
// 32 位分块，进位用 ">> 32" 提取，全程无分支（禁止写成 if (x < y) 判断进位，见 mul64 注释）。
@OverflowWrapping
func scAdd64(a: UInt64, b: UInt64, c: UInt64): (UInt64, UInt64) {
    let lo = (a & 0xFFFFFFFF) + (b & 0xFFFFFFFF) + c
    let hi = (a >> 32) + (b >> 32) + (lo >> 32)
    return (((hi & 0xFFFFFFFF) << 32) | (lo & 0xFFFFFFFF), hi >> 32)
}

// scSub64 返回 (diff, borrow) = a - b - c，对应 Go bits.Sub64。
// 回绕时高 32 位（或 bit 63）全为 1，借此无分支地取出借位；c 为 0/1。
@OverflowWrapping
func scSub64(a: UInt64, b: UInt64, c: UInt64): (UInt64, UInt64) {
    let lo = (a & 0xFFFFFFFF) - (b & 0xFFFFFFFF) - c
    let bLo = (lo >> 32) & 1
    let hi = (a >> 32) - (b >> 32) - bLo
    return (((hi & 0xFFFFFFFF) << 32) | (lo & 0xFFFFFFFF), (hi >> 63) & 1)
}

// scalarIsReduced 判断 32 字节 LE 编码的标量是否 < L（对应 Go 的 isReduced）。
// 做常量时间减法链 (L-1) - s：末位有借位 <=> s > L-1 <=> s >= L。
// 注意操作数顺序：被减数必须是 L-1 的 limb，写反会把 0 判成非规范、把 >= L 的放行。
@OverflowWrapping
func scalarIsReduced(s: Array<Byte>): Bool {
    let (_, b0) = scSub64(SCALAR_L_MINUS_1[0], leU64(s, 0), 0)
    let (_, b1) = scSub64(SCALAR_L_MINUS_1[1], leU64(s, 8), b0)
    let (_, b2) = scSub64(SCALAR_L_MINUS_1[2], leU64(s, 16), b1)
    let (_, b3) = scSub64(SCALAR_L_MINUS_1[3], leU64(s, 24), b2)
    return b3 == 0
}

struct Scalar {
    // Montgomery 域 4×64-bit limb（fiat-crypto 约定），值 = l0 + l1·2^64 + l2·2^128 + l3·2^192，均 < L。
    // 零值合法，表示 0。
    var l0: UInt64 = 0
    var l1: UInt64 = 0
    var l2: UInt64 = 0
    var l3: UInt64 = 0

    // copyOf 返回当前值的副本（mut func 内 this 不能作表达式，经此拷贝）。
    func copyOf(): Scalar {
        return this
    }

    func toArr(): Array<UInt64> {
        return [this.l0, this.l1, this.l2, this.l3]
    }

    mut func fromArr(a: Array<UInt64>): Unit {
        this.l0 = a[0]
        this.l1 = a[1]
        this.l2 = a[2]
        this.l3 = a[3]
    }

    static func fromArray(a: Array<UInt64>): Scalar {
        var s = Scalar()
        s.fromArr(a)
        return s
    }

    // set 置 s = x。
    mut func set(x: Scalar): Unit {
        this.l0 = x.l0
        this.l1 = x.l1
        this.l2 = x.l2
        this.l3 = x.l3
    }

    // add 置 s = x + y mod L。
    mut func add(x: Scalar, y: Scalar): Unit {
        let out = Array<UInt64>(4, repeat: 0)
        fiatScalarAdd(out, x.toArr(), y.toArr())
        this.fromArr(out)
    }

    // subtract 置 s = x - y mod L。
    mut func subtract(x: Scalar, y: Scalar): Unit {
        let out = Array<UInt64>(4, repeat: 0)
        fiatScalarSub(out, x.toArr(), y.toArr())
        this.fromArr(out)
    }

    // multiply 置 s = x·y mod L。
    mut func multiply(x: Scalar, y: Scalar): Unit {
        let out = Array<UInt64>(4, repeat: 0)
        fiatScalarMul(out, x.toArr(), y.toArr())
        this.fromArr(out)
    }

    // negate 置 s = -x mod L。
    mut func negate(x: Scalar): Unit {
        let out = Array<UInt64>(4, repeat: 0)
        fiatScalarOpp(out, x.toArr())
        this.fromArr(out)
    }

    // multiplyAdd 置 s = x·y + z mod L。
    mut func multiplyAdd(x: Scalar, y: Scalar, z: Scalar): Unit {
        let zCopy = z
        this.multiply(x, y)
        this.add(this.copyOf(), zCopy)
    }

    // setShortBytes 置 s 为 x（< 32 字节 LE 整数，值 < L）的 Montgomery 表示。
    mut func setShortBytes(x: Array<Byte>): Unit {
        let buf = Array<Byte>(32, repeat: 0)
        for (i in 0..x.size) {
            buf[i] = x[i]
        }
        let nm = Array<UInt64>(4, repeat: 0)
        fiatScalarFromBytes(nm, buf)
        let m = Array<UInt64>(4, repeat: 0)
        fiatScalarToMontgomery(m, nm)
        this.fromArr(m)
    }

    // setUniformBytes 置 s = x mod L，x 为 64 字节 little-endian；长度错误返回 false。
    // 把 512 位的 x 拆成 a + b·2^168 + c·2^336 三段（各 < 2^168 < L），用预计算的
    // 2^168、2^336 Montgomery 常量做两次乘加完成归约。
    mut func setUniformBytes(x: Array<Byte>): Bool {
        if (x.size != 64) {
            return false
        }
        this.setShortBytes(sliceBytes(x, 0, 21))
        var t = Scalar()
        t.setShortBytes(sliceBytes(x, 21, 21))
        t.multiply(t.copyOf(), Scalar.fromArray(SCALAR_TWO168))
        this.add(this.copyOf(), t)
        t.setShortBytes(sliceBytes(x, 42, 22))
        t.multiply(t.copyOf(), Scalar.fromArray(SCALAR_TWO336))
        this.add(this.copyOf(), t)
        return true
    }

    // setBytesWithClamping 按 RFC 8032 5.1.5 剪枝（clamp）后取模：
    //   清 bit0..2；清 bit254、bit255 后再置 bit254（Go 版 wideBytes[0]&=248, [31]&=63, [31]|=64）
    mut func setBytesWithClamping(x: Array<Byte>): Bool {
        if (x.size != 32) {
            return false
        }
        let wide = Array<Byte>(64, repeat: 0)
        for (i in 0..32) {
            wide[i] = x[i]
        }
        wide[0] = wide[0] & 248
        wide[31] = wide[31] & 63
        wide[31] = wide[31] | 64
        return this.setUniformBytes(wide)
    }

    // setCanonicalBytes 置 s = x（32 字节 LE）；非规范（>= L）返回 false 且不改变 s。
    mut func setCanonicalBytes(x: Array<Byte>): Bool {
        if (x.size != 32) {
            return false
        }
        if (!scalarIsReduced(x)) {
            return false
        }
        let nm = Array<UInt64>(4, repeat: 0)
        fiatScalarFromBytes(nm, x)
        let m = Array<UInt64>(4, repeat: 0)
        fiatScalarToMontgomery(m, nm)
        this.fromArr(m)
        return true
    }

    // bytes 返回 s 的规范 32 字节 little-endian 编码。
    func bytes(): Array<Byte> {
        let nm = Array<UInt64>(4, repeat: 0)
        fiatScalarFromMontgomery(nm, this.toArr())
        let out = Array<Byte>(32, repeat: 0)
        fiatScalarToBytes(out, nm)
        return out
    }

    // equal 返回 1 表示 s 与 t 相等（常量时间）。
    // @OverflowWrapping：消除 Int64(UInt64) 转换插入的范围检查分支（操作数已 & 1，回绕不影响结果）。
    @OverflowWrapping
    func equal(t: Scalar): Int64 {
        let diff = Array<UInt64>(4, repeat: 0)
        fiatScalarSub(diff, this.toArr(), t.toArr())
        return 1 - Int64(fiatScalarNonzero(diff) & 1)
    }

    // signedRadix16 返回有符号 16 进制 digit 展开（恒定时间标量乘用）。
    //
    // 不做 Go 原版的 `if b[31] > 127 { panic }` 检查：Scalar 的全部构造路径（setUniformBytes /
    // setBytesWithClamping 均经 mod L，setCanonicalBytes 拒绝 >= L）保证 n < L < 2^253，
    // 故 b[31] <= 0x10 恒成立；而该检查在二进制里是一个以秘密字节为条件的分支，
    // 即便方向恒定也不如直接去掉干净。
    //
    // @OverflowWrapping：本函数处理私钥 s 与 nonce r，必须无任何以秘密为条件的分支。
    // 不加注解时编译器会为 Int64(b[i] & 15) 的转换以及 digits 的加减插入范围/溢出检查分支
    // （反汇编表现为 cmp x8, #Int64Max; b.hi 与 cset vs; tbnz），其条件是秘密字节的函数；
    // digit 全部落在 [-8, 16]，回绕语义下结果不变。
    @OverflowWrapping
    func signedRadix16(): Array<Int64> {
        let b = this.bytes()
        var digits = Array<Int64>(64, repeat: 0)

        // 无符号 16 进制 digit
        for (i in 0..32) {
            digits[2 * i] = Int64(b[i] & 15)
            digits[2 * i + 1] = Int64((b[i] >> 4) & 15)
        }

        // 重中心化：digit ∈ [-8, 8]
        for (i in 0..63) {
            let carry = (digits[i] + 8) >> 4
            digits[i] = digits[i] - (carry << 4)
            digits[i + 1] = digits[i + 1] + carry
        }
        return digits
    }

    // nonAdjacentForm 返回宽 w 的 NAF（变时标量乘用），w 取 2..8。
    // 仅用于验签（公开数据），且含 UInt64 左移丢高位，显式声明回绕语义。
    //
    // Throws:
    // IllegalArgumentException - w 不在 2..8 范围内
    @OverflowWrapping
    func nonAdjacentForm(w: Int64): Array<Int64> {
        let b = this.bytes()
        if (w < 2 || w > 8) {
            throw IllegalArgumentException("w must be between 2 and 8")
        }

        var naf = Array<Int64>(256, repeat: 0)
        var digits = Array<UInt64>(5, repeat: 0)
        for (i in 0..4) {
            digits[i] = leU64(b, i * 8)
        }

        let width = UInt64(1) << w
        let windowMask = width - 1

        var pos = 0
        var carry = UInt64(0)
        while (pos < 256) {
            let indexU64 = pos / 64
            let indexBit = pos % 64
            var bitBuf = UInt64(0)
            if (indexBit < 64 - w) {
                bitBuf = digits[indexU64] >> indexBit
            } else {
                // indexBit >= 64-w > 0，移位量 64-indexBit < w <= 8 安全
                bitBuf = (digits[indexU64] >> indexBit) | (digits[1 + indexU64] << (64 - indexBit))
            }
            let window = carry + (bitBuf & windowMask)

            if ((window & 1) == 0) {
                // 偶数窗口保留进位继续
                pos += 1
                continue
            }

            if (window < width / 2) {
                carry = 0
                naf[pos] = Int64(window)
            } else {
                carry = 1
                naf[pos] = Int64(window) - Int64(width)
            }
            pos += w
        }
        return naf
    }
}
