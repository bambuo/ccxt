// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Compact zero-dependency protobuf wire encoder for dYdX v4 Cosmos transactions, ported
// from ts/src/base/functions/dydxProto.ts (field order, wire types and empty-packed tags).

package ccxt

import std.collection.*
import std.math.numeric.BigInt

let DYDX_SIGN_MODE_UNSPECIFIED: Int64 = 0
let DYDX_SIGN_MODE_DIRECT: Int64 = 1
let DYDX_MOD_64: BigInt = SECP_ONE << 64
let DYDX_BIG_127: BigInt = BigInt.parse("127", radix: 10)

func dydxPbBigToInt(n: BigInt): Int64 {
    Int64(ParseFloat(n.toString()))
}

func dydxParseBigIntText(s0: String): BigInt {
    var s = s0.trim()
    if (s.size == 0) { return SECP_ZERO }
    var negative = false
    if (s.startsWith("-")) {
        negative = true
        s = s[1..s.size]
    } else if (s.startsWith("+")) {
        s = s[1..s.size]
    }
    var value: BigInt
    if (s.startsWith("0x") || s.startsWith("0X")) {
        let body = s[2..s.size]
        if (body.size == 0) { value = SECP_ZERO } else { value = BigInt.parse(body, radix: 16) }
    } else {
        value = BigInt.parse(s, radix: 10)
    }
    if (negative) {
        return SECP_ZERO - value
    }
    value
}

func dydxPbToInt(v: Any): Int64 {
    if (IsNull(v)) { return 0 }
    if (let Some(b) <- (v as BigInt)) { return dydxPbBigToInt(b) }
    if (let Some(i) <- (v as Int64)) { return i }
    if (let Some(f) <- (v as Float64)) { return Int64(f) }
    if (let Some(s) <- (v as String)) {
        let f = ParseFloat(s)
        if (f.isNaN()) { return 0 }
        return Int64(f)
    }
    if (let Some(b) <- (v as Bool)) {
        if (b) { return 1 }
        return 0
    }
    0
}

/** BigInt.asUintN(64, ...) of a dynamic value. */
public func toDydxUint64(value: Any): BigInt {
    if (IsNull(value)) { return SECP_ZERO }
    if (let Some(b) <- (value as BigInt)) {
        return starkMod(b, DYDX_MOD_64)
    }
    if (let Some(i) <- (value as Int64)) {
        return starkMod(BigInt.parse(i.toString(), radix: 10), DYDX_MOD_64)
    }
    if (let Some(f) <- (value as Float64)) {
        if (f.isNaN() || f.isInf()) { return SECP_ZERO }
        let t = Int64(f)
        return starkMod(BigInt.parse(t.toString(), radix: 10), DYDX_MOD_64)
    }
    if (let Some(s) <- (value as String)) {
        let trimmed = s.trim()
        if (trimmed.size == 0) { return SECP_ZERO }
        return starkMod(dydxParseBigIntText(trimmed), DYDX_MOD_64)
    }
    if (let Some(d) <- (value as Dict)) {
        let lowV = d.jsGet("low")
        let highV = d.jsGet("high")
        if ((lowV is Int64 || lowV is Float64) && (highV is Int64 || highV is Float64)) {
            let lo = dydxPbToInt(lowV) & 0xFFFFFFFF
            let hi = dydxPbToInt(highV) & 0xFFFFFFFF
            let hiBig = BigInt.parse(hi.toString(), radix: 10)
            let loBig = BigInt.parse(lo.toString(), radix: 10)
            return (hiBig << 32) | loBig
        }
        let text = AnyToStr(value).trim()
        if (text.size == 0) { return SECP_ZERO }
        return starkMod(dydxParseBigIntText(text), DYDX_MOD_64)
    }
    SECP_ZERO
}

