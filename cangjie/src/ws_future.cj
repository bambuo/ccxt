// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// `FutureInterface` — the one-shot awaitable a `watch*` call blocks on until a message handler
// calls `client.resolve`/`client.reject`. Cangjie has no externally settlable Future, so this is
// a Mutex-guarded slot polled with a 1ms sleep (the exchange runtime is thread-based: every
// watch* core runs in its own `spawn`).

package ccxt

import std.collection.*
import std.sync.*
import std.time.*

public class FutureInterface {
    private let mutex = Mutex()
    private let settleSignal = SyncCounter(1)
    private var done: Bool = false
    private var failed: Bool = false
    private var result: Any = NULL
    private var failure: Any = NULL

    public init() {}

    public func resolve(value: Any): Unit {
        var fired = false
        synchronized(this.mutex) {
            if (!this.done) {
                this.done = true
                this.result = value
                fired = true
            }
        }
        if (fired) {
            this.settleSignal.dec()
        }
    }

    public func reject(error: Any): Unit {
        var fired = false
        synchronized(this.mutex) {
            if (!this.done) {
                this.done = true
                this.failed = true
                this.failure = error
                fired = true
            }
        }
        if (fired) {
            this.settleSignal.dec()
        }
    }

    public func isDone(): Bool {
        synchronized(this.mutex) {
            this.done
        }
    }

    public func isFailed(): Bool {
        synchronized(this.mutex) {
            this.failed
        }
    }

    /** Blocks until settled; rethrows a rejection as an Exception. */
    public func waitResult(): Any {
        while (true) {
            var finished = false
            var bad = false
            var value: Any = NULL
            var err: Any = NULL
            synchronized(this.mutex) {
                finished = this.done
                bad = this.failed
                value = this.result
                err = this.failure
            }
            if (finished) {
                if (bad) {
                    throw FutureInterface.asException(err)
                }
                return value
            }
            // Sleep on the one-shot settle signal instead of busy-polling every millisecond.
            this.settleSignal.waitUntilZero()
        }
        NULL
    }

    /** Non-blocking settle: returns (done, failed, result-or-error). */
    public func peek(): (Bool, Bool, Any) {
        synchronized(this.mutex) {
            if (!this.done) { return (false, false, NULL) }
            if (this.failed) { return (true, true, this.failure) }
            (true, false, this.result)
        }
    }

    static func asException(value: Any): Exception {
        if (let Some(e) <- (value as Exception)) {
            return e
        }
        ExchangeError(AnyToStr(value))
    }
}

