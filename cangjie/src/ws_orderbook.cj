// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// WebSocket order book mirroring ts/src/base/ws/{OrderBook,OrderBookSide}.ts. `WsOrderBook`
// extends Dict so it is also the unified order-book structure (the runtime alias
// `OrderBook = WsOrderBook`); the sides are sorted arrays of price levels with price indexes kept in
// parallel (`OrderBookSide` implements `WsArrayLike`, so generated `.size` / iteration bridges
// work unchanged).

package ccxt

import std.collection.*
import std.sync.*

func wsOptInt(value: Any): ?Int64 {
    if (let Some(i) <- (value as Int64)) { return Some(i) }
    if (let Some(f) <- (value as Float64)) {
        if (!f.isNaN()) { return Some(Int64(f)) }
    }
    None
}

func wsLevelsOf(value: Any): ArrayList<Any> {
    if (let Some(list) <- (value as ArrayList<Any>)) { return list }
    if (let Some(like) <- (value as WsArrayLike)) { return like.items() }
    if (let Some(list) <- (value as ArrayList<?Float64>)) {
        let out = ArrayList<Any>()
        for (v in list) { out.add(OptToAny(v)) }
        return out
    }
    if (let Some(list) <- (value as ArrayList<Float64>)) { return AnyList(list) }
    if (let Some(list) <- (value as ArrayList<Int64>)) { return AnyList(list) }
    if (let Some(list) <- (value as ArrayList<String>)) { return AnyList(list) }
    if (let Some(list) <- (value as ArrayList<Dict>)) { return AnyList(list) }
    ArrayList<Any>()
}

func wsCopyRow(row: ArrayList<Any>): ArrayList<Any> {
    let out = ArrayList<Any>()
    for (v in row) {
        out.add(v)
    }
    out
}

func wsBisectLeft(index: ArrayList<Float64>, target: Float64): Int64 {
    var low: Int64 = 0
    var high: Int64 = index.size - 1
    while (low <= high) {
        let mid = (low + high) / 2
        if (index[mid] - target < 0.0) {
            low = mid + 1
        } else {
            high = mid - 1
        }
    }
    low
}

func wsStringLess(a: String, b: String): Bool {
    let ab = a.toArray()
    let bb = b.toArray()
    let n = if (ab.size < bb.size) { ab.size } else { bb.size }
    for (i in 0..n) {
        let x = Int64(UInt64(ab[i]))
        let y = Int64(UInt64(bb[i]))
        if (x < y) { return true }
        if (x > y) { return false }
    }
    ab.size < bb.size
}

/** JS `<` on dynamic order ids: strings compare lexicographically, other operands numerically. */
func wsJsLessThan(a: Any, b: Any): Bool {
    if (IsNull(a) || IsNull(b)) { return false }
    if (let Some(sa) <- (a as String)) {
        if (let Some(sb) <- (b as String)) {
            return wsStringLess(sa, sb)
        }
    }
    let x = Num(a)
    let y = Num(b)
    if (x.isNaN() || y.isNaN()) { return false }
    x < y
}

/** One side of a websocket order book (asks or bids), sorted by signed price. */
public open class OrderBookSide <: WsArrayLike {
    public var rows: ArrayList<Any> = ArrayList<Any>()
    public var index: ArrayList<Float64> = ArrayList<Float64>()
    public var depth: Int64 = 9007199254740991
    public var side: Bool = false
    let sideMutex = Mutex()

    public init() {}

    /** Snapshot view: rows are replaced copy-on-write, so the returned list is safe to iterate. */
    public func items(): ArrayList<Any> {
        synchronized(this.sideMutex) {
            let out = ArrayList<Any>()
            for (row in this.rows) {
                out.add(row)
            }
            out
        }
    }

    public func setup(deltas: ArrayList<Any>, depth: ?Int64): Unit {
        if (let Some(d) <- depth) {
            if (d > 0) {
                synchronized(this.sideMutex) {
                    this.depth = d
                }
            }
        }
        for (delta in deltas) {
            let row = wsLevelsOf(delta)
            if (row.size >= 2) {
                this.storeArray(row)
            }
        }
    }