func dydxDecodeBytes(v: Any): Array<Byte> {
    if (IsNull(v)) { return Array<Byte>(0, repeat: 0) }
    if (let Some(b) <- (v as Array<Byte>)) { return b }
    if (let Some(s) <- (v as String)) {
        if (s.size == 0) { return Array<Byte>(0, repeat: 0) }
        var padded = s
        let rem = padded.size % 4
        if (rem != 0) {
            var k = rem
            while (k < 4) {
                padded += "="
                k += 1
            }
        }
        return Base64Decode(padded)
    }
    if (let Some(l) <- (v as ArrayList<Any>)) {
        let out = Array<Byte>(l.size, repeat: 0)
        for (i in 0..l.size) {
            out[i] = UInt8(dydxPbToInt(l[i]) & 0xFF)
        }
        return out
    }
    throw Exception("dydx: invalid bytes value")
}

func dydxHasBytes(v: Any): Bool {
    if (IsNull(v)) { return false }
    if (let Some(s) <- (v as String)) { return s.size > 0 }
    if (let Some(b) <- (v as Array<Byte>)) { return b.size > 0 }
    if (let Some(l) <- (v as ArrayList<Any>)) { return l.size > 0 }
    true
}

func dydxNonZeroScalar(v: Any): Bool {
    if (IsNull(v)) { return false }
    if (let Some(i) <- (v as Int64)) { return i != 0 }
    if (let Some(f) <- (v as Float64)) { return f != 0.0 }
    if (let Some(s) <- (v as String)) { return s.size > 0 }
    if (let Some(b) <- (v as Bool)) { return b }
    true
}

func dydxIsPresent(v: Any): Bool {
    !IsNull(v)
}

func dydxAsAnyList(v: Any): ArrayList<Any> {
    if (let Some(l) <- (v as ArrayList<Any>)) { return l }
    ArrayList<Any>()
}

class DydxPbWriter {
    var buf: ArrayList<Byte> = ArrayList<Byte>()

    init() {}

    func rawUint32(nIn: Int64): Unit {
        var n = nIn & 0xFFFFFFFF
        while (n > 127) {
            this.buf.add(UInt8((n & 127) | 128))
            n = n >> 7
        }
        this.buf.add(UInt8(n))
    }

    public func uint32(v: Any): Unit {
        this.rawUint32(dydxPbToInt(v))
    }

    public func int32(v: Any): Unit {
        let n = dydxPbToInt(v) & 0xFFFFFFFF
        var signed = n
        if (n >= 0x80000000) {
            signed = n - 0x100000000
        }
        if (signed < 0) {
            this.uint64(BigInt.parse(signed.toString(), radix: 10))
        } else {
            this.rawUint32(signed)
        }
    }

    public func uint64(value: Any): Unit {
        var n = toDydxUint64(value)
        while (n > DYDX_BIG_127) {
            let rem = n & DYDX_BIG_127
            this.buf.add(UInt8(dydxPbBigToInt(rem) | 128))
            n = n >> 7
        }
        this.buf.add(UInt8(dydxPbBigToInt(n)))
    }

    public func fixed32(value: Any): Unit {
        let n = dydxPbToInt(value)
        this.buf.add(UInt8(n & 255))
        this.buf.add(UInt8((n >> 8) & 255))
        this.buf.add(UInt8((n >> 16) & 255))
        this.buf.add(UInt8((n >> 24) & 255))
    }

    public func bool(value: Bool): Unit {
        if (value) {
            this.buf.add(1)
        } else {
            this.buf.add(0)
        }
    }

    public func string(value: String): Unit {
        let encoded = value.toArray()
        this.rawUint32(encoded.size)
        for (b in encoded) {
            this.buf.add(b)
        }
    }

    public func bytes(value: Any): Unit {
        let raw = dydxDecodeBytes(value)
        this.rawUint32(raw.size)
        for (b in raw) {
            this.buf.add(b)
        }
    }

    public func sub(tag: Int64, fn: (DydxPbWriter) -> Unit): Unit {
        let child = DydxPbWriter()
        fn(child)
        this.rawUint32(tag)
        this.rawUint32(child.buf.size)
        for (b in child.buf) {
            this.buf.add(b)
        }
    }
}

func dydxField(msg: Dict, key: String): Any {
    msg.jsGet(key)
}

func dydxStr(msg: Dict, key: String): String {
    let v = msg.jsGet(key)
    if (IsNull(v)) { return "" }
    if (let Some(s) <- (v as String)) { return s }
    ""
}