/** Dynamic method dispatch for calls whose receiver type is only known as `Any` at compile time. */
public func DynCall(receiver: Any, method: String, args: ArrayList<Any>): Any {
    if (let Some(f) <- (receiver as FutureInterface)) {
        if (method == "resolve") {
            f.resolve(DynArg(args, 0))
            return NULL
        }
        if (method == "reject") {
            f.reject(DynArg(args, 0))
            return NULL
        }
        if (method == "waitResult") { return f.waitResult() }
        if (method == "isDone") { return f.isDone() }
    }
    if (let Some(c) <- (receiver as ArrayCache)) {
        if (method == "append") {
            c.append(DynArg(args, 0))
            return NULL
        }
        if (method == "clear") {
            c.clear()
            return NULL
        }
        if (method == "getLimit") {
            return OptToAny(c.getLimit(DynOptStr(DynArg(args, 0)), DynOptInt(DynArg(args, 1))))
        }
        if (method == "items") { return c.items() }
    }
    if (let Some(t) <- (receiver as ArrayCacheByTimestamp)) {
        if (method == "append") {
            t.append(AsArr(DynArg(args, 0)))
            return NULL
        }
        if (method == "clear") {
            t.clear()
            return NULL
        }
        if (method == "getLimit") {
            return OptToAny(t.getLimit(DynOptStr(DynArg(args, 0)), DynOptInt(DynArg(args, 1))))
        }
        if (method == "items") { return t.items() }
    }
    if (let Some(s) <- (receiver as OrderBookSide)) {
        if (method == "storeArray") {
            if (let Some(row) <- (DynArg(args, 0) as ArrayList<Any>)) {
                s.storeArray(row)
            } else {
                s.storeArray(AsArr(DynArg(args, 0)))
            }
            return NULL
        }
        if (method == "store") {
            s.store(DynArg(args, 0), DynArg(args, 1))
            return NULL
        }
        if (method == "limit") {
            s.limit()
            return NULL
        }
        if (method == "copy") { return s.copy() }
    }
    if (let Some(b) <- (receiver as WsOrderBook)) {
        if (method == "limit") { return b.limit() }
        if (method == "reset") { return b.reset(AsDict(DynArg(args, 0))) }
        if (method == "update") { return b.update(AsDict(DynArg(args, 0))) }
        if (method == "copy") { return b.copy() }
    }
    if (let Some(cl) <- (receiver as Client)) {
        if (method == "send") { return cl.send(DynArg(args, 0)) }
        if (method == "resolve") { return cl.resolve(DynArg(args, 0), DynArg(args, 1)) }
        if (method == "reject") { return cl.reject(DynArg(args, 0), DynArg(args, 1)) }
        if (method == "future") { return cl.future(AsStr(DynArg(args, 0))) }
        if (method == "reusableFuture") { return cl.reusableFuture(AsStr(DynArg(args, 0))) }
        if (method == "reset") {
            cl.reset(DynArg(args, 0))
            return NULL
        }
    }
    if (let Some(ex) <- (receiver as Exchange)) {
        if (method == "stringToBase64") { return ex.stringToBase64(DynArg(args, 0)) }
        if (method == "base64ToBinary") { return ex.base64ToBinary(DynArg(args, 0)) }
        if (method == "base16ToBinary") { return ex.base16ToBinary(DynArg(args, 0)) }
        if (method == "binaryToBase64") { return ex.binaryToBase64(DynArg(args, 0)) }
        if (method == "binaryToBase16") { return ex.binaryToBase16(DynArg(args, 0)) }
        if (method == "binaryToBase58") { return ex.binaryToBase58(DynArg(args, 0)) }
        if (method == "base58ToBinary") { return ex.base58ToBinary(AsStr(DynArg(args, 0))) }
        if (method == "stringToBase16") { return ex.stringToBase16(DynArg(args, 0)) }
        if (method == "safeString") {
            if (args.size >= 3) {
                return OptToAny(ex.safeString(DynArg(args, 0), DynArg(args, 1), DynOptStr(DynArg(args, 2))))
            }
            return OptToAny(ex.safeString(DynArg(args, 0), DynArg(args, 1), None))
        }
        if (method == "safeValue") {
            return ex.safeValue(DynArg(args, 0), DynArg(args, 1), DynArg(args, 2))
        }
    }
    throw NotSupported("DynCall: unsupported method '${method}' on ${TypeOf(receiver)}")
}

func DynArg(args: ArrayList<Any>, index: Int64): Any {
    if (index < 0 || index >= args.size) { return NULL }
    args[index]
}

func DynOptStr(value: Any): ?String {
    if (let Some(v) <- (value as String)) { return Some(v) }
    None
}

func DynOptInt(value: Any): ?Int64 {
    if (let Some(v) <- (value as Int64)) { return Some(v) }
    if (let Some(v) <- (value as Float64)) { return Some(Int64(v)) }
    None
}

