// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// `Dict` — the insertion-ordered string-keyed map every unified structure is printed as.
// Cangjie has no indexer setter for classes, so reads go through `jsGet` and writes through
// `add` (the printer's `CANGJIE_RUNTIME.dict` contract). `Dict(src)` copies; it never aliases.

package ccxt

import std.collection.*

public open class Dict {
    private var map: HashMap<String, Any> = HashMap<String, Any>()
    private var order: ArrayList<String> = ArrayList<String>()

    public init() {}

    /** A tuple-list literal is an `Array`, never an `ArrayList`. */
    public init(entries: Array<(String, Any)>) {
        for (e in entries) {
            Dict.slot(this.map, this.order, e[0], e[1])
        }
    }

    /** Copy constructor: `Dict(src)` never aliases the source. */
    public init(src: Dict) {
        for (k in src.keys()) {
            Dict.slot(this.map, this.order, k, src.jsGet(k))
        }
    }

    private static func slot(map: HashMap<String, Any>, order: ArrayList<String>, k: String, v: Any): Unit {
        if (!map.contains(k)) {
            order.add(k)
        }
        map.add(k, v)
    }

    public open func add(k: String, v: Any): Unit {
        Dict.slot(this.map, this.order, k, v)
    }

    /** Shallow merge, later keys win — JS `Object.assign({}, a, b)`'s last-write-wins. */
    public open func merge(o: Dict): Unit {
        for (k in o.keys()) {
            this.add(k, o.jsGet(k))
        }
    }

    public open func keys(): ArrayList<String> {
        this.order
    }

    /** JS `Object.keys(d).length`. */
    public prop size: Int64 {
        get() {
            this.order.size
        }
    }

    public open func values(): ArrayList<Any> {
        let out = ArrayList<Any>()
        for (k in this.order) {
            out.add(this.jsGet(k))
        }
        out
    }

    /** JS `k in d`. */
    public open func contains(k: String): Bool {
        this.map.contains(k)
    }

    public open func remove(k: String): Unit {
        if (this.map.remove(k).isSome()) {
            // ArrayList has no indexOf: scan the insertion order once.
            for (i in 0..this.order.size) {
                if (this.order[i] == k) {
                    this.order.remove(at: i)
                    break
                }
            }
        }
    }

    public open func get(k: String): ?Any {
        this.map.get(k)
    }

    /** JS `d[k]`: a missing key reads as undefined, i.e. NULL. */
    public open func jsGet(k: String): Any {
        this.map.get(k) ?? NULL
    }

    /** Read-only subscript; assignment goes through `add`. */
    public operator func [](k: String): Any {
        this.jsGet(k)
    }

    // WebSocket order books extend Dict (the unified structure alias `OrderBook = Dict`); these
    // open hooks make `orderbook.reset()`/`update()`/`limit()`/`copy()` valid on the static Dict
    // type while `WsOrderBook` overrides them with the real book logic.
    public open func reset(snapshot: Dict): Dict {
        this
    }

    public open func update(snapshot: Dict): Dict {
        this
    }

    public open func limit(): Dict {
        this
    }

    public open func copy(): Dict {
        Dict(this)
    }
}