func dydxWriteAny(msg: Dict, w: DydxPbWriter): Unit {
    let typeUrl = dydxStr(msg, "typeUrl")
    if (typeUrl.size > 0) {
        w.uint32(10)
        w.string(typeUrl)
    }
    if (dydxHasBytes(dydxField(msg, "value"))) {
        w.uint32(18)
        w.bytes(dydxField(msg, "value"))
    }
}

func dydxWritePubKey(msg: Dict, w: DydxPbWriter): Unit {
    if (dydxHasBytes(dydxField(msg, "key"))) {
        w.uint32(10)
        w.bytes(dydxField(msg, "key"))
    }
}

func dydxWriteTxExtension(msg: Dict, w: DydxPbWriter): Unit {
    let list = dydxAsAnyList(dydxField(msg, "selectedAuthenticators"))
    w.sub(10, { sub =>
        for (i in 0..list.size) {
            sub.uint64(toDydxUint64(list[i]))
        }
    })
}

func dydxWriteSubaccountId(msg: Dict, w: DydxPbWriter): Unit {
    let owner = dydxStr(msg, "owner")
    if (owner.size > 0) {
        w.uint32(10)
        w.string(owner)
    }
    if (dydxNonZeroScalar(dydxField(msg, "number"))) {
        w.uint32(16)
        w.uint32(dydxField(msg, "number"))
    }
}

func dydxWriteOrderId(msg: Dict, w: DydxPbWriter): Unit {
    let subId = dydxField(msg, "subaccountId")
    if (dydxIsPresent(subId)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (subId as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    if (dydxNonZeroScalar(dydxField(msg, "clientId"))) {
        w.uint32(21)
        w.fixed32(dydxField(msg, "clientId"))
    }
    if (dydxNonZeroScalar(dydxField(msg, "orderFlags"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "orderFlags"))
    }
    if (dydxNonZeroScalar(dydxField(msg, "clobPairId"))) {
        w.uint32(32)
        w.uint32(dydxField(msg, "clobPairId"))
    }
}

func dydxWriteTwapParameters(msg: Dict, w: DydxPbWriter): Unit {
    if (dydxNonZeroScalar(dydxField(msg, "duration"))) {
        w.uint32(8)
        w.uint32(dydxField(msg, "duration"))
    }
    if (dydxNonZeroScalar(dydxField(msg, "interval"))) {
        w.uint32(16)
        w.uint32(dydxField(msg, "interval"))
    }
    if (dydxNonZeroScalar(dydxField(msg, "priceTolerance"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "priceTolerance"))
    }
}

func dydxWriteBuilderCodeParameters(msg: Dict, w: DydxPbWriter): Unit {
    let builderAddress = dydxStr(msg, "builderAddress")
    if (builderAddress.size > 0) {
        w.uint32(10)
        w.string(builderAddress)
    }
    if (dydxNonZeroScalar(dydxField(msg, "feePpm"))) {
        w.uint32(16)
        w.uint32(dydxField(msg, "feePpm"))
    }
}

func dydxWriteOrder(msg: Dict, w: DydxPbWriter): Unit {
    let orderId = dydxField(msg, "orderId")
    if (dydxIsPresent(orderId)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (orderId as Dict)) {
                dydxWriteOrderId(d, sub)
            }
        })
    }
    if (dydxNonZeroScalar(dydxField(msg, "side"))) {
        w.uint32(16)
        w.int32(dydxField(msg, "side"))
    }
    let quantums = toDydxUint64(dydxField(msg, "quantums"))
    if (quantums != SECP_ZERO) {
        w.uint32(24)
        w.uint64(quantums)
    }
    let subticks = toDydxUint64(dydxField(msg, "subticks"))
    if (subticks != SECP_ZERO) {
        w.uint32(32)
        w.uint64(subticks)
    }
    let goodTilBlock = dydxField(msg, "goodTilBlock")
    if (dydxIsPresent(goodTilBlock)) {
        w.uint32(40)
        w.uint32(goodTilBlock)
    }
    let goodTilBlockTime = dydxField(msg, "goodTilBlockTime")
    if (dydxIsPresent(goodTilBlockTime)) {
        w.uint32(53)
        w.fixed32(goodTilBlockTime)
    }
    if (dydxNonZeroScalar(dydxField(msg, "timeInForce"))) {
        w.uint32(56)
        w.int32(dydxField(msg, "timeInForce"))
    }
    let reduceOnly = dydxField(msg, "reduceOnly")
    if (reduceOnly is Bool && (reduceOnly as Bool).getOrThrow()) {
        w.uint32(64)
        w.bool(true)
    }
    if (dydxNonZeroScalar(dydxField(msg, "clientMetadata"))) {
        w.uint32(72)
        w.uint32(dydxField(msg, "clientMetadata"))
    }
    if (dydxNonZeroScalar(dydxField(msg, "conditionType"))) {
        w.uint32(80)
        w.int32(dydxField(msg, "conditionType"))
    }
    let triggerSubticks = toDydxUint64(dydxField(msg, "conditionalOrderTriggerSubticks"))
    if (triggerSubticks != SECP_ZERO) {
        w.uint32(88)
        w.uint64(triggerSubticks)
    }
    let twap = dydxField(msg, "twapParameters")
    if (dydxIsPresent(twap)) {
        w.sub(98, { sub =>
            if (let Some(d) <- (twap as Dict)) {
                dydxWriteTwapParameters(d, sub)
            }
        })
    }
    let builderCode = dydxField(msg, "builderCodeParameters")
    if (dydxIsPresent(builderCode)) {
        w.sub(106, { sub =>
            if (let Some(d) <- (builderCode as Dict)) {
                dydxWriteBuilderCodeParameters(d, sub)
            }
        })
    }
    let routerAddress = dydxStr(msg, "orderRouterAddress")
    if (routerAddress.size > 0) {
        w.uint32(114)
        w.string(routerAddress)
    }
}

