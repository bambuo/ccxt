// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// Port of ts/src/base/functions/mexcProto.ts: protobuf decoder for the MEXC PushDataV3ApiWrapper
// websocket frames (binary channels of the MEXC pro layer). Field names/kinds mirror the TS
// schema; int64 values become decimal strings (as in the TS decoder), int32 values numbers.

package ccxt

import std.collection.*

/** Decoder cursor over the raw protobuf payload (Array<Byte> from a binary WS frame). */
class MexcProtoCursor {
    public let data: Array<Byte>
    public var pos: Int64 = 0

    public init(data: Array<Byte>) {
        this.data = data
    }
}

func mexcProtoVarint(c: MexcProtoCursor, limit: Int64): UInt64 {
    var value: UInt64 = 0
    var shift: Int64 = 0
    while (c.pos < limit && shift < 64) {
        let byte = c.data[c.pos]
        c.pos += 1
        if (shift == 63 && UInt64(byte) > 1u64) {
            break
        }
        value = value | ((UInt64(byte) & 127u64) << shift)
        if (UInt64(byte) < 128u64) {
            return value
        }
        shift += 7
    }
    throw Exception("Invalid MEXC protobuf varint")
}

func mexcProtoUint32(c: MexcProtoCursor, limit: Int64): Int64 {
    if (c.pos < limit && UInt64(c.data[c.pos]) < 128u64) {
        let v = Int64(c.data[c.pos])
        c.pos += 1
        return v
    }
    let value = mexcProtoVarint(c, limit)
    if (value > 0xFFFFFFFFu64) {
        throw Exception("Invalid MEXC protobuf tag or length")
    }
    Int64(value)
}

func mexcInt64String(value: UInt64): String {
    if (value >= 0x8000000000000000u64) {
        let magnitude = (!value) + 1u64
        return "-" + magnitude.toString()
    }
    value.toString()
}

func mexcInt32Value(value: UInt64): Float64 {
    let u = value & 0xFFFFFFFFu64
    if (u >= 0x80000000u64) {
        return Float64(Int64(u) - 4294967296)
    }
    Float64(Int64(u))
}

func mexcField(name: String, kind: String): Dict {
    Dict([("name", name), ("kind", kind)])
}

func mexcMsgField(name: String, sub: Dict, repeated: Bool): Dict {
    Dict([("name", name), ("kind", "message"), ("sub", sub), ("repeated", repeated)])
}

func mexcWithExtra(base: Dict, extra: Array<(String, Any)>): Dict {
    let out = Dict(base)
    for (e in extra) {
        out.add(e[0], e[1])
    }
    out
}

func mexcLevelSchema(): Dict {
    Dict([
        ("1", mexcField("price", "string")),
        ("2", mexcField("quantity", "string"))])
}

func mexcDealLevelSchema(): Dict {
    Dict([
        ("1", mexcField("price", "string")),
        ("2", mexcField("quantity", "string")),
        ("3", mexcField("tradeType", "int32")),
        ("4", mexcField("time", "int64"))])
}

func mexcDepthsSchema(): Dict {
    let level = mexcLevelSchema()
    Dict([
        ("1", mexcMsgField("asks", level, true)),
        ("2", mexcMsgField("bids", level, true)),
        ("3", mexcField("eventType", "string")),
        ("4", mexcField("version", "string"))])
}

func mexcDealsSchema(): Dict {
    let item = mexcDealLevelSchema()
    Dict([
        ("1", mexcMsgField("deals", item, true)),
        ("2", mexcField("eventType", "string"))])
}

func mexcBookTickerSchema(): Dict {
    Dict([
        ("1", mexcField("bidPrice", "string")),
        ("2", mexcField("bidQuantity", "string")),
        ("3", mexcField("askPrice", "string")),
        ("4", mexcField("askQuantity", "string"))])
}

func mexcMiniTickerSchema(): Dict {
    let names = ArrayList<String>([
        "symbol", "price", "rate", "zonedRate", "high", "low", "volume", "quantity",
        "lastCloseRate", "lastCloseZonedRate", "lastCloseHigh", "lastCloseLow"])
    let out = Dict()
    for (i in 0..names.size) {
        out.add((i + 1).toString(), mexcField(names[i], "string"))
    }
    out
}

