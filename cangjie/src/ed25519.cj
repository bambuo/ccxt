/*
 * Ed25519 签名高层接口（纯 Ed25519，RFC 8032 兼容）。
 * 移植自 Go 标准库 crypto/internal/fips140/ed25519（BSD-3-Clause）。
 *
 * 提供通用的高安全性 Ed25519 签名能力。
 */

package ccxt

let SEED_SIZE: Int64 = 32
let PUBLIC_KEY_SIZE: Int64 = 32
let PRIVATE_KEY_SIZE: Int64 = 64
let SIGNATURE_SIZE: Int64 = 64

public struct PrivateKey {
    public var seed: Array<Byte> = Array<Byte>(32, repeat: 0)
    public var publicKey: Array<Byte> = Array<Byte>(32, repeat: 0)
    var s: Scalar = Scalar()
    public var prefix: Array<Byte> = Array<Byte>(32, repeat: 0)

    // destroy 尽力擦除密钥材料：逐字节清零 seed / prefix / publicKey，标量 limb 原地置零。
    // 用完后立即调用，缩短秘密在内存中的驻留时间（prefix 泄漏 ⇒ nonce 可重算 ⇒ 私钥可反解）。
    //
    // 局限（务必知悉）：
    //   - Scalar 为 4 个 UInt64 字段的值类型 struct，`this.s = Scalar()` 是原地覆写，
    //     私钥标量本身可被确实擦除；
    //   - struct 为值语义：传参/赋值产生的副本各自持有同一数组的引用，对任一副本调用
    //     destroy 都会清零这些数组；但若调用方曾把 PrivateKey 拷贝到别的局部变量且未对
    //     该副本调用 destroy，副本里的标量值（4 个 UInt64）仍留在栈/寄存器中；
    //   - 这是"尽力而为"的擦除，不是保证擦除。
    public mut func destroy(): Unit {
        for (i in 0..this.seed.size) {
            this.seed[i] = 0
        }
        for (i in 0..this.prefix.size) {
            this.prefix[i] = 0
        }
        for (i in 0..this.publicKey.size) {
            this.publicKey[i] = 0
        }
        this.s = Scalar()
    }
}

// sha512Of 计算 SHA-512 摘要（crypto.cj 的纯仓颉实现）。
func sha512Of(data: Array<Byte>): Array<Byte> {
    return sha512Core(data, 64)
}

func sliceBytes(x: Array<Byte>, off: Int64, len: Int64): Array<Byte> {
    let out = Array<Byte>(len, repeat: 0)
    for (i in 0..len) {
        out[i] = x[off + i]
    }
    return out
}

func concatBytes(a: Array<Byte>, b: Array<Byte>): Array<Byte> {
    let out = Array<Byte>(a.size + b.size, repeat: 0)
    for (i in 0..a.size) {
        out[i] = a[i]
    }
    for (i in 0..b.size) {
        out[a.size + i] = b[i]
    }
    return out
}

// newKeyFromSeed 从 32 字节 seed 推导私钥（RFC 8032 的私钥即 seed）。
public func newKeyFromSeed(seed: Array<Byte>): ?PrivateKey {
    if (seed.size != SEED_SIZE) {
        return None
    }
    let h = sha512Of(seed)
    var s = Scalar()
    if (!s.setBytesWithClamping(sliceBytes(h, 0, 32))) {
        return None
    }
    var A = Point()
    A.scalarBaseMult(s)
    var priv = PrivateKey()
    priv.seed = sliceBytes(seed, 0, SEED_SIZE)
    priv.publicKey = A.bytes()
    priv.s = s
    priv.prefix = sliceBytes(h, 32, 32)
    return Some(priv)
}

// newPrivateKey 解析 64 字节（seed||pub）形式的私钥。
public func newPrivateKey(privBytes: Array<Byte>): ?PrivateKey {
    if (privBytes.size != PRIVATE_KEY_SIZE) {
        return None
    }
    // 与 Go 一致：不反解公钥点（省 20% 签名耗时），签名不需要公钥的点形式
    let h = sha512Of(sliceBytes(privBytes, 0, 32))
    var s = Scalar()
    if (!s.setBytesWithClamping(sliceBytes(h, 0, 32))) {
        return None
    }
    var priv = PrivateKey()
    priv.seed = sliceBytes(privBytes, 0, 32)
    priv.publicKey = sliceBytes(privBytes, 32, 32)
    priv.s = s
    priv.prefix = sliceBytes(h, 32, 32)
    return Some(priv)
}

// sign 用 priv 对 message 签名，返回 64 字节签名（R || S）。
//
// Throws:
// IllegalArgumentException - 内部错误：SHA-512 摘要长度异常（固定 64 字节输入下不会发生）
public func sign(priv: PrivateKey, message: Array<Byte>): Array<Byte> {
    // r = SHA-512(prefix || M) mod L
    var r = Scalar()
    let okR = r.setUniformBytes(sha512Of(concatBytes(priv.prefix, message)))
    if (!okR) {
        throw IllegalArgumentException("ed25519: internal error: bad r digest")
    }

    // R = r·B
    var R = Point()
    R.scalarBaseMult(r)

    // k = SHA-512(R || A || M) mod L
    var k = Scalar()
    let okK = k.setUniformBytes(sha512Of(concatBytes(concatBytes(R.bytes(), priv.publicKey), message)))
    if (!okK) {
        throw IllegalArgumentException("ed25519: internal error: bad k digest")
    }

    // S = (r + k·s) mod L
    var S = Scalar()
    S.multiplyAdd(k, priv.s, r)

    let sig = Array<Byte>(SIGNATURE_SIZE, repeat: 0)
    let rb = R.bytes()
    let sb = S.bytes()
    for (i in 0..32) {
        sig[i] = rb[i]
        sig[32 + i] = sb[i]
    }
    return sig
}

// verify 校验 sig 是否为 publicKey 对 message 的合法签名。
public func verify(publicKey: Array<Byte>, message: Array<Byte>, sig: Array<Byte>): Bool {
    if (publicKey.size != PUBLIC_KEY_SIZE || sig.size != SIGNATURE_SIZE) {
        return false
    }
    // S 的规范检查：高 3 bit 必须为 0
    if ((sig[63] & 224) != 0) {
        return false
    }
    var A = Point()
    if (!A.setBytes(publicKey)) {
        return false
    }

    // k = SHA-512(R || A || M) mod L
    var k = Scalar()
    if (!k.setUniformBytes(sha512Of(concatBytes(concatBytes(sliceBytes(sig, 0, 32), publicKey), message)))) {
        return false
    }

    var S = Scalar()
    if (!S.setCanonicalBytes(sliceBytes(sig, 32, 32))) {
        return false
    }

    // [S]B = R + [k]A --> [k](-A) + [S]B = R
    var minusA = Point()
    minusA.negate(A)
    var R = Point()
    R.varTimeDoubleScalarBaseMult(k, minusA, S)

    return constantTimeEqual(sliceBytes(sig, 0, 32), R.bytes()) == 1
}