    public open func storeArray(delta: ArrayList<Any>): Unit {
        if (delta.size < 2) { return }
        synchronized(this.sideMutex) {
            let price = Num(delta[0])
            let size = delta[1]
            let indexPrice = if (this.side) { -price } else { price }
            let idx = wsBisectLeft(this.index, indexPrice)
            let found = idx < this.index.size && this.index[idx] == indexPrice
            if (Truthy(size)) {
                if (found) {
                    if (let Some(row) <- (this.rows[idx] as ArrayList<Any>)) {
                        let updated = wsCopyRow(row)
                        if (updated.size > 1) { updated[1] = size } else { updated.add(size) }
                        this.rows[idx] = updated
                    }
                } else {
                    this.index.add(indexPrice, at: idx)
                    this.rows.add(wsCopyRow(delta), at: idx)
                }
            } else if (found) {
                this.index.remove(at: idx)
                this.rows.remove(at: idx)
            }
        }
    }

    public open func store(price: Any, size: Any): Unit {
        let delta = ArrayList<Any>()
        delta.add(price)
        delta.add(size)
        this.storeArray(delta)
    }

    public open func limit(): Unit {
        synchronized(this.sideMutex) {
            if (this.rows.size > this.depth) {
                while (this.rows.size > this.depth) {
                    let last = this.rows.size - 1
                    this.rows.remove(at: last)
                    this.index.remove(at: last)
                }
            }
        }
    }

    public open func copy(): OrderBookSide {
        var snapshot = ArrayList<ArrayList<Any>>()
        var copiedDepth: Int64 = 9007199254740991
        var copiedSide = false
        synchronized(this.sideMutex) {
            copiedDepth = this.depth
            copiedSide = this.side
            for (row in this.rows) {
                if (let Some(r) <- (row as ArrayList<Any>)) {
                    snapshot.add(wsCopyRow(r))
                }
            }
        }
        let out = OrderBookSide()
        out.depth = copiedDepth
        out.side = copiedSide
        for (row in snapshot) {
            out.storeArray(row)
        }
        out
    }
}

public open class CountedOrderBookSide <: OrderBookSide {
    public init() {
        super()
    }

    public func store(price: Any, size: Any): Unit {
        throw NotSupported("CountedOrderBookSide.store() is not supported, use storeArray([price, size, count]) instead")
    }

    public func storeArray(delta: ArrayList<Any>): Unit {
        if (delta.size < 2) { return }
        synchronized(this.sideMutex) {
            let price = Num(delta[0])
            let size = delta[1]
            let count = if (delta.size > 2) { delta[2] } else { NULL }
            let indexPrice = if (this.side) { -price } else { price }
            let idx = wsBisectLeft(this.index, indexPrice)
            let found = idx < this.index.size && this.index[idx] == indexPrice
            if (Truthy(size) && Truthy(count)) {
                if (found) {
                    if (let Some(row) <- (this.rows[idx] as ArrayList<Any>)) {
                        let updated = wsCopyRow(row)
                        while (updated.size < 3) { updated.add(NULL) }
                        updated[1] = size
                        updated[2] = count
                        this.rows[idx] = updated
                    }
                } else {
                    this.index.add(indexPrice, at: idx)
                    this.rows.add(wsCopyRow(delta), at: idx)
                }
            } else if (found) {
                this.index.remove(at: idx)
                this.rows.remove(at: idx)
            }
        }
    }

    public open func copy(): OrderBookSide {
        var snapshot = ArrayList<ArrayList<Any>>()
        var copiedDepth: Int64 = 9007199254740991
        var copiedSide = false
        synchronized(this.sideMutex) {
            copiedDepth = this.depth
            copiedSide = this.side
            for (row in this.rows) {
                if (let Some(r) <- (row as ArrayList<Any>)) {
                    snapshot.add(wsCopyRow(r))
                }
            }
        }
        let out = CountedOrderBookSide()
        out.depth = copiedDepth
        out.side = copiedSide
        for (row in snapshot) {
            out.storeArray(row)
        }
        out
    }
}

public open class IndexedOrderBookSide <: OrderBookSide {
    public var hashmap: Dict = SyncDict()

    public init() {
        super()
        this.hashmap = SyncDict()
    }

    public func store(price: Any, size: Any): Unit {
        throw NotSupported("IndexedOrderBookSide.store() is not supported, use storeArray([price, size, id]) instead")
    }

