// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// WebSocket client mirroring ts/src/base/ws/{Client,WsClient}.ts on top of the blocking
// thread model: `connect` dials synchronously, a `spawn` receive loop parses frames and calls
// the owning exchange's `routeMessage`, and `watch*` waits on a `FutureInterface` resolved by
// the handlers. The subscription/future bookkeeping matches the TS client.

package ccxt

import std.collection.*
import std.sync.*
import std.time.*

/** Normalize any thrown/rejected value into an Exception. */
func wsErrorOf(value: Any): Exception {
    if (let Some(e) <- (value as Exception)) {
        return e
    }
    NetworkError(AnyToStr(value))
}

/** TS Client.onError wraps anything that is not already a BaseError into NetworkError. */
func wsNormalizeError(value: Any): BaseError {
    if (let Some(e) <- (value as BaseError)) {
        return e
    }
    if (let Some(e) <- (value as Exception)) {
        return NetworkError(e.message)
    }
    NetworkError(AnyToStr(value))
}

func wsConfigDict(parent: Dict, key: String): Dict {
    if (let Some(d) <- (parent.jsGet(key) as Dict)) {
        return d
    }
    Dict()
}

func wsBoolOption(value: Any, fallback: Bool): Bool {
    if (let Some(b) <- (value as Bool)) { return b }
    if (IsNull(value)) { return fallback }
    Truthy(value)
}

func wsNumberOption(value: Any, fallback: Float64): Float64 {
    if (let Some(i) <- (value as Int64)) { return Float64(i) }
    if (let Some(f) <- (value as Float64)) { return f }
    if (let Some(s) <- (value as String)) {
        let parsed = ParseFloat(s)
        if (!parsed.isNaN()) { return parsed }
    }
    fallback
}

func wsIntOption(value: Any, fallback: Int64): Int64 {
    let f = wsNumberOption(value, Float64(fallback))
    if (f.isNaN()) { return fallback }
    Int64(f)
}

func wsMillisValue(value: Any): Int64 {
    if (let Some(i) <- (value as Int64)) { return i }
    if (let Some(f) <- (value as Float64)) {
        if (!f.isNaN()) { return Int64(f) }
    }
    if (let Some(s) <- (value as String)) {
        let parsed = ParseFloat(s)
        if (!parsed.isNaN()) { return Int64(parsed) }
    }
    0
}

func wsProxyValueFrom(src: Dict, keys: Array<String>): ?String {
    for (k in keys) {
        if (let Some(s) <- (src.jsGet(k) as String)) {
            if (s.size > 0) { return Some(s) }
        }
    }
    None
}

/**
 * TS checkWsProxySettings(): at most one of wsProxy/wssProxy/wsSocksProxy may be configured.
 * The Exchange base currently has no typed proxy fields, so the per-exchange `options` map and
 * the constructor config (`pendingConfig`) are consulted; SOCKS is rejected explicitly because
 * the Cangjie transport only wires HTTP(S) CONNECT proxies.
 */
func wsResolveProxy(exchange: Exchange): ?String {
    let sources = ArrayList<Dict>()
    sources.add(exchange.options)
    if (let Some(cfg) <- exchange.pendingConfig) {
        sources.add(cfg)
    }
    var wsProxy: ?String = None
    var wssProxy: ?String = None
    var socksProxy: ?String = None
    for (src in sources) {
        if (wsProxy.isNone()) { wsProxy = wsProxyValueFrom(src, ["wsProxy", "ws_proxy"]) }
        if (wssProxy.isNone()) { wssProxy = wsProxyValueFrom(src, ["wssProxy", "wss_proxy"]) }
        if (socksProxy.isNone()) { socksProxy = wsProxyValueFrom(src, ["wsSocksProxy", "ws_socks_proxy"]) }
    }
    let used = ArrayList<String>()
    if (wsProxy.isSome()) { used.add("wsProxy") }
    if (wssProxy.isSome()) { used.add("wssProxy") }
    if (socksProxy.isSome()) { used.add("wsSocksProxy") }
    if (used.size > 1) {
        throw InvalidProxySettings("multiple conflicting proxy settings (" + used.jsJoin(",") + "), please use only one from: wsProxy, wssProxy, wsSocksProxy")
    }
    if (socksProxy.isSome()) {
        throw NotSupported("ws: wsSocksProxy is not supported by the Cangjie WebSocket transport")
    }
    if (let Some(px) <- wssProxy) { return Some(px) }
    if (let Some(px) <- wsProxy) { return Some(px) }
    None
}

