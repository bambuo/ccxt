// PLEASE DO NOT EDIT: hand-written Cangjie WS-base tests.
//
// `npm run test-base-ws-cangjie` runs `test-runner.sh --baseTests --ws`, which compiles this file
// with the runtime sources. Other ports keep native WS base suites (Python/PHP/Java/C#); this
// file is Cangjie's equivalent: ArrayCache/ArrayCacheBy* semantics, WsOrderBook snapshot/delta/
// limit/reset/indexed/counted operations, Client future reuse/resolve/reject/close/throttle,
// URL guards and cache cleanup on close.

package ccxt

import std.collection.*

func wsBaseAssertBool(name: String, actual: Bool): Unit {
    if (!actual) {
        throw AssertionError("base WS: " + name)
    }
}

func wsBaseAssertStr(name: String, actual: String, expected: String): Unit {
    if (actual != expected) {
        throw AssertionError("base WS: " + name + " got " + actual + " expected " + expected)
    }
}

func wsBaseUrlRejected(url: String): Bool {
    try {
        assertWsUrl(url)
        false
    } catch (_: Exception) {
        true
    }
}

func testBaseWs(): Unit {
    // URL guard: ws/wss only, reject loopback/private/reserved hosts
    wsBaseAssertBool("url.localhost", wsBaseUrlRejected("ws://localhost:8080/ws"))
    wsBaseAssertBool("url.private", wsBaseUrlRejected("wss://192.168.1.10/ws"))
    wsBaseAssertBool("url.http", wsBaseUrlRejected("http://example.com/ws"))
    wsBaseAssertBool("url.public", !wsBaseUrlRejected("wss://ws-api.coincheck.com/"))
    wsBaseAssertBool("url.localhostDot", wsBaseUrlRejected("ws://localhost./ws"))
    wsBaseAssertBool("url.ipv4Short", wsBaseUrlRejected("ws://127.1/ws"))
    wsBaseAssertBool("url.ipv6Ula", wsBaseUrlRejected("wss://[fd00::1]/ws"))
    wsBaseAssertBool("url.ipv6LinkLocal", wsBaseUrlRejected("wss://[fe80::1]/ws"))
    wsBaseAssertBool("url.ipv6Mapped", wsBaseUrlRejected("wss://[::ffff:127.0.0.1]/ws"))
    wsBaseAssertBool("url.ipv6Public", !wsBaseUrlRejected("wss://[2001:4860:4860::8888]/ws"))

    // ArrayCache: append, maxSize eviction, getLimit newUpdates, clear.
    let ac = ArrayCache(2)
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "1")]))
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "1")]))
    ac.append(Dict([("symbol", "BTC/USDT"), ("id", "2")]))
    wsBaseAssertStr("cache.size", Size(ac).toString(), "2")
    wsBaseAssertStr("cache.getLimit", ac.getLimit(Some("BTC/USDT"), Some(Int64(10))).getOrThrow().toString(), "3")
    wsBaseAssertBool("cache.limitNull", ac.getLimit(Some("BTC/USDT"), Some(Int64(1))).getOrThrow() == 1)
    ac.clear()
    wsBaseAssertStr("cache.cleared", Size(ac).toString(), "0")

    // ArrayCacheBySymbolById: replace by (symbol,id) and keep hashmap rows.
    let byId = ArrayCacheBySymbolById(10)
    byId.append(Dict([("symbol", "BTC/USDT"), ("id", "7"), ("price", "1")]))
    byId.append(Dict([("symbol", "BTC/USDT"), ("id", "7"), ("price", "2")]))
    wsBaseAssertStr("byId.size", Size(byId).toString(), "1")
    wsBaseAssertStr("byId.mergedPrice", AnyToStr(AsDict(AsArr(byId).jsGet(0)).jsGet("price")), "2")
    wsBaseAssertBool("byId.hashmap", byId.hashmap.size > 0)

    // ArrayCacheByOutcomeById groups rows by outcome+id.
    let byOutcome = ArrayCacheByOutcomeById(10)
    byOutcome.append(Dict([("outcome", "YES"), ("id", "o1"), ("price", "0.4")]))
    byOutcome.append(Dict([("outcome", "YES"), ("id", "o1"), ("price", "0.6")]))
    byOutcome.append(Dict([("outcome", "NO"), ("id", "o1"), ("price", "0.6")]))
    wsBaseAssertStr("byOutcome.size", Size(byOutcome).toString(), "2")

    // ArrayCacheBySymbolBySide: rows keyed by symbol+side.
    let bySide = ArrayCacheBySymbolBySide(10)
    bySide.append(Dict([("symbol", "BTC/USDT"), ("side", "buy"), ("id", "1")]))
    bySide.append(Dict([("symbol", "BTC/USDT"), ("side", "buy"), ("id", "1"), ("amount", "2")]))
    bySide.append(Dict([("symbol", "BTC/USDT"), ("side", "sell"), ("id", "2")]))
    wsBaseAssertStr("bySide.size", Size(bySide).toString(), "2")

    // ArrayCacheByTimestamp: replace same timestamp row, keep time ordering.
    let tsCache = ArrayCacheByTimestamp(10)
    let row1 = ArrayList<Any>([1000, 10.0, 11.0])
    tsCache.append(row1)
    let row2 = ArrayList<Any>([1000, 20.0, 21.0])
    tsCache.append(row2)
    wsBaseAssertStr("tsCache.dedup", Size(tsCache).toString(), "1")
    wsBaseAssertStr("tsCache.update", AnyToStr(AsArr(AsArr(tsCache).jsGet(0)).jsGet(1)), "20")
    wsBaseAssertStr("tsCache.getLimit", tsCache.getLimit(None, None).getOrThrow().toString(), "1")

    // WsOrderBook: snapshot, top levels, limit copy, stale nonce ignored, delta update, reset.
    let bids = ArrayList<Any>()
    bids.add(ArrayList<Any>(["100.0", "1.0"]))
    bids.add(ArrayList<Any>(["99.0", "2.0"]))
    let asks = ArrayList<Any>()
    asks.add(ArrayList<Any>(["101.0", "1.5"]))
    asks.add(ArrayList<Any>(["102.0", "2.5"]))
    let snap = Dict([("symbol", "BTC/USDT"), ("timestamp", 1000), ("nonce", 5), ("bids", bids), ("asks", asks)])
    let book = WsMakeOrderBook(snap, 9007199254740991)
    wsBaseAssertStr("book.symbol", book.symbol.getOrThrow(), "BTC/USDT")
    wsBaseAssertStr("book.bidsSize", Size(book.jsGet("bids")).toString(), "2")
    wsBaseAssertStr("book.bidTop", AnyToStr(AsArr(AsArr(book.jsGet("bids")).jsGet(0)).jsGet(0)), "100.0")
    wsBaseAssertStr("book.askTop", AnyToStr(AsArr(AsArr(book.jsGet("asks")).jsGet(0)).jsGet(0)), "101.0")
    let limited = WsMakeOrderBook(snap, 1).limit()
    wsBaseAssertStr("book.limit", Size(limited.jsGet("bids")).toString(), "1")
    book.update(Dict([("nonce", 4), ("bids", bids), ("asks", asks)]))
    wsBaseAssertStr("book.staleNonceIgnored", book.nonce.getOrThrow().toString(), "5")
    let newBids = ArrayList<Any>()
    newBids.add(ArrayList<Any>(["98.0", "3.0"]))
    let newAsks = ArrayList<Any>()
    newAsks.add(ArrayList<Any>(["101.0", "0"]))
    book.update(Dict([("nonce", 6), ("bids", newBids), ("asks", newAsks)]))
    wsBaseAssertStr("book.updateBidTop", AnyToStr(AsArr(AsArr(book.jsGet("bids")).jsGet(0)).jsGet(0)), "98.0")
    wsBaseAssertStr("book.updateAskRemoved", Size(book.jsGet("asks")).toString(), "1")
    book.reset(Dict([("bids", bids), ("asks", asks)]))
    wsBaseAssertStr("book.resetBids", Size(book.jsGet("bids")).toString(), "2")

    // CountedOrderBook / IndexedOrderBook sides.
    let countedBook = CountedOrderBook()
    countedBook.setup(Dict([("bids", ArrayList<Any>()), ("asks", ArrayList<Any>()), ("nonce", Int64(1))]), None)
    countedBook.bids.storeArray(ArrayList<Any>([Float64(100.0), Float64(1.0), Int64(2)]))
    wsBaseAssertStr("countedBook.size", Size(countedBook.bids).toString(), "1")
    wsBaseAssertStr("countedBook.bidCount", AnyToStr(AsArr(countedBook.bids.items()[0]).jsGet(2)), "2")
    let indexedBook = IndexedOrderBook()
    indexedBook.setup(Dict([("bids", ArrayList<Any>()), ("asks", ArrayList<Any>()), ("nonce", Int64(1))]), None)
    indexedBook.bids.storeArray(ArrayList<Any>([Float64(100.0), Float64(1.0), "id1"]))
    indexedBook.bids.storeArray(ArrayList<Any>([Float64(101.0), Float64(2.0), "id2"]))
    wsBaseAssertStr("indexedBook.size", Size(indexedBook.bids).toString(), "2")
    indexedBook.bids.storeArray(ArrayList<Any>([NULL, Float64(0.0), "id2"]))
    wsBaseAssertStr("indexedBook.remove", Size(indexedBook.bids).toString(), "1")

    // Client future() reuse/settle/resolve/reject/rejectAll/close.
    let client1 = WsClient("wss://example.com/ws")
    let pending = client1.future("h1")
    wsBaseAssertBool("future.pending", !pending.isDone())
    let reused = client1.future("h1")
    reused.resolve(Int64(7))
    wsBaseAssertBool("future.reusePending", pending.isDone())
    wsBaseAssertStr("future.value", AnyToStr(pending.waitResult()), "7")
    wsBaseAssertBool("future.reuseResolved", client1.future("h1").isDone())
    let settled = client1.future("h2")
    settled.reject(ExchangeError("boom"))
    wsBaseAssertBool("future.settledNotReused", !client1.future("h2").isDone())
    let client2 = WsClient("wss://example.com/ws")
    let resolved = client2.future("r1")
    client2.resolve("ok", "r1")
    wsBaseAssertStr("client.resolve", AnyToStr(resolved.waitResult()), "ok")
    wsBaseAssertBool("future.freshAfterResolve", !client2.future("r1").isDone())
    let rejected = client2.future("r2")
    client2.reject(ExchangeError("bad"), "r2")
    let rejectedThrew = try {
        rejected.waitResult()
        false
    } catch (_: Exception) {
        true
    }
    wsBaseAssertBool("client.reject", rejectedThrew)
    client2.reject(NetworkError("early"), "r3")
    wsBaseAssertBool("client.rejectStored", client2.future("r3").isDone())
    let fa = client2.future("a")
    let fb = client2.future("b")
    client2.reject(NetworkError("all"), NULL)
    wsBaseAssertBool("client.rejectAll", fa.isDone() && fb.isDone())
    let closing = WsClient("wss://example.com/ws")
    let closePending = closing.future("pending")
    closing.close()
    wsBaseAssertBool("client.closePendingRejected", closePending.isDone())
    wsBaseAssertBool("client.closeErrorType", closing.error is ExchangeClosedByUser)
    closing.close()
    wsBaseAssertBool("client.closeKeepsError", closing.error is ExchangeClosedByUser)
    closing.onPong()
    wsBaseAssertBool("client.onPong", Num(closing.lastPong) > 0.0)

    // Client options from exchange options/streaming and headers/cookies/protocols.
    let optEx = Exchange()
    optEx.options.add("ws", Dict([("timeout", Int64(4321)), ("keepAlive", Int64(12345)), ("maxPingPongMisses", 3.0), ("gunzip", true), ("inflate", true), ("decompressBinary", false), ("cookies", Dict([("cookieA", "1")])), ("protocols", "proto-1"), ("cost", 1.0)]))
    optEx.options.add("enableRateLimit", false)
    optEx.options.add("wssProxy", "http://proxy.example.com:8080")
    optEx.streaming = Dict([("timeout", Int64(9999)), ("keepAlive", Int64(7777)), ("options", Dict([("headers", Dict([("X-Stream", "s")]))]))])
    optEx.validateServerSsl = false
    let optClient = optEx.client("wss://example.com/ws")
    wsBaseAssertStr("client.url", optClient.url, "wss://example.com/ws")
    wsBaseAssertStr("client.timeout", optClient.connectTimeoutMs.toString(), "4321")
    wsBaseAssertStr("client.keepAlive", AnyToStr(optClient.keepAlive), "12345")
    wsBaseAssertBool("client.flags", optClient.gunzip && optClient.inflate && !optClient.decompressBinary && !optClient.validateServerSsl && !optClient.enableRateLimit)
    wsBaseAssertStr("client.protocols", AnyToStr(optClient.protocols), "proto-1")
    wsBaseAssertBool("client.cookies", optClient.cookies.isSome() && optClient.cookies.getOrThrow().size == 1)
    wsBaseAssertStr("client.proxy", optClient.proxyUrl.getOrThrow(), "http://proxy.example.com:8080")
    wsBaseAssertStr("client.headers", AnyToStr(optClient.headers.jsGet("X-Stream")), "s")
    wsBaseAssertBool("client.registered", optEx.clients.contains("wss://example.com/ws"))
    let headerClient = WsClient("wss://example.com/ws")
    headerClient.headers.add("X-Test", "1")
    headerClient.cookies = Some(Dict([("a", "1"), ("b", "2")]))
    headerClient.protocols = "graphql-ws"
    let built = headerClient.buildConnectHeaders()
    wsBaseAssertStr("client.cookieHeader", AnyToStr(built.jsGet("Cookie")), "a=1; b=2")
    wsBaseAssertStr("client.protocolHeader", AnyToStr(built.jsGet("Sec-WebSocket-Protocol")), "graphql-ws")
    wsBaseAssertStr("client.baseHeader", AnyToStr(built.jsGet("X-Test")), "1")

    // WS send throttling follows exchange rateLimit.
    let throttleEx = Exchange()
    throttleEx.rateLimit = Some(Float64(25.0))
    let throttleClient = throttleEx.client("wss://example.com/ws")
    wsBaseAssertBool("throttle.enabled", throttleClient.enableRateLimit)
    let start = Now()
    throttleClient.throttle(1.0)
    let first = Now()
    throttleClient.throttle(1.0)
    let second = Now()
    wsBaseAssertBool("throttle.firstImmediate", first - start < 500)
    wsBaseAssertBool("throttle.secondWaits", second - first >= 10)

    // Exchange.close removes registered clients and honours cleanInstanceCache.
    let closeEx = Exchange()
    closeEx.orderbooks.add("BTC/USDT", "book")
    closeEx.tickers.add("BTC/USDT", "ticker")
    closeEx.clients.add("wss://example.com/ws", "not-a-client")
    closeEx.close()
    wsBaseAssertBool("close.removesClients", !closeEx.clients.contains("wss://example.com/ws"))
    wsBaseAssertBool("close.keepsCaches", closeEx.orderbooks.contains("BTC/USDT") && closeEx.tickers.contains("BTC/USDT"))
}

main(): Int64 {
    try {
        testBaseWs()
        0
    } catch (e: Exception) {
        println("[TEST_FAILURE][CANGJIE] base WS tests failed: " + e.message)
        1
    }
}