    public func storeArray(delta: ArrayList<Any>): Unit {
        if (delta.size < 2) { return }
        synchronized(this.sideMutex) {
            let priceAny = delta[0]
            let sizeAny = delta[1]
            let idAny = if (delta.size > 2) { delta[2] } else { NULL }
            let idKey = wsAnyKey(idAny)
            var indexPrice: Float64 = 0.0
            let hasPrice = !IsNull(priceAny)
            if (hasPrice) {
                let p = Num(priceAny)
                indexPrice = if (this.side) { -p } else { p }
            }
            if (Truthy(sizeAny)) {
                if (this.hashmap.contains(idKey)) {
                    let oldPrice = Num(this.hashmap.jsGet(idKey))
                    if (!hasPrice || indexPrice == 0.0) {
                        indexPrice = oldPrice
                    }
                    // TS mirrors `delta[0] = Math.abs(index_price)` when the delta omits the price
                    let absPrice = if (indexPrice < 0.0) { -indexPrice } else { indexPrice }
                    delta[0] = absPrice
                    if (indexPrice == oldPrice) {
                        var cursor = wsBisectLeft(this.index, indexPrice)
                        var found = false
                        while (cursor < this.rows.size) {
                            var rowMatches = false
                            if (let Some(row) <- (this.rows[cursor] as ArrayList<Any>)) {
                                if (row.size > 2 && wsAnyKey(row[2]) == idKey) {
                                    rowMatches = true
                                }
                            }
                            if (rowMatches) {
                                this.index[cursor] = indexPrice
                                this.rows[cursor] = wsCopyRow(delta)
                                found = true
                                break
                            }
                            cursor += 1
                        }
                        if (found) { return }
                    } else {
                        var cursor = wsBisectLeft(this.index, oldPrice)
                        while (cursor < this.rows.size) {
                            var rowMatches = false
                            if (let Some(row) <- (this.rows[cursor] as ArrayList<Any>)) {
                                if (row.size > 2 && wsAnyKey(row[2]) == idKey) {
                                    rowMatches = true
                                }
                            }
                            if (rowMatches) {
                                this.rows.remove(at: cursor)
                                this.index.remove(at: cursor)
                                break
                            }
                            cursor += 1
                        }
                    }
                }
                this.hashmap.add(idKey, indexPrice)
                var idx = wsBisectLeft(this.index, indexPrice)
                // keep same-price rows ordered by id (TS: `this[index][2] < id`)
                while (idx < this.rows.size && this.index[idx] == indexPrice) {
                    var rowId: Any = NULL
                    if (let Some(row) <- (this.rows[idx] as ArrayList<Any>)) {
                        if (row.size > 2) { rowId = row[2] }
                    }
                    if (!wsJsLessThan(rowId, idAny)) { break }
                    idx += 1
                }
                this.index.add(indexPrice, at: idx)
                this.rows.add(wsCopyRow(delta), at: idx)
            } else if (this.hashmap.contains(idKey)) {
                let oldPrice = Num(this.hashmap.jsGet(idKey))
                var removed = false
                var cursor = wsBisectLeft(this.index, oldPrice)
                while (cursor < this.rows.size) {
                    var rowMatches = false
                    if (let Some(row) <- (this.rows[cursor] as ArrayList<Any>)) {
                        if (row.size > 2 && wsAnyKey(row[2]) == idKey) {
                            rowMatches = true
                        }
                    }
                    if (rowMatches) {
                        this.rows.remove(at: cursor)
                        this.index.remove(at: cursor)
                        removed = true
                        break
                    }
                    cursor += 1
                }
                if (!removed) {
                    for (i in 0..this.rows.size) {
                        var rowMatches = false
                        if (let Some(row) <- (this.rows[i] as ArrayList<Any>)) {
                            if (row.size > 2 && wsAnyKey(row[2]) == idKey) {
                                rowMatches = true
                            }
                        }
                        if (rowMatches) {
                            this.rows.remove(at: i)
                            this.index.remove(at: i)
                            break
                        }
                    }
                }
                this.hashmap.remove(idKey)
            }
        }
    }

    public open func limit(): Unit {
        synchronized(this.sideMutex) {
            if (this.rows.size > this.depth) {
                while (this.rows.size > this.depth) {
                    let last = this.rows.size - 1
                    if (let Some(row) <- (this.rows[last] as ArrayList<Any>)) {
                        if (row.size > 2) {
                            this.hashmap.remove(wsAnyKey(row[2]))
                        }
                    }
                    this.rows.remove(at: last)
                    this.index.remove(at: last)
                }
            }
        }
    }