/** One queue entry for WsThrottler; blocks the caller on its own one-shot signal. */
class WsThrottleWaiter {
    let cost: Float64
    let signal = SyncCounter(1)

    init(cost: Float64) {
        this.cost = cost
    }
}

/**
 * Leaky-bucket throttler mirroring ts/src/base/functions/throttle.ts defaults (capacity 1,
 * tokens 0, first call immediate, subsequent calls spaced by rateLimit milliseconds per unit
 * cost). Requests are processed FIFO from a single background drain loop so concurrent watchers
 * queue fairly. `rateLimit` is None/<=0 -> effectively unlimited.
 */
public class WsThrottler {
    private let mutex = Mutex()
    private var tokens: Float64 = 0.0
    private var lastTimestamp: Int64 = Now()
    private let capacity: Float64 = 1.0
    private let refillRate: Float64
    private var queue: ArrayList<WsThrottleWaiter> = ArrayList<WsThrottleWaiter>()
    private var running: Bool = false

    public init(rateLimit: ?Int64) {
        var rate: Float64 = 1000000000.0
        if (let Some(ms) <- rateLimit) {
            if (ms > 0) {
                rate = 1.0 / Float64(ms)
            }
        }
        this.refillRate = rate
    }

    public func throttle(cost: Float64): Unit {
        let actualCost = if (cost > 0.0) { cost } else { 1.0 }
        let waiter = WsThrottleWaiter(actualCost)
        var startWorker = false
        synchronized(this.mutex) {
            this.queue.add(waiter)
            if (!this.running) {
                this.running = true
                startWorker = true
            }
        }
        if (startWorker) {
            spawn { this.drain() }
        }
        waiter.signal.waitUntilZero()
    }

    private func drain(): Unit {
        while (true) {
            var head: ?WsThrottleWaiter = None
            synchronized(this.mutex) {
                if (this.queue.size == 0) {
                    this.running = false
                    return
                }
                head = Some(this.queue[0])
            }
            let waiter = head.getOrThrow()
            while (true) {
                var allowed = false
                var waitMs: Float64 = 0.0
                synchronized(this.mutex) {
                    let now = Now()
                    let elapsed = Float64(now - this.lastTimestamp)
                    this.lastTimestamp = now
                    var t = this.tokens + this.refillRate * elapsed
                    if (t > this.capacity) { t = this.capacity }
                    this.tokens = t
                    if (this.tokens >= 0.0) {
                        this.tokens -= waiter.cost
                        allowed = true
                    } else {
                        waitMs = (-this.tokens) / this.refillRate
                    }
                }
                if (allowed) { break }
                var sleepMs = Int64(waitMs)
                if (sleepMs < 1) { sleepMs = 1 }
                sleep(Duration.millisecond * sleepMs)
            }
            synchronized(this.mutex) {
                if (this.queue.size > 0) {
                    this.queue.remove(at: 0)
                }
            }
            waiter.signal.dec()
        }
        return
    }
}

public open class Client {
    public var url: String = ""
    public var futures: Dict = SyncDict()
    public var subscriptions: Dict = SyncDict()
    public var rejections: Dict = SyncDict()
    public var keepAlive: Any = 30000
    public var verbose: Bool = false
    public var exchange: ?Exchange = None
    public var headers: Dict = Dict()
    public var connectTimeoutMs: Int64 = 10000
    public var maxPingPongMisses: Float64 = 2.0
    public var decompressBinary: Bool = true
    public var gunzip: Bool = false
    public var inflate: Bool = false
    public var cookies: ?Dict = None
    public var protocols: Any = NULL
    public var proxyUrl: ?String = None
    public var validateServerSsl: Bool = true
    /** True once a dial has been started for this client (TS WsClient.startedConnecting). */
    public var startedConnecting: Bool = false
    /** TS Exchange.enableRateLimit; exchange_base can gate throttleWsSend() on it. */
    public var enableRateLimit: Bool = true
    /** Static WS fixture mock transport: outgoing frames are recorded and no socket is opened. */
    public var mockMode: Bool = false
    public var mockSentMessages: ArrayList<Any> = ArrayList<Any>()
    public var wsTestCompleted: Bool = false
    /** Set by the static WS runner after the non-sequential watch call has returned once. */
    public var mockWatchReturned: Bool = false
    /** Frame handler currently executing (test runner serializes the next watch call on it). */
    private var mockRouteActive: Bool = false

