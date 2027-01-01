// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Decimal-string arithmetic on the Precise interface the generated exchanges call
// (`Precise.stringMul(a, b)` & co). Integer digit-array port of the TS core: exact for the
// add/sub/mul/div-with-precision operations ccxt relies on for prices and amounts.

package ccxt

import std.collection.*
import std.math.numeric.BigInt

/** Rounding / counting mode constants (ts/src/base/functions/number.ts). */
public const TRUNCATE: Int64 = 0
public const ROUND: Int64 = 1
public const ROUND_UP: Int64 = 2
public const ROUND_DOWN: Int64 = 3
public const DECIMAL_PLACES: Int64 = 2
public const SIGNIFICANT_DIGITS: Int64 = 3
public const TICK_SIZE: Int64 = 4
public const NO_PADDING: Int64 = 5
public const PAD_WITH_ZERO: Int64 = 6

public class Precise {
    /** Decimal value from a string (exponent spellings go through one Float64 round-trip). */
    public init(s: ?String) {
        if (let Some(text) <- s) {
            let expanded = ExpandScientificString(text)
            this.value = Some(expanded)
            this.decimals = Float64(Precise.fractionOf(this.value))
            return
        }
        this.value = None
    }

    /** The wrapped decimal string (None carries TS `undefined`). */
    public var value: ?String = None

    public func toString(): String {
        this.value ?? ""
    }

    static func parts(s: ?String): (ArrayList<Int64>, Int64, Bool) {
        // digits (no dot), scale (#fraction digits), negative
        let digits = ArrayList<Int64>()
        var scale: Int64 = 0
        var negative = false
        if (let Some(rawText) <- s) {
            let text = ExpandScientificString(rawText)
            var seenDot = false
            var anyDigit = false
            for (b in text.toArray()) {
                if (b == b'-') {
                    negative = true
                } else if (b == b'+') {
                    continue
                } else if (b == b'.') {
                    seenDot = true
                } else if (b >= b'0' && b <= b'9') {
                    digits.add(Int64(b - b'0'))
                    if (seenDot) { scale += 1 }
                    anyDigit = true
                }
            }
            if (!anyDigit) { return (ArrayList<Int64>([0]), 0, false) }
        } else {
            return (ArrayList<Int64>([0]), 0, false)
        }
        Precise.trimLeft(digits)
        if (digits.size == 1 && digits[0] == 0) {
            return (digits, 0, false)
        }
        return (digits, scale, negative)
    }

    static func trimLeft(digits: ArrayList<Int64>): Unit {
        while (digits.size > 1 && digits[0] == 0) {
            digits.remove(at: 0)
        }
    }

    static func toStringOf(digits: ArrayList<Int64>, scale: Int64, negative: Bool): String {
        var out = StringBuilder()
        if (negative && !(digits.size == 1 && digits[0] == 0)) {
            out.append("-")
        }
        if (scale < 0) {
            // TS Precise.toString for negative decimals: append (-decimals) zeros.
            if (digits.size == 1 && digits[0] == 0) { return "0" }
            for (d in digits) {
                out.append(d.toString())
            }
            var k = scale
            while (k < 0) {
                out.append("0")
                k += 1
            }
            return out.toString()
        }
        var i = 0
        let intCount = digits.size - scale
        if (intCount <= 0) {
            out.append("0.")
            while (i < -intCount) {
                out.append("0")
                i += 1
            }
            i = 0
        }
        while (i < digits.size) {
            if (i == intCount && intCount > 0) {
                out.append(".")
            }
            out.append(digits[i].toString())
            i += 1
        }
        var text = out.toString()
        // Trim trailing fraction zeros, then a dangling dot.
        if (text.jsIndexOf(".") >= 0) {
            while (text.size > 0 && text.toArray()[text.size - 1] == b'0') {
                text = text[0..text.size - 1]
            }
            if (text.size > 0 && text.toArray()[text.size - 1] == b'.') {
                text = text[0..text.size - 1]
            }
        }
        if (text == "" || text == "-") { return "0" }
        text
    }

    static func compare(a: ?String, b: ?String): Int64 {
        let (ad, ascale, aneg) = Precise.parts(a)
        let (bd, bscale, bneg) = Precise.parts(b)
        if (aneg != bneg) {
            if (aneg) { return -1 }
            return 1
        }
        // Align both operands to the wider scale, then compare equal-length digit arrays.
        let width: Int64 = if (ascale > bscale) { ascale } else { bscale }
        let ap = Precise.rescale(ad, ascale, width)
        let bp = Precise.rescale(bd, bscale, width)
        Precise.trimLeft(ap)
        Precise.trimLeft(bp)
        let cmp = Precise.compareDigits(ap, bp)
        if (aneg) { return -cmp }
        cmp
    }