func mexcPrivateOrdersSchema(): Dict {
    let fields = ArrayList<String>([
        "id", "clientId", "price", "quantity", "amount", "avgPrice", "orderType", "tradeType",
        "isMaker", "remainAmount", "remainQuantity", "lastDealQuantity", "cumulativeQuantity",
        "cumulativeAmount", "status", "createTime", "market", "triggerType", "triggerPrice",
        "state", "ocoId", "routeFactor", "symbolId", "marketId", "marketCurrencyId", "currencyId"])
    let out = Dict()
    for (i in 0..fields.size) {
        let num = i + 1
        var kind = "string"
        if (num == 7 || num == 8 || num == 15 || num == 18 || num == 20) { kind = "int32" }
        if (num == 9) { kind = "bool" }
        if (num == 16) { kind = "int64" }
        out.add(num.toString(), mexcField(fields[i], kind))
    }
    out
}

func mexcPrivateDealsSchema(): Dict {
    Dict([
        ("1", mexcField("price", "string")),
        ("2", mexcField("quantity", "string")),
        ("3", mexcField("amount", "string")),
        ("4", mexcField("tradeType", "int32")),
        ("5", mexcField("isMaker", "bool")),
        ("6", mexcField("isSelfTrade", "bool")),
        ("7", mexcField("tradeId", "string")),
        ("8", mexcField("clientOrderId", "string")),
        ("9", mexcField("orderId", "string")),
        ("10", mexcField("feeAmount", "string")),
        ("11", mexcField("feeCurrency", "string")),
        ("12", mexcField("time", "int64"))])
}

func mexcPrivateAccountSchema(): Dict {
    Dict([
        ("1", mexcField("vcoinName", "string")),
        ("2", mexcField("coinId", "string")),
        ("3", mexcField("balanceAmount", "string")),
        ("4", mexcField("balanceAmountChange", "string")),
        ("5", mexcField("frozenAmount", "string")),
        ("6", mexcField("frozenAmountChange", "string")),
        ("7", mexcField("type", "string")),
        ("8", mexcField("time", "int64"))])
}

func mexcSpotKlineSchema(): Dict {
    Dict([
        ("1", mexcField("interval", "string")),
        ("2", mexcField("windowStart", "int64")),
        ("3", mexcField("openingPrice", "string")),
        ("4", mexcField("closingPrice", "string")),
        ("5", mexcField("highestPrice", "string")),
        ("6", mexcField("lowestPrice", "string")),
        ("7", mexcField("volume", "string")),
        ("8", mexcField("amount", "string")),
        ("9", mexcField("windowEnd", "int64"))])
}

func mexcWrapperSchema(): Dict {
    let bookTicker = mexcBookTickerSchema()
    let miniTicker = mexcMiniTickerSchema()
    let depths = mexcDepthsSchema()
    let deals = mexcDealsSchema()
    let level = mexcLevelSchema()
    let increaseDepthsBatch = Dict([
        ("1", mexcMsgField("items", depths, true)),
        ("2", mexcField("eventType", "string"))])
    let bookTickerBatch = Dict([
        ("1", mexcMsgField("items", bookTicker, true))])
    let miniTickers = Dict([
        ("1", mexcMsgField("items", miniTicker, true))])
    let aggreDepths = mexcWithExtra(depths, [
        ("4", mexcField("fromVersion", "string")),
        ("5", mexcField("toVersion", "string"))])
    return Dict([
        ("1", mexcField("channel", "string")),
        ("3", mexcField("symbol", "string")),
        ("4", mexcField("symbolId", "string")),
        ("5", mexcField("createTime", "int64")),
        ("6", mexcField("sendTime", "int64")),
        ("301", mexcMsgField("publicDeals", deals, false)),
        ("302", mexcMsgField("publicIncreaseDepths", depths, false)),
        ("303", mexcMsgField("publicLimitDepths", depths, false)),
        ("304", mexcMsgField("privateOrders", mexcPrivateOrdersSchema(), false)),
        ("305", mexcMsgField("publicBookTicker", bookTicker, false)),
        ("306", mexcMsgField("privateDeals", mexcPrivateDealsSchema(), false)),
        ("307", mexcMsgField("privateAccount", mexcPrivateAccountSchema(), false)),
        ("308", mexcMsgField("publicSpotKline", mexcSpotKlineSchema(), false)),
        ("309", mexcMsgField("publicMiniTicker", miniTicker, false)),
        ("310", mexcMsgField("publicMiniTickers", miniTickers, false)),
        ("311", mexcMsgField("publicBookTickerBatch", bookTickerBatch, false)),
        ("312", mexcMsgField("publicIncreaseDepthsBatch", increaseDepthsBatch, false)),
        ("313", mexcMsgField("publicAggreDepths", aggreDepths, false)),
        ("314", mexcMsgField("publicAggreDeals", deals, false)),
        ("315", mexcMsgField("publicAggreBookTicker", bookTicker, false))])
}