    public func setMockRouteActive(active: Bool): Unit {
        synchronized(this.mutex) { this.mockRouteActive = active }
    }

    public func isMockRouteActive(): Bool {
        var active = false
        synchronized(this.mutex) { active = this.mockRouteActive }
        active
    }
    /** A frame-handler exception from the injector rejects pending/new watch futures instead of hanging. */
    public var mockError: Any = NULL

    public let dispatchLock = Mutex()
    private let mutex = Mutex()
    private let throttleMutex = Mutex()
    private var throttler: ?WsThrottler = None
    private let pongMutex = Mutex()
    private let errorMutex = Mutex()
    private var lastPongValue: Any = 0
    private var errorValue: Any = NULL
    private var conn: ?WsConnection = None
    private var opened: Bool = false
    private var connecting: Bool = false
    private var closedByUser: Bool = false

    public init(url: String) {
        this.url = url
    }

    public init(url: String, exchange: Exchange, headers: Dict, timeoutMs: Int64, keepAlive: Int64) {
        this.url = url
        this.exchange = Some(exchange)
        this.headers = Dict(headers)
        // Mirror ts client(url): options = deepExtend(streaming, connectionOptions, wsOptions)
        let wsOptions = wsConfigDict(exchange.options, "ws")
        let streamOptions = exchange.streaming
        if (let Some(h) <- (wsOptions.jsGet("headers") as Dict)) {
            this.headers.merge(h)
        }
        this.connectTimeoutMs = timeoutMs
        if (streamOptions.contains("timeout")) {
            this.connectTimeoutMs = wsIntOption(streamOptions.jsGet("timeout"), this.connectTimeoutMs)
        }
        if (wsOptions.contains("timeout")) {
            this.connectTimeoutMs = wsIntOption(wsOptions.jsGet("timeout"), this.connectTimeoutMs)
        }
        this.keepAlive = keepAlive
        if (wsOptions.contains("keepAlive")) {
            this.keepAlive = wsIntOption(wsOptions.jsGet("keepAlive"), keepAlive)
        }
        var misses: Float64 = 2.0
        if (streamOptions.contains("maxPingPongMisses")) {
            misses = wsNumberOption(streamOptions.jsGet("maxPingPongMisses"), misses)
        }
        if (wsOptions.contains("maxPingPongMisses")) {
            misses = wsNumberOption(wsOptions.jsGet("maxPingPongMisses"), misses)
        }
        this.maxPingPongMisses = misses
        var gz = false
        var inf = false
        if (streamOptions.contains("gunzip")) { gz = wsBoolOption(streamOptions.jsGet("gunzip"), false) }
        if (streamOptions.contains("inflate")) { inf = wsBoolOption(streamOptions.jsGet("inflate"), false) }
        if (wsOptions.contains("gunzip")) { gz = wsBoolOption(wsOptions.jsGet("gunzip"), gz) }
        if (wsOptions.contains("inflate")) { inf = wsBoolOption(wsOptions.jsGet("inflate"), inf) }
        this.gunzip = gz
        this.inflate = inf
        var decompress = true
        if (exchange.options.contains("decompressBinary")) {
            decompress = wsBoolOption(exchange.options.jsGet("decompressBinary"), decompress)
        }
        if (streamOptions.contains("decompressBinary")) {
            decompress = wsBoolOption(streamOptions.jsGet("decompressBinary"), decompress)
        }
        if (wsOptions.contains("decompressBinary")) {
            decompress = wsBoolOption(wsOptions.jsGet("decompressBinary"), decompress)
        }
        this.decompressBinary = decompress
        if (streamOptions.contains("cookies")) {
            if (let Some(c) <- (streamOptions.jsGet("cookies") as Dict)) { this.cookies = Some(c) }
        }
        if (wsOptions.contains("cookies")) {
            if (let Some(c) <- (wsOptions.jsGet("cookies") as Dict)) { this.cookies = Some(c) }
        }
        if (streamOptions.contains("protocols")) { this.protocols = streamOptions.jsGet("protocols") }
        if (wsOptions.contains("protocols")) { this.protocols = wsOptions.jsGet("protocols") }
        this.verbose = exchange.verbose
        this.validateServerSsl = exchange.validateServerSsl
        this.proxyUrl = wsResolveProxy(exchange)
        var enableRl = true
        if (let Some(cfg) <- exchange.pendingConfig) {
            if (cfg.contains("enableRateLimit")) {
                enableRl = wsBoolOption(cfg.jsGet("enableRateLimit"), enableRl)
            }
        }
        if (exchange.options.contains("enableRateLimit")) {
            enableRl = wsBoolOption(exchange.options.jsGet("enableRateLimit"), enableRl)
        }
        this.enableRateLimit = enableRl
    }