    public open func copy(): OrderBookSide {
        var snapshot = ArrayList<ArrayList<Any>>()
        var copiedDepth: Int64 = 9007199254740991
        var copiedSide = false
        synchronized(this.sideMutex) {
            copiedDepth = this.depth
            copiedSide = this.side
            for (row in this.rows) {
                if (let Some(r) <- (row as ArrayList<Any>)) {
                    snapshot.add(wsCopyRow(r))
                }
            }
        }
        let out = IndexedOrderBookSide()
        out.depth = copiedDepth
        out.side = copiedSide
        for (row in snapshot) {
            out.storeArray(row)
        }
        out
    }
}

public class Asks <: OrderBookSide {
    public init() { super() }
}

public class Bids <: OrderBookSide {
    public init() {
        super()
        this.side = true
    }
}

public class CountedAsks <: CountedOrderBookSide {
    public init() { super() }
}

public class CountedBids <: CountedOrderBookSide {
    public init() {
        super()
        this.side = true
    }
}

public class IndexedAsks <: IndexedOrderBookSide {
    public init() { super() }
}

public class IndexedBids <: IndexedOrderBookSide {
    public init() {
        super()
        this.side = true
    }
}

/** The websocket order book (also the unified order book structure: this class extends Dict). */
public open class WsOrderBook <: Dict {
    public var asks: OrderBookSide = OrderBookSide()
    public var bids: OrderBookSide = OrderBookSide()
    public var timestamp: ?Int64 = None
    public var datetime: ?String = None
    public var nonce: ?Int64 = None
    public var symbol: ?String = None
    public var cache: ArrayList<Any> = ArrayList<Any>()
    private let bookMutex = Mutex()

    public init() {
        super()
    }

    // Locked Dict surface: generated code reads/writes timestamp/nonce/symbol through
    // `book.add(...)` / `book.jsGet(...)` while the receive thread updates the book.
    public func add(k: String, v: Any): Unit {
        synchronized(this.bookMutex) {
            super.add(k, v)
        }
    }

    public func merge(o: Dict): Unit {
        let ks = o.keys()
        synchronized(this.bookMutex) {
            for (k in ks) {
                super.add(k, o.jsGet(k))
            }
        }
    }

    public func keys(): ArrayList<String> {
        synchronized(this.bookMutex) {
            let out = ArrayList<String>()
            for (k in super.keys()) {
                out.add(k)
            }
            out
        }
    }

    public func values(): ArrayList<Any> {
        synchronized(this.bookMutex) {
            let out = ArrayList<Any>()
            for (k in super.keys()) {
                out.add(super.jsGet(k))
            }
            out
        }
    }

    public func contains(k: String): Bool {
        synchronized(this.bookMutex) {
            super.contains(k)
        }
    }

    public func remove(k: String): Unit {
        synchronized(this.bookMutex) {
            super.remove(k)
        }
    }

    public func get(k: String): ?Any {
        synchronized(this.bookMutex) {
            super.get(k)
        }
    }

    public func jsGet(k: String): Any {
        synchronized(this.bookMutex) {
            super.jsGet(k)
        }
    }

    public open func newAsks(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = Asks()
        s.setup(levels, Some(depth))
        s
    }

    public open func newBids(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = Bids()
        s.setup(levels, Some(depth))
        s
    }

    public open func newEmpty(): WsOrderBook {
        WsOrderBook()
    }

    public func setup(snapshot: Dict, depth: ?Int64): Unit {
        synchronized(this.bookMutex) {
            var d: Int64 = 9007199254740991
            if (let Some(dd) <- depth) {
                if (dd > 0) { d = dd }
            }
            this.asks = this.newAsks(wsLevelsOf(snapshot.jsGet("asks")), d)
            this.bids = this.newBids(wsLevelsOf(snapshot.jsGet("bids")), d)
            this.timestamp = wsOptInt(snapshot.jsGet("timestamp"))
            if (this.timestamp.isSome()) {
                this.datetime = Some(Iso8601(this.timestamp.getOrThrow()))
            } else {
                this.datetime = None
            }
            this.nonce = wsOptInt(snapshot.jsGet("nonce"))
            if (let Some(sym) <- (snapshot.jsGet("symbol") as String)) {
                this.symbol = Some(sym)
            } else {
                this.symbol = None
            }
            if (!IsNull(snapshot.jsGet("outcome"))) {
                super.add("outcome", snapshot.jsGet("outcome"))
                super.add("outcomeId", snapshot.jsGet("outcomeId"))
                super.add("market", snapshot.jsGet("market"))
                this.symbol = None
            }
            this.syncDictLocked()
        }
    }