/** Invoke a function value boxed in Any, trying the handler signatures the pro layer uses. */
public func DynInvoke(fn: Any, args: ArrayList<Any>): Any {
    let a0 = DynArg(args, 0)
    let a1 = DynArg(args, 1)
    let a2 = DynArg(args, 2)
    let a3 = DynArg(args, 3)
    if (args.size == 2) {
        if (let Some(f) <- (fn as (Client, Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { if (let Some(d) <- (a1 as Dict)) { f(c, d); return NULL } }
        }
        if (let Some(f) <- (fn as (Client, ArrayList<Any>) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { if (let Some(l) <- (a1 as ArrayList<Any>)) { f(c, l); return NULL } }
        }
        if (let Some(f) <- (fn as (Client, String) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { if (let Some(s) <- (a1 as String)) { f(c, s); return NULL } }
        }
        if (let Some(f) <- (fn as (Client, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { f(c, a1); return NULL }
        }
        if (let Some(f) <- (fn as (Any, Any) -> Any)) {
            f(a0, a1)
            return NULL
        }
    }
    if (args.size == 3) {
        if (let Some(f) <- (fn as (Client, Dict, Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(d2) <- (a2 as Dict)) { f(c, d1, d2); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, ArrayList<Any>, Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(l) <- (a1 as ArrayList<Any>)) {
                    if (let Some(d2) <- (a2 as Dict)) { f(c, l, d2); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, ArrayList<Any>) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(l2) <- (a2 as ArrayList<Any>)) { f(c, d1, l2); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, String) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(s2) <- (a2 as String)) { f(c, d1, s2); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, Bool) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(b2) <- (a2 as Bool)) { f(c, d1, b2); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, ?Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    var d2: ?Dict = None
                    if (let Some(dd) <- (a2 as Dict)) { d2 = Some(dd) }
                    f(c, d1, d2)
                    return NULL
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { if (let Some(d1) <- (a1 as Dict)) { f(c, d1, a2); return NULL } }
        }
        if (let Some(f) <- (fn as (Client, ArrayList<Any>, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { if (let Some(l1) <- (a1 as ArrayList<Any>)) { f(c, l1, a2); return NULL } }
        }
        if (let Some(f) <- (fn as (Client, Any, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { f(c, a1, a2); return NULL }
        }
    }
    if (args.size == 4) {
        if (let Some(f) <- (fn as (Client, Dict, Dict, Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(d2) <- (a2 as Dict)) {
                        if (let Some(d3) <- (a3 as Dict)) { f(c, d1, d2, d3); return NULL }
                    }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Dict, Dict, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(d1) <- (a1 as Dict)) {
                    if (let Some(d2) <- (a2 as Dict)) { f(c, d1, d2, a3); return NULL }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, Any, Any, Any) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { f(c, a1, a2, a3); return NULL }
        }
    }
    if (args.size == 1) {
        if (let Some(f) <- (fn as (Client) -> Any)) {
            if (let Some(c) <- (a0 as Client)) { f(c); return NULL }
        }
        if (let Some(f) <- (fn as (Dict) -> Any)) {
            if (let Some(d) <- (a0 as Dict)) { f(d); return NULL }
        }
        if (let Some(f) <- (fn as (Any) -> Any)) {
            f(a0)
            return NULL
        }
        if (let Some(f) <- (fn as (Any) -> Any)) {
            return f(a0)
        }
    }
    if (args.size == 5) {
        let a4 = DynArg(args, 4)
        if (let Some(f) <- (fn as (Any, String, String, ?Int64, Dict) -> Any)) {
            if (let Some(mh) <- (a1 as String)) {
                if (let Some(sym) <- (a2 as String)) {
                    if (let Some(p) <- (a4 as Dict)) {
                        if (let Some(c) <- (a0 as Client)) {
                            // loadOrderBook() (the only 5-arg spawned hook: Client, hash, symbol,
                            // limit, params) walks orderbook.cache while the receive loop may be
                            // appending deltas; serialize it with the client's dispatch section.
                            synchronized(c.dispatchLock) {
                                let ignored = f(c, mh, sym, DynOptInt(a3), p)
                            }
                        } else {
                            let ignored = f(a0, mh, sym, DynOptInt(a3), p)
                        }
                        return NULL
                    }
                }
            }
        }
        if (let Some(f) <- (fn as (Client, String, String, ?Int64, Dict) -> Any)) {
            if (let Some(c) <- (a0 as Client)) {
                if (let Some(mh) <- (a1 as String)) {
                    if (let Some(sym) <- (a2 as String)) {
                        if (let Some(p) <- (a4 as Dict)) {
                            synchronized(c.dispatchLock) {
                                let ignored = f(c, mh, sym, DynOptInt(a3), p)
                            }
                            return NULL
                        }
                    }
                }
            }
        }
    }
    if (args.size == 0) {
        if (let Some(f) <- (fn as () -> Any)) { return f() }
    }
    throw NotSupported("DynInvoke: unsupported function signature for ${TypeOf(fn)} with ${args.size} args")
}