func dydxWriteMsgPlaceOrder(msg: Dict, w: DydxPbWriter): Unit {
    let order = dydxField(msg, "order")
    if (dydxIsPresent(order)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (order as Dict)) {
                dydxWriteOrder(d, sub)
            }
        })
    }
}

func dydxWriteMsgCancelOrder(msg: Dict, w: DydxPbWriter): Unit {
    let orderId = dydxField(msg, "orderId")
    if (dydxIsPresent(orderId)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (orderId as Dict)) {
                dydxWriteOrderId(d, sub)
            }
        })
    }
    let goodTilBlock = dydxField(msg, "goodTilBlock")
    if (dydxIsPresent(goodTilBlock)) {
        w.uint32(16)
        w.uint32(goodTilBlock)
    }
    let goodTilBlockTime = dydxField(msg, "goodTilBlockTime")
    if (dydxIsPresent(goodTilBlockTime)) {
        w.uint32(29)
        w.fixed32(goodTilBlockTime)
    }
}

func dydxWriteOrderBatch(msg: Dict, w: DydxPbWriter): Unit {
    if (dydxNonZeroScalar(dydxField(msg, "clobPairId"))) {
        w.uint32(8)
        w.uint32(dydxField(msg, "clobPairId"))
    }
    let ids = dydxAsAnyList(dydxField(msg, "clientIds"))
    w.sub(18, { sub =>
        for (i in 0..ids.size) {
            sub.uint32(ids[i])
        }
    })
}

func dydxWriteMsgBatchCancel(msg: Dict, w: DydxPbWriter): Unit {
    let subId = dydxField(msg, "subaccountId")
    if (dydxIsPresent(subId)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (subId as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    var cancels = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "shortTermCancels") as ArrayList<Any>)) {
        cancels = l
    }
    for (i in 0..cancels.size) {
        let item = cancels[i]
        w.sub(18, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteOrderBatch(d, sub)
            }
        })
    }
    if (dydxNonZeroScalar(dydxField(msg, "goodTilBlock"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "goodTilBlock"))
    }
}