    private func syncDictLocked(): Unit {
        super.add("bids", this.bids)
        super.add("asks", this.asks)
        super.add("timestamp", OptToAny(this.timestamp))
        super.add("datetime", OptToAny(this.datetime))
        super.add("nonce", OptToAny(this.nonce))
        if (this.symbol.isSome()) {
            super.add("symbol", this.symbol.getOrThrow())
        } else {
            super.remove("symbol")
        }
    }

    public func syncDict(): Unit {
        synchronized(this.bookMutex) {
            this.syncDictLocked()
        }
    }

    public func limit(): WsOrderBook {
        synchronized(this.bookMutex) {
            this.asks.limit()
            this.bids.limit()
            this
        }
    }

    public func update(snapshot: Dict): WsOrderBook {
        synchronized(this.bookMutex) {
            let snapNonce = wsOptInt(snapshot.jsGet("nonce"))
            if (snapNonce.isSome() && this.nonce.isSome() && snapNonce.getOrThrow() <= this.nonce.getOrThrow()) {
                return this
            }
            this.resetLocked(snapshot)
            this
        }
    }

    public func reset(snapshot: Dict): WsOrderBook {
        synchronized(this.bookMutex) {
            this.resetLocked(snapshot)
            this
        }
    }

    private func resetLocked(snapshot: Dict): Unit {
        let asksLevels = wsLevelsOf(snapshot.jsGet("asks"))
        let bidsLevels = wsLevelsOf(snapshot.jsGet("bids"))
        this.asks = this.newAsks(asksLevels, this.asks.depth)
        this.bids = this.newBids(bidsLevels, this.bids.depth)
        this.nonce = wsOptInt(snapshot.jsGet("nonce"))
        this.timestamp = wsOptInt(snapshot.jsGet("timestamp"))
        if (this.timestamp.isSome()) {
            this.datetime = Some(Iso8601(this.timestamp.getOrThrow()))
        } else {
            this.datetime = None
        }
        if (let Some(sym) <- (snapshot.jsGet("symbol") as String)) {
            this.symbol = Some(sym)
        } else {
            this.symbol = None
        }
        // prediction-market identity — only attach when present, and drop the unused symbol key
        if (!IsNull(snapshot.jsGet("outcome"))) {
            super.add("outcome", snapshot.jsGet("outcome"))
            super.add("outcomeId", snapshot.jsGet("outcomeId"))
            super.add("market", snapshot.jsGet("market"))
            this.symbol = None
        }
        this.syncDictLocked()
    }

    public func copy(): WsOrderBook {
        synchronized(this.bookMutex) {
            let out = this.newEmpty()
            out.asks = this.asks.copy()
            out.bids = this.bids.copy()
            out.nonce = this.nonce
            out.timestamp = this.timestamp
            out.datetime = this.datetime
            let hasOutcome = super.contains("outcome") && !IsNull(super.jsGet("outcome"))
            if (hasOutcome) {
                out.add("outcome", super.jsGet("outcome"))
                out.add("outcomeId", super.jsGet("outcomeId"))
                out.add("market", super.jsGet("market"))
                out.symbol = None
            } else {
                out.symbol = this.symbol
                for (k in ArrayList<String>(["outcome", "outcomeId", "market"])) {
                    if (super.contains(k)) {
                        out.add(k, super.jsGet(k))
                    }
                }
            }
            out.syncDict()
            out
        }
    }
}

public class IndexedOrderBook <: WsOrderBook {
    public init() { super() }

    public func newAsks(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = IndexedAsks()
        s.setup(levels, Some(depth))
        s
    }

    public func newBids(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = IndexedBids()
        s.setup(levels, Some(depth))
        s
    }

    public func newEmpty(): WsOrderBook {
        IndexedOrderBook()
    }
}

public class CountedOrderBook <: WsOrderBook {
    public init() { super() }

    public func newAsks(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = CountedAsks()
        s.setup(levels, Some(depth))
        s
    }

    public func newBids(levels: ArrayList<Any>, depth: Int64): OrderBookSide {
        let s = CountedBids()
        s.setup(levels, Some(depth))
        s
    }

    public func newEmpty(): WsOrderBook {
        CountedOrderBook()
    }
}

/** Converts an order book value from the dynamic world into a WsOrderBook instance. */
public func AsOrderBook(x: Any): WsOrderBook {
    if (let Some(b) <- (x as WsOrderBook)) {
        return b
    }
    if (IsNull(x)) {
        return WsOrderBook()
    }
    let d = AsDict(x)
    let book = WsOrderBook()
    book.setup(d, None)
    book
}