    /**
     * TS Exchange.watch/watchMultiple/sendWsMessage throttle step: call before sending a
     * subscription frame when rate limiting is enabled. The base still owns `enableRateLimit`
     * and the call sites; this method reads `options.ws.cost` (default 1) and queues on the
     * client's per-URL throttler.
     */
    public func throttleWsSend(): Unit {
        if (!this.enableRateLimit) { return }
        var cost: Float64 = 1.0
        if (let Some(ex) <- this.exchange) {
            let wsOptions = wsConfigDict(ex.options, "ws")
            if (wsOptions.contains("cost")) {
                cost = wsNumberOption(wsOptions.jsGet("cost"), cost)
            }
        }
        this.throttle(cost)
    }

    public func throttle(cost: Float64): Unit {
        var active: ?WsThrottler = None
        synchronized(this.throttleMutex) {
            if (this.throttler.isNone()) {
                var rateLimit: ?Int64 = None
                if (let Some(ex) <- this.exchange) {
                    rateLimit = ex.rateLimit
                }
                this.throttler = Some(WsThrottler(rateLimit))
            }
            active = this.throttler
        }
        if (let Some(th) <- active) {
            th.throttle(cost)
        }
    }

    public mut prop lastPong: Any {
        get() {
            synchronized(this.pongMutex) { this.lastPongValue }
        }
        set(value) {
            synchronized(this.pongMutex) { this.lastPongValue = value }
        }
    }

    public mut prop error: Any {
        get() {
            synchronized(this.errorMutex) { this.errorValue }
        }
        set(value) {
            synchronized(this.errorMutex) { this.errorValue = value }
        }
    }

    public func reusableFuture(messageHash: String): FutureInterface {
        // TS returns the future stored in `futures[messageHash]` even after it settled (auth
        // handlers resolve it without deleting the entry so later watchers share the result).
        if (let Some(existing) <- (this.futures.jsGet(messageHash) as FutureInterface)) {
            if (!existing.isFailed()) {
                return existing
            }
        }
        this.future(messageHash)
    }

    /** Put the client into an already-connected mocked state (TS setupWsMockTransport). */
    public func setupMockTransport(): Unit {
        synchronized(this.mutex) {
            this.mockMode = true
            this.startedConnecting = true
            this.opened = true
            this.connecting = false
            this.closedByUser = false
            this.mockSentMessages = ArrayList<Any>()
            this.wsTestCompleted = false
            this.mockWatchReturned = false
            this.mockError = NULL
        }
    }

    func mockRecordSent(message: Any): Unit {
        var parsed: Any = message
        if (let Some(s) <- (message as String)) {
            let trimmed = s.trim()
            if (trimmed.startsWith("{") || trimmed.startsWith("[") || trimmed.startsWith("\"")) {
                try {
                    parsed = JsonParse(QuoteWsLongIntegers(trimmed))
                } catch (e: Exception) {
                    parsed = message
                }
            }
        } else {
            try {
                parsed = JsonParse(JsonStringify(message, NULL))
            } catch (e: Exception) {
                parsed = message
            }
        }
        synchronized(this.mutex) {
            this.mockSentMessages.add(parsed)
        }
    }

    public func future(messageHash: String): FutureInterface {
        var rejected: ?Any = None
        var f: FutureInterface = FutureInterface()
        synchronized(this.mutex) {
            var reuse = false
            if (let Some(existing) <- (this.futures.jsGet(messageHash) as FutureInterface)) {
                // Share a pending future, and also a settled *successful* one: auth handlers
                // resolve futures directly without deleting the map entry (TS does the same and
                // `future()` returns it again). Under the static mock, the injected login frame
                // can resolve the future before watch() re-enters client.future(); recreating it
                // there would leave the watcher waiting on the next frame forever. A settled
                // failure is never shared so a fresh watcher gets a fresh attempt.
                if (!existing.isDone() || !existing.isFailed()) {
                    f = existing
                    reuse = true
                }
            }
            if (!reuse) {
                f = FutureInterface()
                this.futures.add(messageHash, f)
            }
            if (this.rejections.contains(messageHash)) {
                rejected = Some(this.rejections.jsGet(messageHash))
                this.rejections.remove(messageHash)
            }
            if (rejected.isNone() && this.mockMode && !IsNull(this.mockError)) {
                rejected = Some(this.mockError)
                this.futures.remove(messageHash)
            }
        }
        if (let Some(r) <- rejected) {
            f.reject(r)
        }
        f
    }