func mexcReadMessage(c: MexcProtoCursor, schema: Dict, limit: Int64): Dict {
    let result = Dict()
    var groupDepth: Int64 = 0
    while (c.pos < limit) {
        let tag = mexcProtoUint32(c, limit)
        if (tag < 8) {
            throw Exception("Invalid MEXC protobuf tag")
        }
        let wire = tag & 7
        let fieldNum = (tag >> 3).toString()
        var field: ?Dict = None
        if (groupDepth == 0 && schema.contains(fieldNum)) {
            if (let Some(fd) <- (schema.jsGet(fieldNum) as Dict)) {
                field = Some(fd)
            }
        }
        if (wire == 2) {
            let size = mexcProtoUint32(c, limit)
            let next = c.pos + size
            if (next > limit) {
                throw Exception("Truncated MEXC protobuf field")
            }
            if (let Some(fd) <- field) {
                let name = AnyToStr(fd.jsGet("name"))
                let kind = AnyToStr(fd.jsGet("kind"))
                if (kind == "message") {
                    let sub = AsDict(fd.jsGet("sub"))
                    let item = mexcReadMessage(c, sub, next)
                    if (Truthy(fd.jsGet("repeated"))) {
                        var list: ArrayList<Any>
                        if (let Some(existing) <- (result.jsGet(name) as ArrayList<Any>)) {
                            list = existing
                        } else {
                            list = ArrayList<Any>()
                            result.add(name, list)
                        }
                        list.add(item)
                    } else {
                        result.add(name, item)
                    }
                } else {
                    let bytes = c.data[c.pos..next]
                    // TextDecoder semantics: malformed UTF-8 is replaced (U+FFFD) instead of
                    // throwing and rejecting the whole binary frame.
                    result.add(name, WsDecodeUtf8(bytes))
                }
            }
            c.pos = next
        } else if (wire == 0) {
            let value = mexcProtoVarint(c, limit)
            if (let Some(fd) <- field) {
                let name = AnyToStr(fd.jsGet("name"))
                let kind = AnyToStr(fd.jsGet("kind"))
                if (kind == "int64") {
                    result.add(name, mexcInt64String(value))
                } else if (kind == "int32") {
                    result.add(name, mexcInt32Value(value))
                } else if (kind == "bool") {
                    result.add(name, value != 0u64)
                }
            }
        } else if (wire == 1 || wire == 5) {
            c.pos += if (wire == 1) { 8 } else { 4 }
        } else if (wire == 3) {
            groupDepth += 1
        } else if (wire == 4 && groupDepth > 0) {
            groupDepth -= 1
        } else {
            throw Exception("Invalid MEXC protobuf wire type")
        }
    }
    if (c.pos != limit || groupDepth != 0) {
        throw Exception("Truncated MEXC protobuf message")
    }
    result
}

/** Decode one MEXC PushDataV3ApiWrapper binary frame into a Dict. */
public func DecodeMexcProto(data: Array<Byte>): Dict {
    let cursor = MexcProtoCursor(data)
    mexcReadMessage(cursor, mexcWrapperSchema(), Int64(data.size))
}