func dydxWriteTransfer(msg: Dict, w: DydxPbWriter): Unit {
    let sender = dydxField(msg, "sender")
    if (dydxIsPresent(sender)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (sender as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    let recipient = dydxField(msg, "recipient")
    if (dydxIsPresent(recipient)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (recipient as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    if (dydxNonZeroScalar(dydxField(msg, "assetId"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "assetId"))
    }
    let amount = toDydxUint64(dydxField(msg, "amount"))
    if (amount != SECP_ZERO) {
        w.uint32(32)
        w.uint64(amount)
    }
}

func dydxWriteMsgCreateTransfer(msg: Dict, w: DydxPbWriter): Unit {
    let transfer = dydxField(msg, "transfer")
    if (dydxIsPresent(transfer)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (transfer as Dict)) {
                dydxWriteTransfer(d, sub)
            }
        })
    }
}

func dydxWriteMsgDepositToSubaccount(msg: Dict, w: DydxPbWriter): Unit {
    let sender = dydxStr(msg, "sender")
    if (sender.size > 0) {
        w.uint32(10)
        w.string(sender)
    }
    let recipient = dydxField(msg, "recipient")
    if (dydxIsPresent(recipient)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (recipient as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    if (dydxNonZeroScalar(dydxField(msg, "assetId"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "assetId"))
    }
    let quantums = toDydxUint64(dydxField(msg, "quantums"))
    if (quantums != SECP_ZERO) {
        w.uint32(32)
        w.uint64(quantums)
    }
}

func dydxWriteMsgWithdrawFromSubaccount(msg: Dict, w: DydxPbWriter): Unit {
    // telescope field order: sender (2) before recipient (1)
    let sender = dydxField(msg, "sender")
    if (dydxIsPresent(sender)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (sender as Dict)) {
                dydxWriteSubaccountId(d, sub)
            }
        })
    }
    let recipient = dydxStr(msg, "recipient")
    if (recipient.size > 0) {
        w.uint32(10)
        w.string(recipient)
    }
    if (dydxNonZeroScalar(dydxField(msg, "assetId"))) {
        w.uint32(24)
        w.uint32(dydxField(msg, "assetId"))
    }
    let quantums = toDydxUint64(dydxField(msg, "quantums"))
    if (quantums != SECP_ZERO) {
        w.uint32(32)
        w.uint64(quantums)
    }
}

public func EncodeDydxAny(encodeObject: Dict): Dict {
    let typeUrlRaw = encodeObject.jsGet("typeUrl")
    let typeUrl = if (let Some(s) <- (typeUrlRaw as String)) { s } else { "" }
    let valueRaw = encodeObject.jsGet("value")
    let valueDict = if (let Some(d) <- (valueRaw as Dict)) { d } else { Dict() }
    let w = DydxPbWriter()
    if (typeUrl == "/dydxprotocol.clob.MsgPlaceOrder") {
        dydxWriteMsgPlaceOrder(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.clob.MsgCancelOrder") {
        dydxWriteMsgCancelOrder(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.clob.MsgBatchCancel") {
        dydxWriteMsgBatchCancel(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.sending.MsgCreateTransfer") {
        dydxWriteMsgCreateTransfer(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.sending.MsgWithdrawFromSubaccount") {
        dydxWriteMsgWithdrawFromSubaccount(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.sending.MsgDepositToSubaccount") {
        dydxWriteMsgDepositToSubaccount(valueDict, w)
    } else if (typeUrl == "/dydxprotocol.accountplus.TxExtension") {
        dydxWriteTxExtension(valueDict, w)
    } else if (typeUrl == "/cosmos.crypto.secp256k1.PubKey") {
        dydxWritePubKey(valueDict, w)
    } else {
        throw Exception("Unsupport type url: " + typeUrl)
    }
    Dict([("typeUrl", typeUrl), ("value", w.buf.toArray())])
}

func dydxWriteCoin(msg: Dict, w: DydxPbWriter): Unit {
    let denom = dydxStr(msg, "denom")
    if (denom.size > 0) {
        w.uint32(10)
        w.string(denom)
    }
    let amount = dydxStr(msg, "amount")
    if (amount.size > 0) {
        w.uint32(18)
        w.string(amount)
    }
}

func dydxWriteFee(msg: Dict, w: DydxPbWriter): Unit {
    var amount = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "amount") as ArrayList<Any>)) {
        amount = l
    }
    for (i in 0..amount.size) {
        let item = amount[i]
        w.sub(10, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteCoin(d, sub)
            }
        })
    }
    let gasLimit = toDydxUint64(dydxField(msg, "gasLimit"))
    if (gasLimit != SECP_ZERO) {
        w.uint32(16)
        w.uint64(gasLimit)
    }
    let payer = dydxStr(msg, "payer")
    if (payer.size > 0) {
        w.uint32(26)
        w.string(payer)
    }
    let granter = dydxStr(msg, "granter")
    if (granter.size > 0) {
        w.uint32(34)
        w.string(granter)
    }
}