    public func resolve(result: Any, messageHash: Any): Any {
        if (let Some(key) <- (messageHash as String)) {
            var target: ?FutureInterface = None
            synchronized(this.mutex) {
                if (this.futures.contains(key)) {
                    if (let Some(f) <- (this.futures.jsGet(key) as FutureInterface)) {
                        target = Some(f)
                    }
                    this.futures.remove(key)
                }
            }
            if (let Some(f) <- target) {
                f.resolve(result)
            }
        }
        result
    }

    public func reject(result: Any, messageHash: Any): Any {
        if (let Some(key) <- (messageHash as String)) {
            if (key.size > 0) {
                var target: ?FutureInterface = None
                synchronized(this.mutex) {
                    if (this.futures.contains(key)) {
                        if (let Some(f) <- (this.futures.jsGet(key) as FutureInterface)) {
                            target = Some(f)
                        }
                        this.futures.remove(key)
                    } else {
                        this.rejections.add(key, result)
                    }
                }
                if (let Some(f) <- target) {
                    f.reject(result)
                }
            } else {
                this.rejectAll(result)
            }
        } else {
            this.rejectAll(result)
        }
        result
    }

    private func rejectAll(result: Any): Unit {
        let pending = ArrayList<FutureInterface>()
        synchronized(this.mutex) {
            for (key in this.futures.keys()) {
                if (let Some(f) <- (this.futures.jsGet(key) as FutureInterface)) {
                    pending.add(f)
                }
            }
            this.futures = SyncDict()
        }
        for (f in pending) {
            f.reject(result)
        }
    }

    func buildConnectHeaders(): Dict {
        let out = Dict(this.headers)
        if (let Some(cookiesDict) <- this.cookies) {
            let ks = cookiesDict.keys()
            if (ks.size > 0) {
                let sb = StringBuilder()
                for (i in 0..ks.size) {
                    if (i > 0) { sb.append("; ") }
                    sb.append(ks[i])
                    sb.append("=")
                    sb.append(AnyToStr(cookiesDict.jsGet(ks[i])))
                }
                out.add("Cookie", sb.toString())
            }
        }
        var protocolsText = ""
        if (let Some(s) <- (this.protocols as String)) {
            protocolsText = s
        } else if (let Some(list) <- (this.protocols as ArrayList<Any>)) {
            let sb = StringBuilder()
            for (i in 0..list.size) {
                if (i > 0) { sb.append(", ") }
                sb.append(AnyToStr(list[i]))
            }
            protocolsText = sb.toString()
        } else if (let Some(list) <- (this.protocols as ArrayList<String>)) {
            let sb = StringBuilder()
            for (i in 0..list.size) {
                if (i > 0) { sb.append(", ") }
                sb.append(list[i])
            }
            protocolsText = sb.toString()
        }
        if (protocolsText.size > 0) {
            out.add("Sec-WebSocket-Protocol", protocolsText)
        }
        out
    }

    /** TS Client.onError: store error, reject pending futures, notify exchange (removes client). */
    private func onErrorInternal(error: Any): Unit {
        let normalized = wsNormalizeError(error)
        this.error = normalized
        this.reset(normalized)
        if (let Some(ex) <- this.exchange) {
            ex.onError(this, normalized)
        }
    }