    static func rescale(digits: ArrayList<Int64>, from: Int64, to: Int64): ArrayList<Int64> {
        let out = ArrayList<Int64>(digits)
        var i = from
        while (i < to) {
            out.add(0)
            i += 1
        }
        Precise.trimLeft(out)
        out
    }

    public static func stringAdd(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        let (ad, ascale, aneg) = Precise.parts(a)
        let (bd, bscale, bneg) = Precise.parts(b)
        var width = ascale
        if (bscale > width) { width = bscale }
        let ap = Precise.rescale(ad, ascale, width)
        let bp = Precise.rescale(bd, bscale, width)
        if (aneg == bneg) {
            let sum = Precise.addDigits(ap, bp)
            return Some(Precise.toStringOf(sum, width, aneg))
        }
        let cmp = Precise.compareDigits(ap, bp)
        if (cmp == 0) { return Some("0") }
        if (cmp > 0) {
            return Some(Precise.toStringOf(Precise.subDigits(ap, bp), width, aneg))
        }
        Some(Precise.toStringOf(Precise.subDigits(bp, ap), width, bneg))
    }

    public static func stringSub(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        if (let Some(bs) <- b) {
            if (bs.size > 0 && bs.toArray()[0] == b'-') {
                return Precise.stringAdd(a, bs[1..bs.size])
            }
            return Precise.stringAdd(a, "-" + bs)
        }
        a
    }

    public static func stringMul(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        let (ad, _, aneg) = Precise.parts(a)
        let (bd, _, bneg) = Precise.parts(b)
        let width = Precise.fractionOf(a) + Precise.fractionOf(b)
        let product = ArrayList<Int64>()
        var i = 0
        while (i < ad.size + bd.size) {
            product.add(0)
            i += 1
        }
        var ai = ad.size - 1
        while (ai >= 0) {
            var carry: Int64 = 0
            var bi = bd.size - 1
            while (bi >= 0 || carry != 0) {
                let cur = product[ai + bi + 1] + carry
                if (bi >= 0) {
                    product[ai + bi + 1] = (cur + ad[ai] * bd[bi]) % 10
                    carry = (cur + ad[ai] * bd[bi]) / 10
                } else {
                    product[ai + bi + 1] = cur % 10
                    carry = cur / 10
                }
                bi -= 1
            }
            ai -= 1
        }
        Precise.trimLeft(product)
        Some(Precise.toStringOf(product, width, aneg != bneg))
    }

    static func digitsString(digits: ArrayList<Int64>): String {
        let out = StringBuilder()
        for (d in digits) {
            out.append(d.toString())
        }
        out.toString()
    }

    static func pow10String(n: Int64): String {
        let out = StringBuilder()
        out.append("1")
        var i = 0
        while (i < n) {
            out.append("0")
            i += 1
        }
        out.toString()
    }

    public static func stringDiv(a: ?String, b: ?String, precision: Int64): ?String {
        // TS `Precise.div`: scale the numerator so the quotient carries `precision` decimals,
        // then truncate with arbitrary-precision integer division (BigInt port).
        if (a.isNone() || b.isNone()) { return None }
        let (ad, ascale, aneg) = Precise.parts(a)
        let (bd, bscale, bneg) = Precise.parts(b)
        let bdNonZero = !(bd.size == 1 && bd[0] == 0)
        if (!bdNonZero) { return None }
        var p = precision
        let aZero = ad.size == 1 && ad[0] == 0
        if (aZero) { return Some("0") }
        let bigA = BigInt.parse(Precise.digitsString(ad), radix: 10)
        let bigB = BigInt.parse(Precise.digitsString(bd), radix: 10)
        let distance = p - ascale + bscale
        var numerator = bigA
        var denominator = bigB
        if (distance > 0) {
            numerator = numerator * BigInt.parse(Precise.pow10String(distance), radix: 10)
        } else if (distance < 0) {
            denominator = denominator * BigInt.parse(Precise.pow10String(-distance), radix: 10)
        }
        let quotient = numerator / denominator
        let raw = quotient.toString()
        let digits = ArrayList<Int64>()
        for (b in raw.toArray()) {
            if (b >= b'0' && b <= b'9') {
                digits.add(Int64(b - b'0'))
            }
        }
        if (digits.size == 0) { digits.add(0) }
        Precise.trimLeft(digits)
        Some(Precise.toStringOf(digits, p, aneg != bneg))
    }