func dydxWriteTip(msg: Dict, w: DydxPbWriter): Unit {
    var amount = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "amount") as ArrayList<Any>)) {
        amount = l
    }
    for (i in 0..amount.size) {
        let item = amount[i]
        w.sub(10, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteCoin(d, sub)
            }
        })
    }
    let tipper = dydxStr(msg, "tipper")
    if (tipper.size > 0) {
        w.uint32(18)
        w.string(tipper)
    }
}

func dydxWriteCompactBitArray(msg: Dict, w: DydxPbWriter): Unit {
    if (dydxNonZeroScalar(dydxField(msg, "extraBitsStored"))) {
        w.uint32(8)
        w.uint32(dydxField(msg, "extraBitsStored"))
    }
    if (dydxHasBytes(dydxField(msg, "elems"))) {
        w.uint32(18)
        w.bytes(dydxField(msg, "elems"))
    }
}

func dydxWriteModeInfo(msg: Dict, w: DydxPbWriter): Unit {
    let single = dydxField(msg, "single")
    if (dydxIsPresent(single)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (single as Dict)) {
                if (dydxNonZeroScalar(dydxField(d, "mode"))) {
                    sub.uint32(8)
                    sub.int32(dydxField(d, "mode"))
                }
            }
        })
    }
    let multi = dydxField(msg, "multi")
    if (dydxIsPresent(multi)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (multi as Dict)) {
                let bitarray = dydxField(d, "bitarray")
                if (dydxIsPresent(bitarray)) {
                    sub.sub(10, { ba =>
                        if (let Some(bd) <- (bitarray as Dict)) {
                            dydxWriteCompactBitArray(bd, ba)
                        }
                    })
                }
                var modeInfos = ArrayList<Any>()
                if (let Some(l) <- (dydxField(d, "modeInfos") as ArrayList<Any>)) {
                    modeInfos = l
                }
                for (i in 0..modeInfos.size) {
                    let item = modeInfos[i]
                    sub.sub(18, { mi =>
                        if (let Some(md) <- (item as Dict)) {
                            dydxWriteModeInfo(md, mi)
                        }
                    })
                }
            }
        })
    }
}

func dydxWriteSignerInfo(msg: Dict, w: DydxPbWriter): Unit {
    let publicKey = dydxField(msg, "publicKey")
    if (dydxIsPresent(publicKey)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (publicKey as Dict)) {
                dydxWriteAny(d, sub)
            }
        })
    }
    let modeInfo = dydxField(msg, "modeInfo")
    if (dydxIsPresent(modeInfo)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (modeInfo as Dict)) {
                dydxWriteModeInfo(d, sub)
            }
        })
    }
    let sequence = toDydxUint64(dydxField(msg, "sequence"))
    if (sequence != SECP_ZERO) {
        w.uint32(24)
        w.uint64(sequence)
    }
}

func dydxWriteTxBody(msg: Dict, w: DydxPbWriter): Unit {
    var messages = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "messages") as ArrayList<Any>)) {
        messages = l
    }
    for (i in 0..messages.size) {
        let item = messages[i]
        w.sub(10, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteAny(d, sub)
            }
        })
    }
    let memo = dydxStr(msg, "memo")
    if (memo.size > 0) {
        w.uint32(18)
        w.string(memo)
    }
    let timeoutHeight = toDydxUint64(dydxField(msg, "timeoutHeight"))
    if (timeoutHeight != SECP_ZERO) {
        w.uint32(24)
        w.uint64(timeoutHeight)
    }
    var extensionOptions = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "extensionOptions") as ArrayList<Any>)) {
        extensionOptions = l
    }
    for (i in 0..extensionOptions.size) {
        let item = extensionOptions[i]
        w.sub(8186, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteAny(d, sub)
            }
        })
    }
    var nonCritical = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "nonCriticalExtensionOptions") as ArrayList<Any>)) {
        nonCritical = l
    }
    for (i in 0..nonCritical.size) {
        let item = nonCritical[i]
        w.sub(16378, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteAny(d, sub)
            }
        })
    }
}