    public func connect(backoffDelay: Int64): Unit {
        if (this.mockMode) { return }
        var shouldDial = false
        synchronized(this.mutex) {
            if (this.opened) { return }
            if (this.connecting) {
                shouldDial = false
            } else {
                this.connecting = true
                this.startedConnecting = true
                shouldDial = true
            }
        }
        if (!shouldDial) {
            while (true) {
                var openedNow = false
                var failed = false
                synchronized(this.mutex) {
                    openedNow = this.opened
                    failed = (!this.opened) && (!this.connecting)
                }
                if (openedNow) { return }
                if (failed) { throw wsErrorOf(this.error) }
                sleep(Duration.millisecond)
            }
        }
        if (backoffDelay > 0) {
            sleep(Duration.millisecond * backoffDelay)
        }
        try {
            let connectHeaders = this.buildConnectHeaders()
            let c = WsConnection(this.url, connectHeaders, this.connectTimeoutMs, this.proxyUrl, this.validateServerSsl)
            c.pongClient = this
            this.error = NULL
            this.lastPong = 0
            synchronized(this.mutex) {
                this.conn = Some(c)
                this.opened = true
                this.connecting = false
                this.closedByUser = false
            }
            spawn { this.receiveLoop(c) }
            spawn { this.pingLoop() }
            if (let Some(ex) <- this.exchange) {
                ex.onConnected(this)
            }
        } catch (e: Exception) {
            let normalized = wsNormalizeError(e)
            this.error = normalized
            synchronized(this.mutex) {
                this.connecting = false
                this.opened = false
            }
            this.reset(normalized)
            if (let Some(ex) <- this.exchange) {
                ex.onError(this, normalized)
            }
            throw normalized
        }
    }

    func decodeBinaryFrame(bytes: Array<Byte>): ?String {
        if (this.gunzip) {
            return Some(WsDecodeUtf8(WsGunzip(bytes)))
        }
        if (this.inflate) {
            return Some(WsDecodeUtf8(WsInflateRaw(bytes)))
        }
        if (this.decompressBinary) {
            return Some(WsDecodeUtf8(bytes))
        }
        None
    }

    private func receiveLoop(c: WsConnection): Unit {
        try {
            while (!c.isClosed()) {
                let frame = c.recvFrame(200)
                if (let Some(f) <- frame) {
                    if (f.binary) {
                        var text: ?String = None
                        var fatal = false
                        try {
                            text = this.decodeBinaryFrame(f.bytes)
                        } catch (e: Exception) {
                            // A frame that cannot be decompressed is connection-fatal (TS onMessage):
                            // store the error, close the transport and reject all pending futures.
                            this.error = e
                            c.close()
                            fatal = true
                        }
                        if (fatal) { break }
                        if (let Some(t) <- text) {
                            this.dispatch(t)
                        } else {
                            this.dispatchBinary(f.bytes)
                        }
                    } else {
                        this.dispatch(f.text)
                    }
                }
            }
        } catch (e: Exception) {
            c.markError("ws receive loop error: ${e.toString()}")
            if (IsNull(this.error)) {
                this.error = e
            }
        }
        c.cleanup()
        let existing = this.error
        var closedByUserNow = false
        synchronized(this.mutex) {
            closedByUserNow = this.closedByUser
        }
        var err: Any = existing
        if (c.hasError()) {
            if (IsNull(existing)) {
                let ne = NetworkError(c.errorMessage())
                this.error = ne
                err = ne
            } else {
                err = existing
            }
        } else if (IsNull(existing) && !closedByUserNow) {
            let ne = NetworkError("connection closed by remote server")
            this.error = ne
            err = ne
        }
        this.reset(err)
        if (let Some(ex) <- this.exchange) {
            ex.onError(this, err)
            ex.onClose(this, err)
        }
    }

    private func dispatch(text: String): Unit {
        var message: Any = text
        let trimmed = text.trim()
        if (trimmed.startsWith("{") || trimmed.startsWith("[") || trimmed.startsWith("\"")) {
            try {
                message = JsonParse(QuoteWsLongIntegers(trimmed))
            } catch (e: Exception) {
                message = text
            }
        }
        if (let Some(ex) <- this.exchange) {
            synchronized(this.dispatchLock) {
                try {
                    ex.routeMessage(this, message)
                } catch (e: Exception) {
                    this.reject(e, NULL)
                }
            }
        }
    }

    private func dispatchBinary(bytes: Array<Byte>): Unit {
        if (let Some(ex) <- this.exchange) {
            synchronized(this.dispatchLock) {
                try {
                    ex.routeMessage(this, bytes)
                } catch (e: Exception) {
                    this.reject(e, NULL)
                }
            }
        }
    }

    /** True when the socket is dialed and still open. */
    public func isOpen(): Bool {
        var mock = false
        var mockOpen = false
        var open = false
        var c: ?WsConnection = None
        synchronized(this.mutex) {
            mock = this.mockMode
            mockOpen = this.opened && !this.closedByUser
            open = this.opened && !this.closedByUser
            c = this.conn
        }
        if (mock) { return mockOpen }
        if (!open) { return false }
        if (let Some(conn) <- c) {
            return !conn.isClosed()
        }
        false
    }