    static func digitsOf(n: Int64): ArrayList<Int64> {
        let out = ArrayList<Int64>()
        var v = n
        if (v == 0) {
            out.add(0)
            return out
        }
        if (v < 0) { v = -v }
        let rev = ArrayList<Int64>()
        while (v > 0) {
            rev.add(v % 10)
            v /= 10
        }
        var i = rev.size - 1
        while (i >= 0) {
            out.add(rev[i])
            i -= 1
        }
        out
    }

    static func fractionOf(s: ?String): Int64 {
        let (_, scale, _) = Precise.parts(s)
        scale
    }

    static func addDigits(a: ArrayList<Int64>, b: ArrayList<Int64>): ArrayList<Int64> {
        let out = ArrayList<Int64>()
        var carry: Int64 = 0
        var i = a.size - 1
        var j = b.size - 1
        while (i >= 0 || j >= 0 || carry != 0) {
            var sum = carry
            if (i >= 0) { sum += a[i] }
            if (j >= 0) { sum += b[j] }
            out.add(sum % 10)
            carry = sum / 10
            i -= 1
            j -= 1
        }
        let reversed = ArrayList<Int64>()
        var k = out.size - 1
        while (k >= 0) {
            reversed.add(out[k])
            k -= 1
        }
        reversed
    }

    static func subDigits(a: ArrayList<Int64>, b: ArrayList<Int64>): ArrayList<Int64> {
        // a >= b guaranteed by the caller.
        let out = ArrayList<Int64>()
        var borrow: Int64 = 0
        var i = a.size - 1
        var j = b.size - 1
        while (i >= 0) {
            var diff = a[i] - borrow
            if (j >= 0) { diff -= b[j] }
            if (diff < 0) {
                diff += 10
                borrow = 1
            } else {
                borrow = 0
            }
            out.add(diff)
            i -= 1
            j -= 1
        }
        let reversed = ArrayList<Int64>()
        var k = out.size - 1
        while (k >= 0) {
            reversed.add(out[k])
            k -= 1
        }
        Precise.trimLeft(reversed)
        reversed
    }

    static func compareDigits(a: ArrayList<Int64>, b: ArrayList<Int64>): Int64 {
        if (a.size != b.size) {
            if (a.size > b.size) { return 1 }
            return -1
        }
        for (i in 0..a.size) {
            if (a[i] != b[i]) {
                if (a[i] > b[i]) { return 1 }
                return -1
            }
        }
        0
    }