func dydxWriteAuthInfo(msg: Dict, w: DydxPbWriter): Unit {
    var signerInfos = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "signerInfos") as ArrayList<Any>)) {
        signerInfos = l
    }
    for (i in 0..signerInfos.size) {
        let item = signerInfos[i]
        w.sub(10, { sub =>
            if (let Some(d) <- (item as Dict)) {
                dydxWriteSignerInfo(d, sub)
            }
        })
    }
    let fee = dydxField(msg, "fee")
    if (dydxIsPresent(fee)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (fee as Dict)) {
                dydxWriteFee(d, sub)
            }
        })
    }
    let tip = dydxField(msg, "tip")
    if (dydxIsPresent(tip)) {
        w.sub(26, { sub =>
            if (let Some(d) <- (tip as Dict)) {
                dydxWriteTip(d, sub)
            }
        })
    }
}

public func EncodeDydxTxBody(msg: Dict): Array<Byte> {
    let w = DydxPbWriter()
    dydxWriteTxBody(msg, w)
    w.buf.toArray()
}

public func EncodeDydxAuthInfo(msg: Dict): Array<Byte> {
    let w = DydxPbWriter()
    dydxWriteAuthInfo(msg, w)
    w.buf.toArray()
}

public func EncodeDydxTx(msg: Dict): Array<Byte> {
    let w = DydxPbWriter()
    let body = dydxField(msg, "body")
    if (dydxIsPresent(body)) {
        w.sub(10, { sub =>
            if (let Some(d) <- (body as Dict)) {
                dydxWriteTxBody(d, sub)
            }
        })
    }
    let authInfo = dydxField(msg, "authInfo")
    if (dydxIsPresent(authInfo)) {
        w.sub(18, { sub =>
            if (let Some(d) <- (authInfo as Dict)) {
                dydxWriteAuthInfo(d, sub)
            }
        })
    }
    var signatures = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "signatures") as ArrayList<Any>)) {
        signatures = l
    }
    for (i in 0..signatures.size) {
        w.uint32(26)
        w.bytes(signatures[i])
    }
    w.buf.toArray()
}

public func EncodeDydxSignDoc(msg: Dict): Array<Byte> {
    let w = DydxPbWriter()
    if (dydxHasBytes(dydxField(msg, "bodyBytes"))) {
        w.uint32(10)
        w.bytes(dydxField(msg, "bodyBytes"))
    }
    if (dydxHasBytes(dydxField(msg, "authInfoBytes"))) {
        w.uint32(18)
        w.bytes(dydxField(msg, "authInfoBytes"))
    }
    let chainId = dydxStr(msg, "chainId")
    if (chainId.size > 0) {
        w.uint32(26)
        w.string(chainId)
    }
    let accountNumber = toDydxUint64(dydxField(msg, "accountNumber"))
    if (accountNumber != SECP_ZERO) {
        w.uint32(32)
        w.uint64(accountNumber)
    }
    w.buf.toArray()
}

public func EncodeDydxTxRaw(msg: Dict): Array<Byte> {
    let w = DydxPbWriter()
    if (dydxHasBytes(dydxField(msg, "bodyBytes"))) {
        w.uint32(10)
        w.bytes(dydxField(msg, "bodyBytes"))
    }
    if (dydxHasBytes(dydxField(msg, "authInfoBytes"))) {
        w.uint32(18)
        w.bytes(dydxField(msg, "authInfoBytes"))
    }
    var signatures = ArrayList<Any>()
    if (let Some(l) <- (dydxField(msg, "signatures") as ArrayList<Any>)) {
        signatures = l
    }
    for (i in 0..signatures.size) {
        w.uint32(26)
        w.bytes(signatures[i])
    }
    w.buf.toArray()
}
