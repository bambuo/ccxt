// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// WebSocket caches mirroring ts/src/base/ws/Cache.ts: JS arrays are not subclassable here, so
// each cache owns an ordered `ArrayList<Any>` and exposes it through `WsArrayLike` — the runtime
// bridges (`AsArr`, `AsDictArr`, `Size`) unwrap that interface, and generated code calls
// `append` / `getLimit` / `clear` exactly as it does on the TS Array subclass.
//
// Concurrency: the receive thread writes caches while user threads read them through `getLimit`,
// `AsArr(cache)` / `Size(cache)` and the `hashmap` field. Every cache owns a Mutex; reads return a
// locked snapshot of the outer list, and dictionary-valued rows are stored as SyncDict so their
// per-key access is mutex-guarded too.

package ccxt

import std.collection.*
import std.sync.*

/** Any hand-written JS-array-shaped runtime container (ArrayCache*, OrderBookSide). */
public interface WsArrayLike {
    func items(): ArrayList<Any>
}

/**
 * A Mutex-guarded `Dict` for the maps shared between WS receive/handler threads and watch
 * callers (`client.futures/subscriptions/rejections`, `orderbooks`, `trades`, `tickers`, ...).
 * `Dict` exposes its operations as `open` so generated code calling `d.add/jsGet/contains` on a
 * field typed `Dict` still dispatches through these locked overrides.
 */
public class SyncDict <: Dict {
    private let mutex = Mutex()

    public init() { super() }
    public init(entries: Array<(String, Any)>) { super(entries) }
    public init(src: Dict) { super(src) }

    public func add(k: String, v: Any): Unit {
        synchronized(this.mutex) { super.add(k, v) }
    }

    public func merge(o: Dict): Unit {
        let ks = o.keys()
        synchronized(this.mutex) {
            for (k in ks) {
                super.add(k, o.jsGet(k))
            }
        }
    }

    public func keys(): ArrayList<String> {
        let out = ArrayList<String>()
        synchronized(this.mutex) {
            for (k in super.keys()) {
                out.add(k)
            }
        }
        out
    }

    public func values(): ArrayList<Any> {
        let out = ArrayList<Any>()
        synchronized(this.mutex) {
            for (k in super.keys()) {
                out.add(super.jsGet(k))
            }
        }
        out
    }

    public func contains(k: String): Bool {
        var found = false
        synchronized(this.mutex) { found = super.contains(k) }
        found
    }

    public func remove(k: String): Unit {
        synchronized(this.mutex) { super.remove(k) }
    }

    public func get(k: String): ?Any {
        var out: ?Any = None
        synchronized(this.mutex) { out = super.get(k) }
        out
    }

    public func jsGet(k: String): Any {
        var out: Any = NULL
        synchronized(this.mutex) { out = super.jsGet(k) }
        out
    }
}

/** Normalizes an OHLCV row (list or the tuple the Cangjie backend uses for OHLCV) to a list. */
func wsOhlcvRowOf(item: Any): ArrayList<Any> {
    if (let Some(list) <- (item as ArrayList<Any>)) {
        return list
    }
    if (let Some(t) <- (item as (?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64))) {
        let row = ArrayList<Any>()
        row.add(OptToAny(t[0]))
        row.add(OptToAny(t[1]))
        row.add(OptToAny(t[2]))
        row.add(OptToAny(t[3]))
        row.add(OptToAny(t[4]))
        row.add(OptToAny(t[5]))
        return row
    }
    if (let Some(t) <- (item as (Float64, Float64, Float64, Float64, Float64, Float64))) {
        let row = ArrayList<Any>()
        row.add(t[0])
        row.add(t[1])
        row.add(t[2])
        row.add(t[3])
        row.add(t[4])
        row.add(t[5])
        return row
    }
    ArrayList<Any>()
}

/** Key string used for dictionary bookkeeping on a dynamic value (JS property-key coercion). */
func wsAnyKey(value: Any): String {
    if (IsNull(value)) { return "undefined" }
    AnyToStr(value)
}