    public static func stringGt(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) > 0
    }

    public static func stringLt(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) < 0
    }

    public static func stringGte(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) >= 0
    }

    public static func stringLte(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) <= 0
    }

    public static func stringLe(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) <= 0
    }

    public static func stringEq(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) == 0
    }

    /** TS `stringOr (string1, string2)`: bitwise OR of the scaled integer representations. */
    public static func stringOr(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        let (ad, ascale, aneg) = Precise.parts(a)
        let (bd, _, bneg) = Precise.parts(b)
        let zero = BigInt.parse("0", radix: 10)
        var bigA = BigInt.parse(Precise.digitsString(ad), radix: 10)
        if (aneg && !(ad.size == 1 && ad[0] == 0)) { bigA = zero - bigA }
        var bigB = BigInt.parse(Precise.digitsString(bd), radix: 10)
        if (bneg && !(bd.size == 1 && bd[0] == 0)) { bigB = zero - bigB }
        let result = bigA | bigB
        let isNegative = result < zero
        let raw = if (isNegative) { (zero - result).toString() } else { result.toString() }
        let digits = ArrayList<Int64>()
        for (byteVal in raw.toArray()) {
            if (byteVal >= b'0' && byteVal <= b'9') {
                digits.add(Int64(byteVal - b'0'))
            }
        }
        if (digits.size == 0) { digits.add(0) }
        Precise.trimLeft(digits)
        Some(Precise.toStringOf(digits, ascale, isNegative))
    }

    public static func stringEquals(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) == 0
    }

    public static func stringAbs(a: ?String): ?String {
        if (a.isNone()) { return None }
        let (d, s, _) = Precise.parts(a)
        Some(Precise.toStringOf(d, s, false))
    }

    public static func stringNeg(a: ?String): ?String {
        if (a.isNone()) { return None }
        let (d, s, n) = Precise.parts(a)
        Some(Precise.toStringOf(d, s, !n))
    }

    public static func stringMod(a: ?String, b: ?String): ?String {
        // Remainder via a - (a / b) * b at the input scale.
        if (a.isNone() || b.isNone()) { return None }
        let width = Precise.fractionOf(a)
        let quotient = Precise.stringDiv(a, b, 0) ?? "0"
        let product = Precise.stringMul(quotient, b) ?? "0"
        let (pd, pscale, _) = Precise.parts(product)
        let aligned = Precise.toStringOf(Precise.rescale(pd, pscale, width), width, false)
        Precise.stringSub(a, aligned)
    }

    /** TS `stringMin (string1, string2)`: the smaller of two decimal strings (normalized output). */
    public static func stringMin(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        let chosen = if (Precise.compare(a, b) <= 0) { a } else { b }
        let (d, s, n) = Precise.parts(chosen)
        Some(Precise.toStringOf(d, s, n))
    }

    /** TS `stringMax (string1, string2)`: the larger of two decimal strings (normalized output). */
    public static func stringMax(a: ?String, b: ?String): ?String {
        if (a.isNone() || b.isNone()) { return None }
        let chosen = if (Precise.compare(a, b) >= 0) { a } else { b }
        let (d, s, n) = Precise.parts(chosen)
        Some(Precise.toStringOf(d, s, n))
    }

    /** TS `stringGe (string1, string2)`: `a >= b` in the decimal domain. */
    public static func stringGe(a: ?String, b: ?String): Bool {
        if (a.isNone() || b.isNone()) { return false }
        Precise.compare(a, b) >= 0
    }

    /**
     * Number of digits right of the dot of the current value (TS `this.decimals: number`, driven by
     * the caller for the phemex precision adjust) and `reduce ()` trimming trailing fraction zeros.
     */
    public var decimals: Float64 = 0.0

    /**
     * TS `reduce ()`: the integer digits stay put and `decimals` positions the point (callers
     * raise/lower `decimals` before reducing, as phemex/bitget do), then trailing fraction
     * zeros are trimmed.
     */
    public func reduce(): Unit {
        if (let Some(text) <- this.value) {
            let targetFrac = Int64(this.decimals)
            let curFrac = Precise.fractionOf(this.value)
            var s = text
            if (targetFrac != curFrac) {
                if (let Some(shifted) <- this.shiftDecimals(targetFrac - curFrac)) {
                    s = shifted
                }
            }
            if (s.jsIndexOf(".") >= 0) {
                while (s.size > 1 && s.toArray()[s.size - 1] == b'0') {
                    s = s[0..(s.size - 1)]
                }
                if (s.size > 0 && s.toArray()[s.size - 1] == b'.') {
                    s = s[0..(s.size - 1)]
                }
            }
            this.value = Some(s)
            this.decimals = Float64(Precise.fractionOf(this.value))
        }
    }

    /**
     * TS `precise.decimals += scale; precise.reduce (); precise.toString ()` (phemex `fromEn`):
     * move the decimal point `scale` places left and trim trailing fraction zeros.
     */
    public func shiftDecimals(scale: Int64): ?String {
        if (let Some(text) <- this.value) {
            var negative = false
            let digits = ArrayList<Byte>()
            var frac: Int64 = 0
            var seenDot = false
            for (b in text.toArray()) {
                if (b == b'-') {
                    negative = true
                } else if (b == b'.') {
                    seenDot = true
                } else if (b >= b'0' && b <= b'9') {
                    digits.add(b)
                    if (seenDot) { frac += 1 }
                }
            }
            if (digits.size == 0) { digits.add(b'0') }
            let newFrac = frac + scale
            let ds = String.fromUtf8(digits.toArray())
            var intPart = ""
            var fracPart = ""
            if (newFrac <= 0) {
                var zeros = ""
                var k: Int64 = 0
                while (k < -newFrac) {
                    zeros += "0"
                    k += 1
                }
                intPart = ds + zeros
            } else if (newFrac >= Int64(ds.size)) {
                var zeros = ""
                var k: Int64 = 0
                while (k < newFrac - Int64(ds.size)) {
                    zeros += "0"
                    k += 1
                }
                fracPart = zeros + ds
                intPart = "0"
            } else {
                let cut = Int64(ds.size) - newFrac
                intPart = ds[0..cut]
                fracPart = ds[cut..ds.size]
            }
            var f = fracPart
            while (f.size > 0 && f.toArray()[f.size - 1] == b'0') {
                f = f[0..(f.size - 1)]
            }
            var out = intPart
            if (f.size > 0) { out = out + "." + f }
            if (negative && out != "0") { out = "-" + out }
            return Some(out)
        }
        None
    }
}
