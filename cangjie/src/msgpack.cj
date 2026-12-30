// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Minimal MessagePack encoder used by Exchange.packb (hyperliquid action hashing / polymarket
// signing), ported from ts/src/base/functions/msgpack.ts. The emitted bytes are hashed and
// signed, so the layout follows the TS encoder exactly: narrowest int/uint form, floats always
// float64 (unless they are integral JS numbers), undefined dropped from maps but nil in arrays,
// bin8 up to 15 bytes.

package ccxt

import std.collection.*
import std.math.*

class MsgpackEncoder {
    var buf: ArrayList<Byte> = ArrayList<Byte>()

    init() {}

    public func byte(b: Int64): Unit {
        this.buf.add(UInt8(b & 0xFF))
    }

    public func bytes(arr: Array<Byte>): Unit {
        for (b in arr) {
            this.buf.add(b)
        }
    }

    public func u16(n: Int64): Unit {
        this.byte((n >> 8) & 0xFF)
        this.byte(n & 0xFF)
    }

    public func u32(n: Int64): Unit {
        this.u16((n >> 16) & 0xFFFF)
        this.u16(n & 0xFFFF)
    }

    public func u64Bytes(n: Int64): Unit {
        var v: Int64 = n
        let hi = v >> 32
        let lo = v & 0xFFFFFFFF
        this.bytes([UInt8((hi >> 24) & 0xFF), UInt8((hi >> 16) & 0xFF), UInt8((hi >> 8) & 0xFF), UInt8(hi & 0xFF),
            UInt8((lo >> 24) & 0xFF), UInt8((lo >> 16) & 0xFF), UInt8((lo >> 8) & 0xFF), UInt8(lo & 0xFF)])
    }

    public func header(n: Int64, fixMask: Int64, fixMax: Int64, t8: Int64, t16: Int64, t32: Int64): Unit {
        if (n <= fixMax) {
            this.byte(fixMask | n)
        } else if (t8 != -1 && n < 0x100) {
            this.byte(t8)
            this.byte(n)
        } else if (n < 0x10000) {
            this.byte(t16)
            this.u16(n)
        } else {
            this.byte(t32)
            this.u32(n)
        }
    }

    public func appendInt(n: Int64): Unit {
        if (n >= 0 && n <= 0x7f) {
            this.byte(n)
        } else if (n < 0 && n >= -0x20) {
            this.byte(0x100 + n)
        } else if (n > 0 && n <= 0xff) {
            this.byte(0xcc)
            this.byte(n)
        } else if (n >= -0x80 && n <= 0x7f) {
            this.byte(0xd0)
            this.byte(n & 0xff)
        } else if (n > 0 && n <= 0xffff) {
            this.byte(0xcd)
            this.u16(n)
        } else if (n >= -0x8000 && n <= 0x7fff) {
            this.byte(0xd1)
            this.u16(n & 0xffff)
        } else if (n > 0 && n <= 0xffffffff) {
            this.byte(0xce)
            this.u32(n)
        } else if (n >= -0x80000000 && n <= 0x7fffffff) {
            this.byte(0xd2)
            this.u32(n & 0xffffffff)
        } else if (n > 0) {
            this.byte(0xcf)
            this.u64Bytes(n)
        } else {
            this.byte(0xd3)
            this.u64Bytes(n)
        }
    }

    public func appendFloat(f: Float64): Unit {
        // JS numbers: integral values encode as integers, the rest as float64 (0xcb).
        if (!f.isNaN() && !f.isInf() && f == floor(f)) {
            if (f >= -9223372036854775808.0 && f < 9223372036854775808.0) {
                this.appendInt(Int64(f))
                return
            }
            if (f > 0.0) {
                // u64 from a big positive double (hi/lo split like the TS code)
                let hiF = floor(f / 4294967296.0)
                let loF = f - hiF * 4294967296.0
                let hi = Int64(hiF)
                let lo = Int64(loF)
                this.byte(0xcf)
                this.bytes([UInt8((hi >> 24) & 0xFF), UInt8((hi >> 16) & 0xFF), UInt8((hi >> 8) & 0xFF), UInt8(hi & 0xFF),
                    UInt8((lo >> 24) & 0xFF), UInt8((lo >> 16) & 0xFF), UInt8((lo >> 8) & 0xFF), UInt8(lo & 0xFF)])
                return
            }
        }
        this.byte(0xcb)
        let bits: UInt64 = f.toBits()
        this.bytes([
            UInt8(Int64((bits >> 56) & 0xFF)),
            UInt8(Int64((bits >> 48) & 0xFF)),
            UInt8(Int64((bits >> 40) & 0xFF)),
            UInt8(Int64((bits >> 32) & 0xFF)),
            UInt8(Int64((bits >> 24) & 0xFF)),
            UInt8(Int64((bits >> 16) & 0xFF)),
            UInt8(Int64((bits >> 8) & 0xFF)),
            UInt8(Int64(bits & 0xFF))])
    }

    public func appendString(s: String): Unit {
        let b = s.toArray()
        this.header(b.size, 0xa0, 31, 0xd9, 0xda, 0xdb)
        this.bytes(b)
    }

    public func appendBinary(b: Array<Byte>): Unit {
        let n = b.size
        if (n <= 0xf) {
            this.byte(0xc4)
            this.byte(n)
        } else if (n <= 0xffff) {
            this.byte(0xc5)
            this.u16(n)
        } else {
            this.byte(0xc6)
            this.u32(n)
        }
        this.bytes(b)
    }

    public func appendArray(values: ArrayList<Any>): Unit {
        this.header(values.size, 0x90, 15, -1, 0xdc, 0xdd)
        for (x in values) {
            this.appendAny(x)
        }
    }

    public func appendDict(d: Dict): Unit {
        let keys = ArrayList<String>()
        for (k in d.keys()) {
            // undefined values are dropped from maps in the TS encoder
            if (!IsNull(d.jsGet(k))) {
                keys.add(k)
            }
        }
        this.header(keys.size, 0x80, 15, -1, 0xde, 0xdf)
        for (k in keys) {
            this.appendString(k)
            this.appendAny(d.jsGet(k))
        }
    }

    public func appendAny(v: Any): Unit {
        if (IsNull(v)) {
            this.byte(0xc0)
            return
        }
        if (let Some(b) <- (v as Bool)) {
            if (b) { this.byte(0xc3) } else { this.byte(0xc2) }
            return
        }
        if (let Some(n) <- (v as Int64)) {
            this.appendInt(n)
            return
        }
        if (let Some(f) <- (v as Float64)) {
            this.appendFloat(f)
            return
        }
        if (let Some(s) <- (v as String)) {
            this.appendString(s)
            return
        }
        if (let Some(arr) <- (v as Array<Byte>)) {
            this.appendBinary(arr)
            return
        }
        if (let Some(list) <- (v as ArrayList<Any>)) {
            this.appendArray(list)
            return
        }
        if (let Some(list) <- (v as ArrayList<String>)) {
            let anyList = ArrayList<Any>()
            for (s in list) {
                anyList.add(s)
            }
            this.appendArray(anyList)
            return
        }
        if (let Some(d) <- (v as Dict)) {
            this.appendDict(d)
            return
        }
        if (let Some(opt) <- (v as Option<Any>)) {
            this.appendAny(opt)
            return
        }
        throw Exception("msgpack: invalid argument type")
    }
}

/** MessagePack encoding of `data` (Exchange.packb). */
public func MsgpackSerialize(data: Any): Array<Byte> {
    let enc = MsgpackEncoder()
    enc.appendAny(data)
    enc.buf.toArray()
}