/** Converts a value coming from the dynamic world into an ArrayList<Any> when possible. */
func wsDynamicList(value: Any): ArrayList<Any> {
    if (let Some(list) <- (value as ArrayList<Any>)) {
        return list
    }
    if (let Some(list) <- (value as ArrayList<Float64>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (value as ArrayList<Int64>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (value as ArrayList<String>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (value as ArrayList<Bool>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (value as ArrayList<Dict>)) {
        return AnyList(list)
    }
    if (let Some(list) <- (value as ArrayList<ArrayList<Float64>>)) {
        return AnyList(list)
    }
    if (let Some(like) <- (value as WsArrayLike)) {
        return like.items()
    }
    ArrayList<Any>()
}

func wsDictGetInt(d: Dict, key: String, fallback: Int64): Int64 {
    if (let Some(v) <- (d.jsGet(key) as Int64)) {
        return v
    }
    if (let Some(v) <- (d.jsGet(key) as Float64)) {
        return Int64(v)
    }
    fallback
}

/** Store dictionary rows as SyncDict so concurrent field reads never hit an unsynchronised map. */
func wsStoredItem(item: Any): Any {
    if (item is SyncDict) { return item }
    if (let Some(d) <- (item as Dict)) {
        return SyncDict(d)
    }
    item
}

func wsCopyWsList(list: ArrayList<Any>): ArrayList<Any> {
    let out = ArrayList<Any>()
    for (v in list) {
        out.add(v)
    }
    out
}

public open class ArrayCache <: WsArrayLike {
    public var maxSize: ?Int64 = None
    public var hashmap: Dict = SyncDict()
    public var nestedNewUpdatesBySymbol: Bool = false
    public var newUpdatesBySymbol: Dict = SyncDict()
    public var seenUpdatesBySymbol: Dict = SyncDict()
    public var seenUpdatesAll: Dict = SyncDict()
    public var clearUpdatesBySymbol: Dict = SyncDict()
    public var allNewUpdates: Int64 = 0
    public var clearAllUpdates: Bool = false
    var list: ArrayList<Any> = ArrayList<Any>()
    let cacheMutex = Mutex()

    public init() {}
    public init(maxSize: Int64) { this.maxSize = Some(maxSize) }
    public init(maxSize: ?Int64) { this.maxSize = maxSize }
    public init(maxSize: Float64) { this.maxSize = Some(Int64(maxSize)) }
    public init(maxSize: Any) { this.maxSize = DynOptInt(maxSize) }

    public open func items(): ArrayList<Any> {
        synchronized(this.cacheMutex) {
            wsCopyWsList(this.list)
        }
    }

    /** Append without touching the update counters (used by the keyed subclasses). */
    public func appendRaw(item: Any): Unit {
        synchronized(this.cacheMutex) {
            this.appendRawLocked(wsStoredItem(item))
        }
    }

    func appendRawLocked(item: Any): Unit {
        if (let Some(max) <- this.maxSize) {
            if (max > 0 && this.list.size == max) {
                this.removeAtLocked(0)
            }
        }
        this.list.add(item)
    }

    func removeAtLocked(index: Int64): Any {
        let removed = this.list[index]
        this.list.remove(at: index)
        removed
    }

    public open func removeAt(index: Int64): Any {
        synchronized(this.cacheMutex) {
            this.removeAtLocked(index)
        }
    }

    public open func getLimit(symbol: ?String, limit: ?Int64): ?Int64 {
        synchronized(this.cacheMutex) {
            var newUpdatesValue: ?Int64 = None
            if (symbol.isNone()) {
                newUpdatesValue = Some(this.allNewUpdates)
                this.clearAllUpdates = true
            } else {
                let key = symbol.getOrThrow()
                if (this.newUpdatesBySymbol.contains(key)) {
                    newUpdatesValue = Some(wsDictGetInt(this.newUpdatesBySymbol, key, 0))
                }
                this.clearUpdatesBySymbol.add(key, true)
            }
            if (newUpdatesValue.isNone()) {
                return limit
            }
            if (limit.isSome()) {
                let l = limit.getOrThrow()
                let n = newUpdatesValue.getOrThrow()
                return if (n < l) { Some(n) } else { Some(l) }
            }
            newUpdatesValue
        }
    }

    public open func clear(): Unit {
        synchronized(this.cacheMutex) {
            this.list.clear()
            this.hashmap = SyncDict()
            this.newUpdatesBySymbol = SyncDict()
            this.seenUpdatesBySymbol = SyncDict()
            this.seenUpdatesAll = SyncDict()
            this.clearUpdatesBySymbol = SyncDict()
            this.allNewUpdates = 0
            this.clearAllUpdates = false
        }
    }

    public open func append(item: Any): Unit {
        synchronized(this.cacheMutex) {
            let stored = wsStoredItem(item)
            this.appendRawLocked(stored)
            if (this.clearAllUpdates) {
                this.clearAllUpdates = false
                this.allNewUpdates = 0
                this.seenUpdatesAll = SyncDict()
            }
            let symbolKey = wsAnyKey(Prop(stored, "symbol"))
            if (this.clearUpdatesBySymbol.contains(symbolKey) && Truthy(this.clearUpdatesBySymbol.jsGet(symbolKey))) {
                this.clearUpdatesBySymbol.add(symbolKey, false)
                this.newUpdatesBySymbol.add(symbolKey, Int64(0))
            }
            let count = wsDictGetInt(this.newUpdatesBySymbol, symbolKey, 0) + 1
            this.newUpdatesBySymbol.add(symbolKey, count)
            this.allNewUpdates += 1
        }
    }
}

public class ArrayCacheByTimestamp <: WsArrayLike {
    public var maxSize: ?Int64 = None
    public var hashmap: Dict = SyncDict()
    public var sizeTracker: ArrayList<String> = ArrayList<String>()
    public var newUpdates: Int64 = 0
    public var clearUpdates: Bool = false
    var list: ArrayList<Any> = ArrayList<Any>()
    let tsMutex = Mutex()

    public init() {}
    public init(maxSize: Int64) { this.maxSize = Some(maxSize) }
    public init(maxSize: ?Int64) { this.maxSize = maxSize }
    public init(maxSize: Float64) { this.maxSize = Some(Int64(maxSize)) }
    public init(maxSize: Any) { this.maxSize = DynOptInt(maxSize) }

    public func items(): ArrayList<Any> {
        synchronized(this.tsMutex) {
            let out = ArrayList<Any>()
            for (item in this.list) {
                if (let Some(row) <- (item as ArrayList<Any>)) {
                    let copy = ArrayList<Any>()
                    for (v in row) {
                        copy.add(v)
                    }
                    out.add(copy)
                } else {
                    out.add(item)
                }
            }
            out
        }
    }

    public func getLimit(symbol: ?String, limit: ?Int64): ?Int64 {
        synchronized(this.tsMutex) {
            this.clearUpdates = true
            if (limit.isNone()) {
                return Some(this.newUpdates)
            }
            let l = limit.getOrThrow()
            return if (this.newUpdates < l) { Some(this.newUpdates) } else { Some(l) }
        }
    }

    public open func clear(): Unit {
        synchronized(this.tsMutex) {
            this.list.clear()
            this.hashmap = SyncDict()
            this.sizeTracker.clear()
            this.newUpdates = 0
            this.clearUpdates = false
        }
    }

    public func append(item: Any): Unit {
        let row = wsOhlcvRowOf(item)
        if (row.size == 0) { return }
        synchronized(this.tsMutex) {
            let tsKey = wsAnyKey(row[0])
            if (this.hashmap.contains(tsKey)) {
                let reference = this.hashmap.jsGet(tsKey)
                if (!Eq(reference, row)) {
                    if (let Some(refRow) <- (reference as ArrayList<Any>)) {
                        let n = row.size
                        for (i in 0..n) {
                            if (i < refRow.size) {
                                refRow[i] = row[i]
                            } else {
                                refRow.add(row[i])
                            }
                        }
                        while (refRow.size > n) {
                            refRow.remove(at: refRow.size - 1)
                        }
                    }
                }
            } else {
                this.hashmap.add(tsKey, row)
                if (let Some(max) <- this.maxSize) {
                    if (max > 0 && this.list.size == max) {
                        let removed = this.list[0]
                        this.list.remove(at: 0)
                        if (let Some(oldRow) <- (removed as ArrayList<Any>)) {
                            if (oldRow.size > 0) {
                                this.hashmap.remove(wsAnyKey(oldRow[0]))
                            }
                        }
                    }
                }
                this.list.add(row)
            }
            if (this.clearUpdates) {
                this.clearUpdates = false
                this.sizeTracker.clear()
            }
            if (!this.sizeTracker.contains(tsKey)) {
                this.sizeTracker.add(tsKey)
            }
            this.newUpdates = this.sizeTracker.size
        }
    }
}

public open class ArrayCacheBySymbolById <: ArrayCache {
    public var keyField: String = "symbol"

    public init() { super() }
    public init(maxSize: Int64) { super(maxSize) }
    public init(maxSize: ?Int64) { super(maxSize) }
    public init(maxSize: Float64) { super(maxSize) }
    public init(maxSize: Any) { super(maxSize) }

    public func append(item: Any): Unit {
        if (let Some(d) <- (item as Dict)) {
            synchronized(this.cacheMutex) {
                this.appendDictLocked(d)
            }
            return
        }
        super.append(item)
    }

    private func appendDictLocked(item: Dict): Unit {
        let itemDict = AsDict(wsStoredItem(item))
        let key = wsAnyKey(itemDict.jsGet(this.keyField))
        if (!this.hashmap.contains(key)) {
            this.hashmap.add(key, SyncDict())
        }
        let byId = AsDict(this.hashmap.jsGet(key))
        let idKey = wsAnyKey(itemDict.jsGet("id"))
        var stored: Any = itemDict
        if (byId.contains(idKey)) {
            let reference = byId.jsGet(idKey)
            if (let Some(refDict) <- (reference as Dict)) {
                for (k in itemDict.keys()) {
                    refDict.add(k, itemDict.jsGet(k))
                }
                stored = refDict
            }
            if (let Some(storedDict) <- (stored as Dict)) {
                let itemId = wsAnyKey(storedDict.jsGet("id"))
                let itemKey = wsAnyKey(storedDict.jsGet(this.keyField))
                let current = this.list
                for (i in 0..current.size) {
                    if (let Some(existing) <- (current[i] as Dict)) {
                        if (wsAnyKey(existing.jsGet("id")) == itemId && wsAnyKey(existing.jsGet(this.keyField)) == itemKey) {
                            this.removeAtLocked(i)
                            break
                        }
                    }
                }
            }
        } else {
            byId.add(idKey, itemDict)
        }
        if (let Some(max) <- this.maxSize) {
            if (max > 0 && this.list.size == max) {
                let removed = this.removeAtLocked(0)
                if (let Some(removedDict) <- (removed as Dict)) {
                    let deleteKey = wsAnyKey(removedDict.jsGet(this.keyField))
                    let deletedId = wsAnyKey(removedDict.jsGet("id"))
                    if (this.hashmap.contains(deleteKey)) {
                        let bucket = AsDict(this.hashmap.jsGet(deleteKey))
                        bucket.remove(deletedId)
                        if (bucket.keys().size == 0) {
                            this.hashmap.remove(deleteKey)
                        }
                    }
                    if (this.seenUpdatesBySymbol.contains(deleteKey)) {
                        let seen = AsDict(this.seenUpdatesBySymbol.jsGet(deleteKey))
                        if (seen.contains(deletedId)) {
                            seen.remove(deletedId)
                            this.newUpdatesBySymbol.add(deleteKey, wsDictGetInt(this.newUpdatesBySymbol, deleteKey, 0) - 1)
                        }
                        if (seen.keys().size == 0) {
                            this.seenUpdatesBySymbol.remove(deleteKey)
                        }
                    }
                    if (this.seenUpdatesAll.contains(deleteKey)) {
                        let seenAll = AsDict(this.seenUpdatesAll.jsGet(deleteKey))
                        if (seenAll.contains(deletedId)) {
                            seenAll.remove(deletedId)
                            this.allNewUpdates -= 1
                        }
                        if (seenAll.keys().size == 0) {
                            this.seenUpdatesAll.remove(deleteKey)
                        }
                    }
                }
            }
        }
        this.appendRawLocked(stored)
        // Count distinct ids like the TS implementation (appendRaw leaves the counters alone).
        if (this.clearAllUpdates) {
            this.clearAllUpdates = false
            this.allNewUpdates = 0
            this.seenUpdatesAll = SyncDict()
        }
        if (!this.seenUpdatesBySymbol.contains(key)) {
            this.seenUpdatesBySymbol.add(key, SyncDict())
        }
        if (this.clearUpdatesBySymbol.contains(key) && Truthy(this.clearUpdatesBySymbol.jsGet(key))) {
            this.clearUpdatesBySymbol.add(key, false)
            this.seenUpdatesBySymbol.add(key, SyncDict())
        }
        let idSet = AsDict(this.seenUpdatesBySymbol.jsGet(key))
        idSet.add(idKey, true)
        this.newUpdatesBySymbol.add(key, Int64(idSet.keys().size))
        if (!this.seenUpdatesAll.contains(key)) {
            this.seenUpdatesAll.add(key, SyncDict())
        }
        let allSet = AsDict(this.seenUpdatesAll.jsGet(key))
        let before = allSet.keys().size
        allSet.add(idKey, true)
        this.allNewUpdates += Int64(allSet.keys().size - before)
    }
}

public class ArrayCacheByOutcomeById <: ArrayCacheBySymbolById {
    public init() {
        super()
        this.keyField = "outcome"
    }
    public init(maxSize: Int64) {
        super(maxSize)
        this.keyField = "outcome"
    }
    public init(maxSize: ?Int64) {
        super(maxSize)
        this.keyField = "outcome"
    }
    public init(maxSize: Float64) {
        super(maxSize)
        this.keyField = "outcome"
    }
    public init(maxSize: Any) {
        super(maxSize)
        this.keyField = "outcome"
    }
}

public class ArrayCacheBySymbolBySide <: ArrayCache {
    public init() {
        super()
        this.nestedNewUpdatesBySymbol = true
        this.hashmap = SyncDict()
    }
    public init(maxSize: Int64) {
        super(maxSize)
        this.nestedNewUpdatesBySymbol = true
        this.hashmap = SyncDict()
    }
    public init(maxSize: ?Int64) {
        super(maxSize)
        this.nestedNewUpdatesBySymbol = true
        this.hashmap = SyncDict()
    }
    public init(maxSize: Float64) {
        super(maxSize)
        this.nestedNewUpdatesBySymbol = true
        this.hashmap = SyncDict()
    }
    public init(maxSize: Any) {
        super(maxSize)
        this.nestedNewUpdatesBySymbol = true
        this.hashmap = SyncDict()
    }

    public func append(item: Any): Unit {
        if (let Some(d) <- (item as Dict)) {
            synchronized(this.cacheMutex) {
                this.appendDictLocked(d)
            }
            return
        }
        super.append(item)
    }

    private func appendDictLocked(item: Dict): Unit {
        let itemDict = AsDict(wsStoredItem(item))
        let key = wsAnyKey(itemDict.jsGet("symbol"))
        let side = wsAnyKey(itemDict.jsGet("side"))
        if (!this.hashmap.contains(key)) {
            this.hashmap.add(key, SyncDict())
        }
        let bySide = AsDict(this.hashmap.jsGet(key))
        var stored: Any = itemDict
        if (bySide.contains(side)) {
            let reference = bySide.jsGet(side)
            if (let Some(refDict) <- (reference as Dict)) {
                for (k in itemDict.keys()) {
                    refDict.add(k, itemDict.jsGet(k))
                }
                stored = refDict
            }
            if (let Some(storedDict) <- (stored as Dict)) {
                let itemSymbol = wsAnyKey(storedDict.jsGet("symbol"))
                let itemSide = wsAnyKey(storedDict.jsGet("side"))
                let current = this.list
                for (i in 0..current.size) {
                    if (let Some(existing) <- (current[i] as Dict)) {
                        if (wsAnyKey(existing.jsGet("symbol")) == itemSymbol && wsAnyKey(existing.jsGet("side")) == itemSide) {
                            this.removeAtLocked(i)
                            break
                        }
                    }
                }
            }
        } else {
            bySide.add(side, itemDict)
        }
        this.appendRawLocked(stored)
        if (this.clearAllUpdates) {
            this.clearAllUpdates = false
            this.allNewUpdates = 0
            this.seenUpdatesAll = SyncDict()
        }
        if (!this.seenUpdatesBySymbol.contains(key)) {
            this.seenUpdatesBySymbol.add(key, SyncDict())
        }
        if (this.clearUpdatesBySymbol.contains(key) && Truthy(this.clearUpdatesBySymbol.jsGet(key))) {
            this.clearUpdatesBySymbol.add(key, false)
            this.seenUpdatesBySymbol.add(key, SyncDict())
        }
        let sideSet = AsDict(this.seenUpdatesBySymbol.jsGet(key))
        sideSet.add(side, true)
        this.newUpdatesBySymbol.add(key, Int64(sideSet.keys().size))
        if (!this.seenUpdatesAll.contains(key)) {
            this.seenUpdatesAll.add(key, SyncDict())
        }
        let allSet = AsDict(this.seenUpdatesAll.jsGet(key))
        let before = allSet.keys().size
        allSet.add(side, true)
        this.allNewUpdates += Int64(allSet.keys().size - before)
    }
}