    /**
     * Application-level keep-alive matching TS Client.onPingInterval: check lastPong against
     * keepAlive * maxPingPongMisses first, then send the exchange's `ping(client)` message or a
     * protocol PING frame when the exchange has none.
     */
    private func pingLoop(): Unit {
        while (this.isOpen()) {
            let interval = DynOptInt(this.keepAlive) ?? 30000
            if (interval <= 0) { return }
            let step = if (interval < 1000) { interval } else { Int64(1000) }
            var waited: Int64 = 0
            while (waited < interval && this.isOpen()) {
                sleep(Duration.millisecond * step)
                waited += step
            }
            if (!this.isOpen()) { return }
            let now = Now()
            var last = wsMillisValue(this.lastPong)
            if (last <= 0) {
                this.lastPong = now
                last = now
            }
            var misses = this.maxPingPongMisses
            if (misses.isNaN() || misses < 0.0) { misses = 2.0 }
            let threshold = Float64(last) + Float64(interval) * misses
            if (threshold < Float64(now)) {
                let err = RequestTimeout("Connection to ${this.url} timed out due to a ping-pong keepalive missing on time")
                this.onErrorInternal(err)
                return
            }
            var out: Any = NULL
            if (let Some(ex) <- this.exchange) {
                try {
                    out = ex.ping(this)
                } catch (e: Exception) {
                    this.onErrorInternal(e)
                    return
                }
            }
            if (!IsNull(out)) {
                if (let Some(flag) <- (out as Bool)) {
                    if (!flag) { out = NULL }
                }
            }
            if (!IsNull(out)) {
                try {
                    this.sendSync(out)
                } catch (e: Exception) {
                    return
                }
            } else {
                var c: ?WsConnection = None
                synchronized(this.mutex) {
                    c = this.conn
                }
                if (let Some(conn) <- c) {
                    try {
                        conn.sendPing()
                    } catch (e: Exception) {
                        this.onErrorInternal(e)
                        return
                    }
                }
            }
        }
        return
    }

    /** Synchronous send used by the exchange base and `watch*`. */
    public func sendSync(message: Any): Unit {
        if (this.mockMode) {
            this.mockRecordSent(message)
            return
        }
        var text = ""
        if (let Some(s) <- (message as String)) {
            text = s
        } else {
            text = JsonStringify(message, NULL)
        }
        var c: ?WsConnection = None
        synchronized(this.mutex) { c = this.conn }
        if (let Some(conn) <- c) {
            try {
                conn.sendText(text)
            } catch (e: Exception) {
                // TS watch: a failed subscription send goes through client.onError (reject all,
                // drop the dead client from exchange.clients so the next watch redials).
                this.onErrorInternal(e)
                throw e
            }
        } else {
            var closedByUserNow = false
            synchronized(this.mutex) {
                closedByUserNow = this.closedByUser
            }
            if (closedByUserNow) {
                throw wsErrorOf(this.error)
            }
            let err = NetworkError("ws: client is not connected")
            this.onErrorInternal(err)
            throw err
        }
    }

    /** TS-compatible async send: the future resolves once the frame has been handed to libcurl. */
    public func send(message: Any): Future<Any> {
        spawn {
            this.sendSync(message)
            NULL
        }
    }

    public func reset(err: Any): Unit {
        var c: ?WsConnection = None
        synchronized(this.mutex) {
            this.opened = false
            this.connecting = false
            c = this.conn
            this.conn = None
        }
        if (let Some(conn) <- c) {
            conn.close()
        }
        if (!IsNull(err)) {
            this.rejectAll(err)
        }
    }

    public func close(): Unit {
        synchronized(this.mutex) {
            this.closedByUser = true
        }
        var err = this.error
        if (IsNull(err)) {
            err = ExchangeClosedByUser("connection closed by user")
            this.error = err
        }
        this.reset(err)
    }

    public func onPong(): Unit {
        this.lastPong = Now()
    }
}

public class WsClient <: Client {
    public init(url: String) {
        super(url)
    }

    public init(url: String, exchange: Exchange, headers: Dict, timeoutMs: Int64, keepAlive: Int64) {
        super(url, exchange, headers, timeoutMs, keepAlive)
    }
}