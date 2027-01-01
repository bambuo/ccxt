// PLEASE DO NOT EDIT: hand-written Cangjie test runner for the official CCXT tests.
//
// Invoked by cangjie/scripts/test-runner.sh (and `node run-tests --cangjie ...`). It mirrors the
// relevant parts of ts/src/test/tests.ts:
//   - static request/response fixtures (--request / --response): reads
//     ts/src/test/static/{request,response}/<exchange>.json, instantiates the exchange with
//     static markets/currencies fixtures (offline), serves responses through the fetch mock and
//     compares URL/body/parsed results honoring skipKeys/forceCheckKeys/description/disabled
//   - live public unified-method tests (default with no static flags): loadMarkets + fetchCurrencies/
//     fetchTicker/fetchTickers/fetchOrderBook/fetchTrades/fetchOHLCV/fetchStatus/fetchTime with
//     structure validators and retries
//   - --idTests: offline brokerId injection checks (bit2me, bybit, coinbase, cryptocom)
//   - --baseTests is handled by test-runner.sh (delegates to selftest.sh)
//   - prints the [TEST_FAILURE] / [INFO][CANGJIE][TEST_SUCCESS] markers run-tests.js expects
package ccxt

import std.collection.*
import std.fs.*
import std.env.*
import std.time.*

// ---------------------------------------------------------------------------
// Dynamic fixture argument conversion (JSON values -> typed Cangjie method args)
// ---------------------------------------------------------------------------

func TestArgRaw(args: ArrayList<Any>, index: Int64): Any {
    if (index < 0 || index >= args.size) { return NULL }
    args[index]
}

func TestArgStr(args: ArrayList<Any>, index: Int64, defaultValue: String): String {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    if (let Some(s) <- (value as String)) { return s }
    if (let Some(i) <- (value as Int64)) { return i.toString() }
    if (let Some(f) <- (value as Float64)) {
        if (!f.isNaN()) { return FloatStr(f) }
    }
    if (let Some(b) <- (value as Bool)) { return if (b) { "true" } else { "false" } }
    throw ExchangeError("expected string fixture arg at index ${index.toString()}, got ${TypeOf(value)}")
}

func TestArgOptStr(args: ArrayList<Any>, index: Int64, defaultValue: ?String): ?String {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    if (let Some(s) <- (value as String)) { return Some(s) }
    Some(TestArgStr(args, index, ""))
}

func TestArgFloat(args: ArrayList<Any>, index: Int64, defaultValue: Float64): Float64 {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    let n = Num(value)
    if (n.isNaN()) {
        throw ExchangeError("expected numeric fixture arg at index ${index.toString()}, got ${AnyToStr(value)}")
    }
    n
}

func TestArgOptFloat(args: ArrayList<Any>, index: Int64, defaultValue: ?Float64): ?Float64 {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    Some(TestArgFloat(args, index, 0.0))
}

func TestArgInt(args: ArrayList<Any>, index: Int64, defaultValue: Int64): Int64 {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    let n = Num(value)
    if (n.isNaN()) {
        throw ExchangeError("expected integer fixture arg at index ${index.toString()}, got ${AnyToStr(value)}")
    }
    ToInt(n)
}

func TestArgOptInt(args: ArrayList<Any>, index: Int64, defaultValue: ?Int64): ?Int64 {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    Some(TestArgInt(args, index, 0))
}

func TestArgBool(args: ArrayList<Any>, index: Int64, defaultValue: Bool): Bool {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    if (let Some(b) <- (value as Bool)) { return b }
    throw ExchangeError("expected bool fixture arg at index ${index.toString()}, got ${TypeOf(value)}")
}

func TestArgDict(args: ArrayList<Any>, index: Int64): Dict {
    if (index >= args.size) { return Dict() }
    let value = args[index]
    if (IsNull(value)) { return Dict() }
    if (let Some(d) <- (value as Dict)) { return d }
    throw ExchangeError("expected dict fixture arg at index ${index.toString()}, got ${TypeOf(value)}")
}

func TestArgDictList(args: ArrayList<Any>, index: Int64): ArrayList<Dict> {
    let result = ArrayList<Dict>()
    if (index >= args.size) { return result }
    let value = args[index]
    if (IsNull(value)) { return result }
    let rows = AsArr(value)
    for (row in rows) {
        if (let Some(d) <- (row as Dict)) {
            result.add(d)
        } else {
            throw ExchangeError("expected dict in list fixture arg at index ${index.toString()}, got ${TypeOf(row)}")
        }
    }
    result
}

func TestArgStrList(args: ArrayList<Any>, index: Int64): ArrayList<String> {
    let result = ArrayList<String>()
    if (index >= args.size) { return result }
    let value = args[index]
    if (IsNull(value)) { return result }
    let rows = AsArr(value)
    for (row in rows) {
        if (let Some(s) <- (row as String)) {
            result.add(s)
        } else {
            throw ExchangeError("expected string in list fixture arg at index ${index.toString()}, got ${TypeOf(row)}")
        }
    }
    result
}

func TestArgOptStrList(args: ArrayList<Any>, index: Int64, defaultValue: ?ArrayList<String>): ?ArrayList<String> {
    if (index >= args.size) { return defaultValue }
    let value = args[index]
    if (IsNull(value)) { return defaultValue }
    Some(TestArgStrList(args, index))
}

func TestArgAnyList(args: ArrayList<Any>, index: Int64): ArrayList<Any> {
    if (index >= args.size) { return ArrayList<Any>() }
    let value = args[index]
    if (IsNull(value)) { return ArrayList<Any>() }
    AsArr(value)
}

func TestArgNestedStrList(args: ArrayList<Any>, index: Int64): ArrayList<ArrayList<String>> {
    let result = ArrayList<ArrayList<String>>()
    if (index >= args.size) { return result }
    let value = args[index]
    if (IsNull(value)) { return result }
    for (row in AsArr(value)) {
        let inner = ArrayList<String>()
        for (item in AsArr(row)) {
            if (let Some(s) <- (item as String)) {
                inner.add(s)
            } else {
                throw ExchangeError("expected string in nested list fixture arg at index ${index.toString()}, got ${TypeOf(item)}")
            }
        }
        result.add(inner)
    }
    result
}

/** Normalize typed generic return containers to the dynamic shape the assertions compare. */
func TestOptDictRowsToAny(rows: ArrayList<?Dict>): ArrayList<Any> {
    let out = ArrayList<Any>()
    for (row in rows) { out.add(OptToAny(row)) }
    out
}

func TestOhlcvRowsToAny(rows: ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>): ArrayList<Any> {
    let out = ArrayList<Any>()
    for (row in rows) {
        let item = ArrayList<Any>()
        item.add(OptToAny(row[0]))
        item.add(OptToAny(row[1]))
        item.add(OptToAny(row[2]))
        item.add(OptToAny(row[3]))
        item.add(OptToAny(row[4]))
        item.add(OptToAny(row[5]))
        out.add(item)
    }
    out
}

func TestTuple2ToAny(first: Any, second: Any): ArrayList<Any> {
    let out = ArrayList<Any>()
    out.add(first)
    out.add(second)
    out
}

// ---------------------------------------------------------------------------
// Fixture helpers (ports of tests.ts helpers)
// ---------------------------------------------------------------------------

func TestReadTextMaybe(path: String): ?String {
    if (!exists(path)) { return None }
    Some(String.fromUtf8(File.readFrom(path)))
}

func TestReadStaticJsonMaybe(root: String, exchangeId: String, subdir: String): Any {
    let path = "${root}/ts/src/test/static/${subdir}/${exchangeId}.json"
    if (!exists(path)) { return NULL }
    let text = String.fromUtf8(File.readFrom(path))
    JsonParse(text)
}

func TestRemoveHostnameFromUrl(url: ?String): ?String {
    if (let Some(text) <- url) {
        let parts = text.jsSplit("/")
        var result = ""
        var i = 0
        while (i < parts.size) {
            if (i > 2) {
                let current = parts[i]
                let queryAt = current.jsIndexOf("?")
                if (queryAt >= 0) {
                    result = result + "/" + current[0..queryAt]
                    break
                }
                result = result + "/" + current
            }
            i += 1
        }
        return Some(result)
    }
    None
}

func TestUrlencodedToDict(url: ?String): Dict {
    let result = Dict()
    if (let Some(text) <- url) {
        let parts = text.jsSplit("&")
        for (part in parts) {
            let keyValue = part.jsSplit("=")
            if (keyValue.size != 2) { continue }
            let key = keyValue[0]
            var value: Any = keyValue[1]
            if (let Some(s) <- (value as String)) {
                if (s.startsWith("[") || s.startsWith("{")) {
                    value = JsonParse(s)
                }
            }
            result.add(key, value)
        }
    }
    result
}

func TestListHasString(list: ArrayList<Any>, value: String): Bool {
    for (item in list) {
        if (let Some(s) <- (item as String)) {
            if (s == value) { return true }
        }
    }
    false
}

func TestEffectiveSkipKeys(exchange: Exchange, exchangeData: Dict, entry: Dict): ArrayList<String> {
    let rawSkip = exchange.safeList(exchangeData, "skipKeys", ArrayList<Any>())
    let forceCheck = exchange.safeList(entry, "forceCheckKeys", ArrayList<Any>())
    let result = ArrayList<String>()
    for (item in rawSkip) {
        if (let Some(s) <- (item as String)) {
            if (!TestListHasString(forceCheck, s)) {
                result.add(s)
            }
        }
    }
    result
}

func TestIsEmptyOutputValue(value: Any): Bool {
    if (IsNull(value)) { return true }
    if (let Some(b) <- (value as Bool)) { return !b }
    if (let Some(s) <- (value as String)) { return s.size == 0 }
    if (value is Dict) { return false }
    if (value is ArrayList<Any>) { return false }
    if (value is WsArrayLike) { return false }
    if (let Some(i) <- (value as Int64)) { return i == 0 }
    if (let Some(f) <- (value as Float64)) { return f == 0.0 }
    false
}

func TestAsArrayListValue(value: Any): ?ArrayList<Any> {
    if (value is ArrayList<Any> || value is ArrayList<Dict> || value is ArrayList<String> || value is ArrayList<Int64> || value is ArrayList<Float64> || value is ArrayList<Bool> || value is WsArrayLike) {
        return Some(AsArr(value))
    }
    if (let Some(opt) <- (value as Option<ArrayList<Any>>)) { return Some(AsArr(opt)) }
    if (let Some(opt) <- (value as Option<ArrayList<String>>)) { return Some(AsArr(opt)) }
    if (let Some(opt) <- (value as Option<ArrayList<Dict>>)) { return Some(AsArr(opt)) }
    if (let Some(opt) <- (value as Option<ArrayList<Int64>>)) { return Some(AsArr(opt)) }
    if (let Some(opt) <- (value as Option<ArrayList<Float64>>)) { return Some(AsArr(opt)) }
    if (let Some(opt) <- (value as Option<ArrayList<Bool>>)) { return Some(AsArr(opt)) }
    None
}

func TestScalarKind(value: Any): Int64 {
    if (IsNull(value)) { return 0 }
    if (value is Bool) { return 1 }
    if (value is String) { return 2 }
    if (value is Int64 || value is Float64) { return 3 }
    4
}

func TestJsonDebug(value: Any): String {
    var text = ""
    try {
        text = JsonStringify(value, NULL)
    } catch (_: Exception) {
        text = AnyToStr(value)
    }
    if (text.size > 400) {
        text = text[0..400] + "..."
    }
    text
}

func TestAssert(condition: Bool, message: String, stored: Any, computed: Any, key: ?String): Unit {
    if (condition) { return }
    let prefix = if (let Some(k) <- key) { "[${k}] " } else { "" }
    throw ExchangeError("${prefix}${message} | stored=${TestJsonDebug(stored)} | calculated=${TestJsonDebug(computed)}")
}

func TestAssertNewAndStoredOutput(exchange: Exchange, skipKeys: ArrayList<String>, newOutput: Any, storedOutput: Any, strictTypeCheck: Bool, assertingKey: ?String): Unit {
    if (IsNull(newOutput) && IsNull(storedOutput)) { return }
    if (TestIsEmptyOutputValue(newOutput) && TestIsEmptyOutputValue(storedOutput)) { return }
    if (let Some(newStr) <- (newOutput as String)) {
        if (let Some(storedStr) <- (storedOutput as String)) {
            if (newStr.startsWith("{") && storedStr.startsWith("{")) {
                let parsedNew = JsonParse(newStr)
                let parsedStored = JsonParse(storedStr)
                TestAssertNewAndStoredOutput(exchange, skipKeys, parsedNew, parsedStored, strictTypeCheck, assertingKey)
                return
            }
        }
    }
    let newList = TestAsArrayListValue(newOutput)
    let storedList = TestAsArrayListValue(storedOutput)
    if (newList.isSome() || storedList.isSome()) {
        if (newList.isNone() || storedList.isNone()) {
            TestAssert(false, "output type mismatch (list vs non-list)", storedOutput, newOutput, assertingKey)
            return
        }
        let nl = newList.getOrThrow()
        let sl = storedList.getOrThrow()
        TestAssert(nl.size == sl.size, "output length mismatch", storedOutput, newOutput, assertingKey)
        for (i in 0..sl.size) {
            TestAssertNewAndStoredOutput(exchange, skipKeys, nl[i], sl[i], strictTypeCheck, assertingKey)
        }
        return
    }
    if (let Some(newDict) <- (newOutput as Dict)) {
        if (let Some(storedDict) <- (storedOutput as Dict)) {
            let newKeys = newDict.keys()
            let storedKeys = storedDict.keys()
            TestAssert(storedKeys.size == newKeys.size, "output length mismatch", storedOutput, newOutput, assertingKey)
            for (key in storedKeys) {
                if (!newKeys.contains(key)) {
                    TestAssert(false, "output key missing: ${key}", storedOutput, newOutput, assertingKey)
                }
                if (skipKeys.contains(key)) { continue }
                let newValue = newDict.jsGet(key)
                let storedValue = storedDict.jsGet(key)
                let childKey: ?String = if (let Some(parent) <- assertingKey) { Some("${parent}.${key}") } else { Some(key) }
                TestAssertNewAndStoredOutput(exchange, skipKeys, newValue, storedValue, strictTypeCheck, childKey)
            }
            return
        }
        TestAssert(false, "output type mismatch (dict vs non-dict)", storedOutput, newOutput, assertingKey)
        return
    }
    if (storedOutput is Dict) {
        TestAssert(false, "output type mismatch (non-dict vs dict)", storedOutput, newOutput, assertingKey)
        return
    }
    let newKind = TestScalarKind(newOutput)
    let storedKind = TestScalarKind(storedOutput)
    TestAssert(newKind == storedKind, "output type mismatch", storedOutput, newOutput, assertingKey)
    if (newKind == 2) {
        let newText = (newOutput as String).getOrThrow()
        let storedText = (storedOutput as String).getOrThrow()
        TestAssert(newText == storedText, "output value mismatch: ${newText} != ${storedText}", storedOutput, newOutput, assertingKey)
        return
    }
    if (newKind == 1) {
        let newBool = (newOutput as Bool).getOrThrow()
        let storedBool = (storedOutput as Bool).getOrThrow()
        TestAssert(newBool == storedBool, "output value mismatch: ${newBool.toString()} != ${storedBool.toString()}", storedOutput, newOutput, assertingKey)
        return
    }
    if (newKind == 3) {
        let newNum = exchange.parseToNumeric(OptToAny(exchange.numberToString(newOutput)))
        let storedNum = exchange.parseToNumeric(OptToAny(exchange.numberToString(storedOutput)))
        TestAssert(newNum == storedNum, "output value mismatch: ${newNum.toString()} != ${storedNum.toString()}", storedOutput, newOutput, assertingKey)
        return
    }
    TestAssert(TestJsonDebug(newOutput) == TestJsonDebug(storedOutput), "output value mismatch", storedOutput, newOutput, assertingKey)
}

func TestAssertStaticRequestOutput(exchange: Exchange, outputType: String, skipKeys: ArrayList<String>, storedUrl: ?String, requestUrl: ?String, callOutput: Any, newOutput: ?String, storedOutputStr: ?String): Unit {
    if (storedUrl != requestUrl) {
        let storedPath = TestRemoveHostnameFromUrl(storedUrl)
        let requestPath = TestRemoveHostnameFromUrl(requestUrl)
        TestAssert(storedPath == requestPath, "url mismatch", OptToAny(storedPath), OptToAny(requestPath), None)
    }
    let storedIsNull = IsNull(callOutput)
    let newIsNull = newOutput.isNone()
    if (storedIsNull && newIsNull) {
        if (storedUrl.isSome() && requestUrl.isSome()) {
            let storedParts = storedUrl.getOrThrow().jsSplit("?")
            let requestParts = requestUrl.getOrThrow().jsSplit("?")
            let storedQuery: ?String = if (storedParts.size > 1) { Some(storedParts[1]) } else { None }
            let requestQuery: ?String = if (requestParts.size > 1) { Some(requestParts[1]) } else { None }
            if (storedQuery.isNone() && requestQuery.isNone()) { return }
            let storedParams = TestUrlencodedToDict(storedQuery)
            let requestParams = TestUrlencodedToDict(requestQuery)
            TestAssertNewAndStoredOutput(exchange, skipKeys, requestParams, storedParams, true, None)
            return
        }
    }
    var storedValue: Any = callOutput
    var newValue: Any = OptToAny(newOutput)
    if (outputType == "json" && !storedIsNull && !newIsNull) {
        if (let Some(st) <- (storedValue as String)) { storedValue = JsonParse(st) }
        if (let Some(nt) <- (newValue as String)) { newValue = JsonParse(nt) }
    } else if (outputType == "urlencoded" && !storedIsNull && !newIsNull) {
        storedValue = TestUrlencodedToDict(storedOutputStr)
        newValue = TestUrlencodedToDict(newOutput)
    } else if (outputType == "both") {
        var storedIsJson = false
        if (let Some(st) <- storedOutputStr) {
            if (st.startsWith("{") || st.startsWith("[")) { storedIsJson = true }
        }
        if (storedIsJson) {
            if (let Some(st) <- storedOutputStr) { storedValue = JsonParse(st) }
            if (let Some(nt) <- newOutput) { newValue = JsonParse(nt) }
        } else {
            storedValue = TestUrlencodedToDict(storedOutputStr)
            newValue = TestUrlencodedToDict(newOutput)
        }
    }
    TestAssertNewAndStoredOutput(exchange, skipKeys, newValue, storedValue, true, None)
}

func TestAssertStaticResponseOutput(exchange: Exchange, skipKeys: ArrayList<String>, computedResult: Any, storedResult: Any): Unit {
    TestAssertNewAndStoredOutput(exchange, skipKeys, computedResult, storedResult, false, None)
}

// ---------------------------------------------------------------------------
// Offline exchange construction and fixture runners
// ---------------------------------------------------------------------------

func TestCreateOfflineHarness(root: String, exchangeId: String): TestHarness {
    let config = Dict([
        ("enableRateLimit", false),
        ("rateLimit", Int64(1)),
        ("httpProxy", "http://fake:8080"),
        ("httpsProxy", "http://fake:8080"),
        ("apiKey", "key"),
        ("secret", "secretsecret"),
        ("password", "password"),
        ("walletAddress", "wallet"),
        ("privateKey", "0xff3bdd43534543d421f05aec535965b5050ad6ac15345435345435453495e771"),
        ("uid", "uid"),
        ("token", "token"),
        ("login", "login"),
        ("accountId", "12345")
    ])
    if (exchangeId == "grvt") {
        config.add("apiKey", "")
        config.add("secret", "")
    }
    if (exchangeId == "backpack") {
        config.add("secret", "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=")
    }
    let markets = TestReadStaticJsonMaybe(root, exchangeId, "markets")
    if (!IsNull(markets)) { config.add("markets", markets) }
    let currencies = TestReadStaticJsonMaybe(root, exchangeId, "currencies")
    if (!IsNull(currencies)) { config.add("currencies", currencies) }
    config.add("options", Dict([
        ("enableUnifiedAccount", true),
        ("enableUnifiedMargin", false),
        ("accessToken", "token"),
        ("expires", Int64(999999999999999)),
        ("leverageBrackets", Dict())
    ]))
    let harness = TestHarness(config)
    let exchange = harness.asExchange()
    exchange.ensureDescribed()
    if (let Some(c) <- (currencies as Dict)) { exchange.currencies = c }
    exchange.accounts = Some(ArrayList<Dict>([
        Dict([("id", "myAccount"), ("code", "USDT")]),
        Dict([("id", "myAccount"), ("code", "USDC")])
    ]))
    harness
}

func TestApplyAuth(exchange: Exchange, data: Dict, withAccounts: Bool): Unit {
    let apiKey = exchange.safeString(data, "apiKey", None)
    if (let Some(s) <- apiKey) { if (s.size > 0) { exchange.apiKey = s } }
    let secret = exchange.safeString(data, "secret", None)
    if (let Some(s) <- secret) { if (s.size > 0) { exchange.secret = s } }
    let privateKey = exchange.safeString(data, "privateKey", None)
    if (let Some(s) <- privateKey) { if (s.size > 0) { exchange.privateKey = s } }
    let walletAddress = exchange.safeString(data, "walletAddress", None)
    if (let Some(s) <- walletAddress) { if (s.size > 0) { exchange.walletAddress = s } }
    if (withAccounts) {
        if (let Some(accounts) <- exchange.safeList(data, "accounts", None)) {
            let converted = ArrayList<Dict>()
            for (row in accounts) {
                if (let Some(d) <- (row as Dict)) { converted.add(d) }
            }
            exchange.accounts = Some(converted)
        }
    }
}

func TestRunRequestEntry(harness: TestHarness, method: String, data: Dict, outputType: String, skipKeys: ArrayList<String>): Unit {
    let exchange = harness.asExchange()
    var output: ?String = None
    var requestUrl: ?String = None
    let inputArgs = exchange.safeList(data, "input", ArrayList<Any>())
    // Intercept immediately after sign() records last_request_* (instead of relying on the
    // fake-proxy InvalidProxySettings exception, which Cangjie's spawn runtime prints even
    // when the Future consumer catches it). Parsing the empty response may still throw; the
    // request assertions only need the recorded URL/body.
    exchange.last_request_url = None
    exchange.last_request_body = None
    exchange.last_request_headers = None
    exchange.enableFetchMock = true
    exchange.stopAfterFirstRequest = true
    exchange.fetchMockCount = 0
    exchange.fetchMockByUrl = None
    exchange.fetchMockResponse = NULL
    var errorText: ?String = None
    try {
        harness.invoke(method, inputArgs)
    } catch (e: Exception) {
        // best-effort: the fixture asserts the recorded request after the call
        errorText = Some(e.toString())
    } finally {
        exchange.enableFetchMock = false
        exchange.stopAfterFirstRequest = false
        exchange.fetchMockCount = 0
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
    if (exchange.last_request_url.isSome()) {
        requestUrl = exchange.last_request_url
        output = exchange.last_request_body
    } else if (let Some(err) <- errorText) {
        throw ExchangeError("request not captured: ${err}")
    }
    let callOutput = SafeValue(data, "output")
    let callOutputStr = exchange.safeString(data, "output", None)
    let storedUrl = exchange.safeString(data, "url", None)
    TestAssertStaticRequestOutput(exchange, outputType, skipKeys, storedUrl, requestUrl, callOutput, output, callOutputStr)
    if (let Some(storedHeaders) <- exchange.safeDict(data, "headers", None)) {
        let sentHeaders = exchange.last_request_headers ?? Dict()
        for (headerKey in storedHeaders.keys()) {
            let storedHeaderValue = exchange.safeString(storedHeaders, headerKey, None)
            let sentHeaderValue = exchange.safeString(sentHeaders, headerKey, None)
            TestAssert(storedHeaderValue == sentHeaderValue, "header mismatch for ${headerKey}", OptToAny(storedHeaderValue), OptToAny(sentHeaderValue), Some(headerKey))
        }
    }
}

func TestRunResponseEntry(harness: TestHarness, method: String, skipKeys: ArrayList<String>, data: Dict): Unit {
    let exchange = harness.asExchange()
    let expectedResult = SafeValue(data, "parsedResponse")
    let responsesByUrl = exchange.safeDict(data, "httpResponseByUrl", None)
    exchange.enableFetchMock = true
    if (let Some(byUrl) <- responsesByUrl) {
        exchange.fetchMockByUrl = Some(byUrl)
        exchange.fetchMockResponse = NULL
    } else {
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = data.jsGet("httpResponse")
    }
    try {
        let inputArgs = exchange.safeList(data, "input", ArrayList<Any>())
        let unifiedResult = harness.invoke(method, inputArgs)
        TestAssertStaticResponseOutput(exchange, skipKeys, unifiedResult, expectedResult)
    } finally {
        exchange.enableFetchMock = false
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
}

// ---------------------------------------------------------------------------
// Static WebSocket frame fixtures (ts/src/test/static/ws/<id>.json)
// ---------------------------------------------------------------------------

func TestWsSleep(millis: Int64): Unit {
    if (millis > 0) { sleep(Duration.millisecond * millis) }
}

func TestWsSetupMockTransport(exchange: Exchange, url: String): Unit {
    let client = exchange.client(url)
    client.setupMockTransport()
}

func TestWsPendingFutures(exchange: Exchange, url: String): Bool {
    let client = exchange.client(url)
    for (key in client.futures.keys()) {
        if (let Some(f) <- (client.futures.jsGet(key) as FutureInterface)) {
            if (!f.isDone()) { return true }
        } else {
            return true
        }
    }
    false
}

func TestWsRequestWasSent(exchange: Exchange, url: String, id: String): Bool {
    let client = exchange.client(url)
    for (item in client.mockSentMessages) {
        if (exchange.safeString(item, "id", None) == Option<String>.Some(id)) {
            return true
        }
    }
    false
}

func TestWsRejectPendingFutures(exchange: Exchange, url: String): Unit {
    let client = exchange.client(url)
    let keys = ArrayList<String>()
    for (key in client.futures.keys()) { keys.add(key) }
    for (key in keys) {
        client.reject(ExchangeError("static ws test: the injected messages did not resolve the watch future"), key)
    }
}

func TestWsInjectMessages(exchange: Exchange, url: String, messages: ArrayList<Any>, sequential: Bool): Unit {
    let client = exchange.client(url)
    for (i in 0..messages.size) {
        let frame = messages[i]
        var waited: Int64 = 0
        while (!TestWsPendingFutures(exchange, url) && waited < 5000 && (sequential || !client.mockWatchReturned)) {
            TestWsSleep(50)
            waited += 50
        }
        let frameId = exchange.safeString(frame, "id", None)
        if (let Some(fid) <- frameId) {
            var waitedSent: Int64 = 0
            while (!TestWsRequestWasSent(exchange, url, fid) && waitedSent < 5000) {
                TestWsSleep(50)
                waitedSent += 50
            }
        }
        var actual: Any = frame
        if (let Some(binaryFrame) <- exchange.safeString(frame, "binary", None)) {
            actual = exchange.base16ToBinary(binaryFrame)
        }
        client.setMockRouteActive(true)
        try {
            exchange.routeMessage(client, actual)
        } finally {
            client.setMockRouteActive(false)
        }
        var settled: Int64 = 0
        while (TestWsPendingFutures(exchange, url) && settled < 500) {
            TestWsSleep(20)
            settled += 20
        }
    }
    TestWsSleep(50)
    if (sequential) {
        var waitedDone: Int64 = 0
        while (!client.wsTestCompleted && waitedDone < 30000) {
            TestWsRejectPendingFutures(exchange, url)
            TestWsSleep(50)
            waitedDone += 50
        }
    }
    TestWsRejectPendingFutures(exchange, url)
}

func TestJsonRoundtripValue(value: Any): Any {
    try {
        JsonParse(JsonStringifyWithNull(value))
    } catch (e: Exception) {
        value
    }
}

func TestAssertWsSentMessages(exchange: Exchange, url: String, data: Dict): Unit {
    let expected = exchange.safeList(data, "sentMessages", None)
    if (expected.isNone()) { return }
    let expectedList = expected.getOrThrow()
    let rawSkip = exchange.safeList(data, "sentSkipKeys", ArrayList<Any>())
    let sentSkipKeys = ArrayList<String>()
    for (item in rawSkip) {
        if (let Some(s) <- (item as String)) {
            sentSkipKeys.add(s)
        }
    }
    let client = exchange.client(url)
    let sentMessages = client.mockSentMessages
    let sentLength = sentMessages.size
    let expectedLength = expectedList.size
    TestAssert(sentLength == expectedLength, "sent ws messages count mismatch: sent ${sentLength.toString()}, expected ${expectedLength.toString()}", AnyList(expectedList), AnyList(sentMessages), None)
    for (i in 0..expectedLength) {
        TestAssertStaticResponseOutput(exchange, sentSkipKeys, TestJsonRoundtripValue(sentMessages[i]), expectedList[i])
    }
}

func TestWsInjectMessagesSafe(exchange: Exchange, url: String, messages: ArrayList<Any>, sequential: Bool): Unit {
    let client = exchange.client(url)
    try {
        TestWsInjectMessages(exchange, url, messages, sequential)
    } catch (e: Exception) {
        client.mockError = e
        client.wsTestCompleted = true
        client.mockWatchReturned = true
        // Surface the handler's real exception to a blocked watch() instead of the generic
        // "not resolved" error, so a crashing handler is distinguishable from a hash mismatch.
        let keys = ArrayList<String>()
        for (key in client.futures.keys()) { keys.add(key) }
        for (key in keys) {
            client.reject(e, key)
        }
        throw e
    }
}

func TestRunWsEntry(harness: TestHarness, method: String, data: Dict, skipKeys: ArrayList<String>): Unit {
    let exchange = harness.asExchange()
    let urlOpt = exchange.safeString(data, "url", None)
    if (urlOpt.isNone()) {
        throw ExchangeError("static ws fixture entry missing url")
    }
    let url = urlOpt.getOrThrow()
    TestWsSetupMockTransport(exchange, url)
    let client = exchange.client(url)
    let messages = exchange.safeList(data, "messages", ArrayList<Any>())
    let inputArgs = exchange.safeList(data, "input", ArrayList<Any>())
    let hasHttpResponse = !IsNull(SafeValue(data, "httpResponse"))
    if (hasHttpResponse) {
        exchange.enableFetchMock = true
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = SafeValue(data, "httpResponse")
    }
    let expectedResults = exchange.safeList(data, "parsedResponses", None)
    var failure: ?Exception = None
    var result: Any = NULL
    try {
        if (let Some(results) <- expectedResults) {
            let injector = spawn { TestWsInjectMessagesSafe(exchange, url, messages, true) }
            try {
                for (i in 0..results.size) {
                    if (!IsNull(client.mockError)) { throw ExchangeError(AnyToStr(client.mockError)) }
                    // A multi-hash handler resolves futures one by one; wait until the previous
                    // frame handler finished so the next watch cannot capture a sibling resolve.
                    var routeWaited: Int64 = 0
                    while (client.isMockRouteActive() && routeWaited < 2000) {
                        TestWsSleep(5)
                        routeWaited += 5
                    }
                    let resultItem = harness.invoke(method, inputArgs)
                    TestAssertStaticResponseOutput(exchange, skipKeys, TestJsonRoundtripValue(resultItem), results[i])
                }
            } catch (e: Exception) {
                failure = Some(e)
            }
            client.wsTestCompleted = true
            try {
                injector.get()
            } catch (e: Exception) {
                if (failure.isNone()) { failure = Some(e) }
            }
        } else {
            let injector = spawn { TestWsInjectMessagesSafe(exchange, url, messages, false) }
            try {
                if (!IsNull(client.mockError)) { throw ExchangeError(AnyToStr(client.mockError)) }
                result = harness.invoke(method, inputArgs)
                client.mockWatchReturned = true
            } catch (e: Exception) {
                client.mockWatchReturned = true
                failure = Some(e)
            }
            try {
                injector.get()
            } catch (e: Exception) {
                if (failure.isNone()) { failure = Some(e) }
            }
            if (failure.isNone()) {
                TestAssertStaticResponseOutput(exchange, skipKeys, TestJsonRoundtripValue(result), SafeValue(data, "parsedResponse"))
            }
        }
    } finally {
        exchange.enableFetchMock = false
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
    if (let Some(err) <- failure) { throw err }
    TestAssertWsSentMessages(exchange, url, data)
}

func TestRunStaticWsFixture(exchangeId: String, testName: ?String, root: String): Int64 {
    let fixturePath = "${root}/ts/src/test/static/ws/${exchangeId}.json"
    let textOpt = TestReadTextMaybe(fixturePath)
    if (textOpt.isNone()) {
        println("[TEST_WARNING] tests not found: ${fixturePath}")
        return 0
    }
    let exchangeData = AsDict(JsonParse(textOpt.getOrThrow()))
    var methods = Dict()
    if (let Some(m) <- (exchangeData.jsGet("methods") as Dict)) { methods = m }
    let methodNames = methods.keys()
    var totalEntries: Int64 = 0
    for (method in methodNames) {
        var entries = ArrayList<Any>()
        if (let Some(list) <- (methods.jsGet(method) as ArrayList<Any>)) { entries = list }
        totalEntries += entries.size
    }
    if (testName.isSome()) {
        totalEntries = 1
    }
    var failures: Int64 = 0
    for (method in methodNames) {
        var entries = ArrayList<Any>()
        if (let Some(list) <- (methods.jsGet(method) as ArrayList<Any>)) { entries = list }
        for (i in 0..entries.size) {
            var data = Dict()
            if (let Some(d) <- (entries[i] as Dict)) { data = d }
            let exchangeProbe = TestCreateOfflineHarness(root, exchangeId)
            let probeExchange = exchangeProbe.asExchange()
            let description = probeExchange.safeString(data, "description", None)
            if (let Some(wanted) <- testName) {
                let have = if (let Some(d) <- description) { d } else { "" }
                if (have != wanted) {
                    try { probeExchange.close() } catch (_: Exception) { }
                    continue
                }
            }
            let disabled = probeExchange.safeBool(data, "disabled", false)
            let disabledString = probeExchange.safeString(data, "disabled", "")
            let disabledCj = probeExchange.safeBool(data, "disabledCJ", false) || probeExchange.safeBool(data, "disabledCangjie", false)
            if (disabled || disabledString.size > 0 || disabledCj) {
                try { probeExchange.close() } catch (_: Exception) { }
                continue
            }
            let exchange = probeExchange
            TestApplyAuth(exchange, exchangeData, false)
            TestApplyAuth(exchange, data, false)
            let globalOptions = exchange.safeDict(exchangeData, "options", Dict())
            if (globalOptions.keys().size > 0) {
                exchange.extendExchangeOptions(globalOptions)
            }
            let entryOptions = exchange.safeDict(data, "options", Dict())
            if (entryOptions.keys().size > 0) {
                exchange.extendExchangeOptions(entryOptions)
            }
            let skipKeys = TestEffectiveSkipKeys(exchange, exchangeData, data)
            try {
                TestRunWsEntry(exchangeProbe, method, data, skipKeys)
            } catch (e: Exception) {
                failures += 1
                let desc = if (let Some(d) <- description) { d } else { "" }
                println("[TEST_FAILURE][CANGJIE][STATIC_WS][${exchange.id}][${method}][${desc}] ${e.toString()}")
            } finally {
                try { exchange.close() } catch (_: Exception) { }
            }
        }
    }
    if (failures > 0) {
        return 1
    }
    let shown = if (testName.isSome()) { Int64(1) } else { totalEntries }
    println("[INFO][CANGJIE][TEST_SUCCESS] ${shown.toString()} static ws tests passed.")
    0
}

func TestExchangeDisabledForCangjie(exchange: Exchange, exchangeData: Dict): Bool {
    if (exchange.safeBool(exchangeData, "disabledCJ", false) || exchange.safeBool(exchangeData, "disabledCangjie", false)) {
        return true
    }
    let disabledGo = exchange.safeBool(exchangeData, "disabledGO", false)
    let disabledCs = exchange.safeBool(exchangeData, "disabledCS", false)
    let disabledJava = exchange.safeBool(exchangeData, "disabledJava", false)
    let disabledRs = exchange.safeBool(exchangeData, "disabledRS", false)
    let disabledPy = exchange.safeBool(exchangeData, "disabledPy", false)
    let disabledPhp = exchange.safeBool(exchangeData, "disabledPHP", false)
    if (!(disabledGo && disabledCs && disabledJava)) {
        return false
    }
    disabledRs || (disabledPy && disabledPhp)
}

func TestRunStaticFixture(kind: String, exchangeId: String, testName: ?String, root: String): Int64 {
    let fixturePath = "${root}/ts/src/test/static/${kind}/${exchangeId}.json"
    let textOpt = TestReadTextMaybe(fixturePath)
    if (textOpt.isNone()) {
        println("[TEST_WARNING] tests not found: ${fixturePath}")
        return 0
    }
    let exchangeData = AsDict(JsonParse(textOpt.getOrThrow()))
    let harness = TestCreateOfflineHarness(root, exchangeId)
    let exchange = harness.asExchange()
    if (TestExchangeDisabledForCangjie(exchange, exchangeData)) {
        println("[INFO][CANGJIE][TEST_WARNING] ${exchangeId} static ${kind} fixtures skipped: disabled in the other backends")
        return 0
    }
    TestApplyAuth(exchange, exchangeData, kind == "request")
    let globalOptions = exchange.safeDict(exchangeData, "options", Dict())
    if (globalOptions.keys().size > 0) {
        exchange.extendExchangeOptions(globalOptions)
    }
    let methods = exchange.safeDict(exchangeData, "methods", Dict())
    let outputType = exchange.safeString(exchangeData, "outputType", "urlencoded")
    let methodNames = methods.keys()
    var totalEntries: Int64 = 0
    for (method in methodNames) {
        let entries = exchange.safeList(methods, method, ArrayList<Any>())
        totalEntries += entries.size
    }
    if (testName.isSome()) {
        totalEntries = 1
    }
    var failures: Int64 = 0
    var executed: Int64 = 0
    for (method in methodNames) {
        let entries = exchange.safeList(methods, method, ArrayList<Any>())
        for (i in 0..entries.size) {
            let result = exchange.safeDict(entries, i, Dict())
            let description = exchange.safeString(result, "description", None)
            if (let Some(wanted) <- testName) {
                let have = if (let Some(d) <- description) { d } else { "" }
                if (have != wanted) { continue }
            }
            let disabled = exchange.safeBool(result, "disabled", false)
            if (disabled) { continue }
            let disabledString = exchange.safeString(result, "disabled", "")
            if (disabledString.size > 0) { continue }
            let disabledCj = exchange.safeBool(result, "disabledCJ", false) || exchange.safeBool(result, "disabledCangjie", false)
            if (disabledCj) { continue }
            let oldOptions = Dict(exchange.options)
            let entryOptions = exchange.safeDict(result, "options", Dict())
            if (entryOptions.keys().size > 0) {
                let merged = exchange.deepExtend(ArrayList<Any>([oldOptions, entryOptions]))
                exchange.options = Dict(merged)
            }
            let skipKeys = TestEffectiveSkipKeys(exchange, exchangeData, result)
            executed += 1
            try {
                if (kind == "request") {
                    TestRunRequestEntry(harness, method, result, outputType, skipKeys)
                } else {
                    TestRunResponseEntry(harness, method, skipKeys, result)
                }
            } catch (e: Exception) {
                failures += 1
                let tag = if (kind == "request") { "STATIC_REQUEST" } else { "STATIC_RESPONSE" }
                let desc = if (let Some(d) <- description) { d } else { "" }
                println("[TEST_FAILURE][CANGJIE][${tag}][${exchange.id}][${method}][${desc}] ${e.toString()}")
            } finally {
                exchange.options = oldOptions
            }
        }
    }
    exchange.close()
    if (failures > 0) {
        return 1
    }
    let shown = if (testName.isSome()) { Int64(1) } else { totalEntries }
    let kindTag = if (kind == "request") { "request" } else { "response" }
    println("[INFO][CANGJIE][TEST_SUCCESS] ${shown.toString()} static ${kindTag} tests passed.")
    0
}

// ---------------------------------------------------------------------------
// Unified-method validators (ports of ts/src/test/Exchange/base/test.*.ts)
// ---------------------------------------------------------------------------

func TestRequire(condition: Bool, message: String): Unit {
    if (!condition) { throw ExchangeError(message) }
}

func TestHasMethod(exchange: Exchange, method: String): Bool {
    let value = SafeValue(exchange.has, method)
    if (let Some(b) <- (value as Bool)) { return b }
    false
}

func TestRequireNumeric(d: Dict, field: String, allowZero: Bool, label: String): Unit {
    let raw = d.jsGet(field)
    if (IsNull(raw)) { return }
    let value = Num(raw)
    if (value.isNaN() || value.isInf()) {
        throw ExchangeError("${label}: field '${field}' is not numeric: ${AnyToStr(raw)}")
    }
    if (allowZero) {
        TestRequire(value >= 0.0, "${label}: field '${field}' should be >= 0, got ${value.toString()}")
    } else {
        TestRequire(value > 0.0, "${label}: field '${field}' should be > 0, got ${value.toString()}")
    }
}

func TestCheckLoadedMarkets(exchange: Exchange): Unit {
    if (exchange.markets.isNone()) {
        throw ExchangeError("loadMarkets did not populate markets")
    }
    let markets = exchange.markets.getOrThrow()
    TestRequire(markets.keys().size > 0, "loadMarkets returned an empty markets dict")
    TestRequire(exchange.symbols.size > 0, "loadMarkets populated no symbols")
}

func TestCheckTickerStructure(exchange: Exchange, method: String, tickerAny: Any, symbol: String): Unit {
    if (let Some(d) <- (tickerAny as Dict)) {
        TestRequire(d.keys().size > 0, "${method}: returned an empty ticker")
        let gotSymbol = exchange.safeString(d, "symbol", None)
        if (let Some(sym) <- gotSymbol) {
            TestRequire(sym == symbol, "${method}: symbol mismatch, expected ${symbol}, got ${sym}")
        } else {
            throw ExchangeError("${method}: ticker has no symbol")
        }
        if (let Some(ts) <- exchange.safeInteger(d, "timestamp", None)) {
            TestRequire(ts > 0, "${method}: timestamp should be > 0, got ${ts.toString()}")
            TestRequire(ts <= exchange.milliseconds() + 60000, "${method}: timestamp is in the future")
        }
        let positiveFields = ArrayList<String>()
        positiveFields.add("open")
        positiveFields.add("high")
        positiveFields.add("low")
        positiveFields.add("close")
        positiveFields.add("last")
        positiveFields.add("bid")
        positiveFields.add("ask")
        for (field in positiveFields) {
            TestRequireNumeric(d, field, false, method)
        }
        let nonNegativeFields = ArrayList<String>()
        nonNegativeFields.add("average")
        nonNegativeFields.add("vwap")
        nonNegativeFields.add("baseVolume")
        nonNegativeFields.add("quoteVolume")
        nonNegativeFields.add("bidVolume")
        nonNegativeFields.add("askVolume")
        for (field in nonNegativeFields) {
            TestRequireNumeric(d, field, true, method)
        }
        let last = exchange.safeString(d, "last", None)
        let close = exchange.safeString(d, "close", None)
        if (last.isSome() && close.isSome()) {
            TestRequire(Precise.stringEq(last, close), "${method}: last != close (${AnyToStr(OptToAny(last))} vs ${AnyToStr(OptToAny(close))})")
        }
        let bid = exchange.safeString(d, "bid", None)
        let ask = exchange.safeString(d, "ask", None)
        if (bid.isSome() && ask.isSome()) {
            TestRequire(Precise.stringLte(bid, ask), "${method}: bid (${AnyToStr(OptToAny(bid))}) > ask (${AnyToStr(OptToAny(ask))})")
        }
    } else {
        throw ExchangeError("${method}: expected a ticker dict, got ${TypeOf(tickerAny)}")
    }
}

func TestCheckTickersStructure(exchange: Exchange, method: String, resultAny: Any, symbol: String): Unit {
    if (let Some(tickers) <- (resultAny as Dict)) {
        let keys = tickers.keys()
        TestRequire(keys.size > 0, "${method}: returned no tickers")
        var checked = 0
        for (key in keys) {
            if (let Some(ticker) <- (tickers.jsGet(key) as Dict)) {
                var tickerSymbol = key
                if (let Some(sym) <- exchange.safeString(ticker, "symbol", None)) {
                    tickerSymbol = sym
                }
                TestCheckTickerStructure(exchange, method, ticker, tickerSymbol)
                checked += 1
            } else {
                throw ExchangeError("${method}: ticker '${key}' is not a dict")
            }
        }
        TestRequire(checked > 0, "${method}: no tickers checked")
        let symbolPresent = tickers.contains(symbol)
        TestRequire(symbolPresent, "${method}: requested symbol ${symbol} missing from response")
    } else {
        throw ExchangeError("${method}: expected a tickers dict, got ${TypeOf(resultAny)}")
    }
}

func TestCheckOrderBookSide(rows: ArrayList<Any>, side: String, label: String): Unit {
    var previous: ?Float64 = None
    for (i in 0..rows.size) {
        if (let Some(row) <- TestAsArrayListValue(rows[i])) {
            TestRequire(row.size >= 2, "${label}: ${side} row ${i.toString()} has fewer than 2 columns")
            let price = Num(row[0])
            let amount = Num(row[1])
            TestRequire(!price.isNaN() && !price.isInf() && price > 0.0, "${label}: ${side} row ${i.toString()} has invalid price")
            TestRequire(!amount.isNaN() && !amount.isInf() && amount > 0.0, "${label}: ${side} row ${i.toString()} has invalid amount")
            if (let Some(prev) <- previous) {
                if (side == "bids") {
                    TestRequire(price < prev, "${label}: bids not strictly descending at row ${i.toString()}")
                } else {
                    TestRequire(price > prev, "${label}: asks not strictly ascending at row ${i.toString()}")
                }
            }
            previous = Some(price)
        } else {
            throw ExchangeError("${label}: ${side} row ${i.toString()} is not an array")
        }
    }
}

func TestCheckOrderBookStructure(exchange: Exchange, method: String, resultAny: Any, symbol: String): Unit {
    if (let Some(d) <- (resultAny as Dict)) {
        let gotSymbol = exchange.safeString(d, "symbol", None)
        if (let Some(sym) <- gotSymbol) {
            TestRequire(sym == symbol, "${method}: symbol mismatch, expected ${symbol}, got ${sym}")
        } else {
            throw ExchangeError("${method}: order book has no symbol")
        }
        if (let Some(ts) <- exchange.safeInteger(d, "timestamp", None)) {
            TestRequire(ts > 0, "${method}: timestamp should be > 0")
            TestRequire(ts <= exchange.milliseconds() + 60000, "${method}: timestamp is in the future")
        }
        let bidsOpt = TestAsArrayListValue(d.jsGet("bids"))
        let asksOpt = TestAsArrayListValue(d.jsGet("asks"))
        if (bidsOpt.isNone()) { throw ExchangeError("${method}: bids is not an array") }
        if (asksOpt.isNone()) { throw ExchangeError("${method}: asks is not an array") }
        let bids = bidsOpt.getOrThrow()
        let asks = asksOpt.getOrThrow()
        TestRequire(bids.size > 0 || asks.size > 0, "${method}: both bids and asks are empty")
        TestCheckOrderBookSide(bids, "bids", method)
        TestCheckOrderBookSide(asks, "asks", method)
        if (bids.size > 0 && asks.size > 0) {
            let bestBidOpt = TestAsArrayListValue(bids[0])
            let bestAskOpt = TestAsArrayListValue(asks[0])
            if (bestBidOpt.isSome() && bestAskOpt.isSome()) {
                let bestBid = bestBidOpt.getOrThrow()
                let bestAsk = bestAskOpt.getOrThrow()
                if (bestBid.size > 0 && bestAsk.size > 0) {
                    let bidPrice = Num(bestBid[0])
                    let askPrice = Num(bestAsk[0])
                    TestRequire(bidPrice < askPrice, "${method}: best bid ${bidPrice.toString()} >= best ask ${askPrice.toString()}")
                }
            }
        }
    } else {
        throw ExchangeError("${method}: expected an order book dict, got ${TypeOf(resultAny)}")
    }
}

func TestCheckTradesStructure(exchange: Exchange, method: String, resultAny: Any, symbol: String, limit: ?Int64): Unit {
    let listOpt = TestAsArrayListValue(resultAny)
    if (listOpt.isNone()) {
        throw ExchangeError("${method}: expected an array of trades, got ${TypeOf(resultAny)}")
    }
    let trades = listOpt.getOrThrow()
    TestRequire(trades.size > 0, "${method}: returned no trades")
    if (let Some(l) <- limit) {
        TestRequire(trades.size <= l, "${method}: returned ${trades.size.toString()} trades, more than limit ${l.toString()}")
    }
    var lastTimestamp: ?Int64 = None
    for (i in 0..trades.size) {
        if (let Some(trade) <- (trades[i] as Dict)) {
            let price = Num(SafeValue(trade, "price"))
            let amount = Num(SafeValue(trade, "amount"))
            TestRequire(!price.isNaN() && !price.isInf() && price > 0.0, "${method}: trade ${i.toString()} has invalid price")
            TestRequire(!amount.isNaN() && !amount.isInf() && amount > 0.0, "${method}: trade ${i.toString()} has invalid amount")
            if (let Some(ts) <- exchange.safeInteger(trade, "timestamp", None)) {
                TestRequire(ts > 0, "${method}: trade ${i.toString()} timestamp should be > 0")
                if (let Some(prev) <- lastTimestamp) {
                    TestRequire(ts >= prev, "${method}: trades are not sorted by timestamp at index ${i.toString()}")
                }
                lastTimestamp = Some(ts)
            }
            if (let Some(side) <- exchange.safeString(trade, "side", None)) {
                TestRequire(side == "buy" || side == "sell", "${method}: trade ${i.toString()} has invalid side '${side}'")
            }
            if (let Some(tradeSymbol) <- exchange.safeString(trade, "symbol", None)) {
                TestRequire(tradeSymbol == symbol, "${method}: trade ${i.toString()} symbol '${tradeSymbol}' != ${symbol}")
            }
        } else {
            throw ExchangeError("${method}: trade ${i.toString()} is not a dict")
        }
    }
}

func TestCheckOHLCVStructure(exchange: Exchange, method: String, resultAny: Any, symbol: String, timeframe: String, since: ?Int64, limit: ?Int64): Unit {
    let listOpt = TestAsArrayListValue(resultAny)
    if (listOpt.isNone()) {
        throw ExchangeError("${method}: expected an array of OHLCV rows, got ${TypeOf(resultAny)}")
    }
    let rows = listOpt.getOrThrow()
    TestRequire(rows.size > 0, "${method}: returned no OHLCV rows")
    if (let Some(l) <- limit) {
        TestRequire(rows.size <= l, "${method}: returned ${rows.size.toString()} bars, more than limit ${l.toString()}")
    }
    let durationMs = exchange.parseTimeframe(Some(timeframe)) * 1000
    let now = exchange.milliseconds()
    var lastTimestamp: ?Int64 = None
    for (i in 0..rows.size) {
        let rowOpt = TestAsArrayListValue(rows[i])
        if (rowOpt.isNone()) {
            throw ExchangeError("${method}: OHLCV row ${i.toString()} is not an array")
        }
        let row = rowOpt.getOrThrow()
        TestRequire(row.size >= 6, "${method}: OHLCV row ${i.toString()} has fewer than 6 columns")
        let tsFloat = Num(row[0])
        let open = Num(row[1])
        let high = Num(row[2])
        let low = Num(row[3])
        let close = Num(row[4])
        let volume = Num(row[5])
        TestRequire(!tsFloat.isNaN() && !tsFloat.isInf() && tsFloat > 0.0, "${method}: OHLCV row ${i.toString()} timestamp invalid")
        let ts = ToInt(tsFloat)
        TestRequire(!open.isNaN() && open > 0.0, "${method}: OHLCV row ${i.toString()} open invalid")
        TestRequire(!high.isNaN() && high > 0.0, "${method}: OHLCV row ${i.toString()} high invalid")
        TestRequire(!low.isNaN() && low > 0.0, "${method}: OHLCV row ${i.toString()} low invalid")
        TestRequire(!close.isNaN() && close > 0.0, "${method}: OHLCV row ${i.toString()} close invalid")
        TestRequire(!volume.isNaN() && volume >= 0.0, "${method}: OHLCV row ${i.toString()} volume invalid")
        TestRequire(high >= low, "${method}: OHLCV row ${i.toString()} high < low")
        if (let Some(prev) <- lastTimestamp) {
            let diff = ts - prev
            TestRequire(diff > 0, "${method}: OHLCV timestamps not strictly ascending at row ${i.toString()}")
            if (durationMs > 0) {
                let rounded = exchange.isRoundNumber(Float64(diff) / Float64(durationMs))
                TestRequire(rounded, "${method}: OHLCV timestamp step ${diff.toString()} is not a multiple of ${timeframe} (${durationMs.toString()} ms)")
            }
        } else if (let Some(s) <- since) {
            TestRequire(ts >= s, "${method}: earliest bar ${ts.toString()} is before requested since ${s.toString()}")
        }
        lastTimestamp = Some(ts)
        if (i == rows.size - 1) {
            TestRequire(ts <= now + 60000, "${method}: latest bar is in the future")
            if (let Some(s) <- since) {
                if (let Some(l) <- limit) {
                    let maxExpected = s + l * durationMs
                    TestRequire(ts <= maxExpected, "${method}: latest bar exceeds since + limit * duration")
                }
            }
        }
    }
}

func TestCheckCurrenciesStructure(exchange: Exchange, method: String, resultAny: Any): Unit {
    if (let Some(currencies) <- (resultAny as Dict)) {
        let keys = currencies.keys()
        TestRequire(keys.size > 0, "${method}: returned no currencies")
        for (key in keys) {
            if (let Some(currency) <- (currencies.jsGet(key) as Dict)) {
                if (let Some(code) <- exchange.safeString(currency, "code", None)) {
                    TestRequire(code == key, "${method}: currency '${key}' has mismatched code '${code}'")
                } else {
                    throw ExchangeError("${method}: currency '${key}' has no code")
                }
                TestRequire(!IsNull(currency.jsGet("id")), "${method}: currency '${key}' has no id")
            } else {
                throw ExchangeError("${method}: currency '${key}' is not a dict")
            }
        }
    } else {
        throw ExchangeError("${method}: expected a currencies dict, got ${TypeOf(resultAny)}")
    }
}

func TestCheckStatusStructure(exchange: Exchange, method: String, resultAny: Any): Unit {
    if (let Some(d) <- (resultAny as Dict)) {
        TestRequire(d.keys().size > 0, "${method}: returned an empty status object")
        if (let Some(status) <- exchange.safeString(d, "status", None)) {
            TestRequire(status == "ok" || status == "error" || status == "shutdown" || status == "maintenance" || status == "post" || status == "pre", "${method}: unexpected status '${status}'")
        }
    } else {
        throw ExchangeError("${method}: expected a status dict, got ${TypeOf(resultAny)}")
    }
}

func TestCheckTimeStructure(exchange: Exchange, method: String, resultAny: Any): Unit {
    let value = Num(resultAny)
    TestRequire(!value.isNaN() && !value.isInf(), "${method}: returned non-numeric time")
    TestRequire(value > 1000000000000.0, "${method}: timestamp is not in milliseconds")
    TestRequire(value <= Float64(exchange.milliseconds() + 60000), "${method}: server time is in the future")
}

// ---------------------------------------------------------------------------
// Unified-method public tests (live; mirrors tests.ts runPublicTests subset)
// ---------------------------------------------------------------------------

func TestCallLive(harness: TestHarness, method: String, args: ArrayList<Any>): Any {
    var attempt = 0
    while (attempt < 3) {
        try {
            return harness.invoke(method, args)
        } catch (e: NotSupported) {
            throw e
        } catch (e: Exception) {
            if (attempt >= 2) { throw e }
            TimeSleepMs(1000 * Int64(attempt + 1))
        }
        attempt += 1
    }
    throw ExchangeError("unreachable")
}

func TestValidateLiveResult(exchange: Exchange, method: String, result: Any, symbol: String, timeframe: String, since: ?Int64, limit: ?Int64): Unit {
    if (method == "loadMarkets" || method == "fetchMarkets") {
        TestCheckLoadedMarkets(exchange)
    } else if (method == "fetchCurrencies") {
        TestCheckCurrenciesStructure(exchange, method, result)
    } else if (method == "fetchTicker") {
        TestCheckTickerStructure(exchange, method, result, symbol)
    } else if (method == "fetchTickers") {
        TestCheckTickersStructure(exchange, method, result, symbol)
    } else if (method == "fetchOrderBook") {
        TestCheckOrderBookStructure(exchange, method, result, symbol)
    } else if (method == "fetchTrades") {
        TestCheckTradesStructure(exchange, method, result, symbol, limit)
    } else if (method == "fetchOHLCV") {
        TestCheckOHLCVStructure(exchange, method, result, symbol, timeframe, since, limit)
    } else if (method == "fetchStatus") {
        TestCheckStatusStructure(exchange, method, result)
    } else if (method == "fetchTime") {
        TestCheckTimeStructure(exchange, method, result)
    }
}

func TestRunLiveMethod(harness: TestHarness, method: String, args: ArrayList<Any>, symbol: String, timeframe: String, since: ?Int64, limit: ?Int64): Int64 {
    let exchange = harness.asExchange()
    if (method != "loadMarkets" && !TestHasMethod(exchange, method)) {
        println("[INFO] TESTING  ${exchange.id} ${method}")
        println("[INFO] TESTING DONE ${exchange.id} ${method} (has.${method} is not true)")
        return 0
    }
    println("[INFO] TESTING  ${exchange.id} ${method}")
    let started = exchange.milliseconds()
    try {
        let result = TestCallLive(harness, method, args)
        TestValidateLiveResult(exchange, method, result, symbol, timeframe, since, limit)
        let elapsed = exchange.milliseconds() - started
        println("[INFO] TESTING DONE ${exchange.id} ${method} (${elapsed.toString()} ms)")
        0
    } catch (e: NotSupported) {
        println("[INFO] TESTING DONE ${exchange.id} ${method} (not supported: ${e.toString()})")
        0
    } catch (e: Exception) {
        if (e.toString().jsIndexOf("NotSupported") >= 0) {
            println("[INFO] TESTING DONE ${exchange.id} ${method} (not supported: ${e.toString()})")
            0
        } else {
            println("[INFO] TESTING FAILED ${exchange.id} ${method}: ${e.toString()}")
            println("[TEST_FAILURE][CANGJIE][UNIFIED][${exchange.id}][${method}] ${e.toString()}")
            1
        }
    }
}

func TestPickSymbol(exchange: Exchange, symbolOverride: ?String): ?String {
    if (let Some(s) <- symbolOverride) {
        if (s.size > 0) { return Some(s) }
    }
    if (exchange.markets.isNone()) { return None }
    let markets = exchange.markets.getOrThrow()
    let candidates = ArrayList<String>()
    let preferred = ArrayList<String>()
    preferred.add("BTC/USDT")
    preferred.add("BTC/USD")
    preferred.add("BTC/USDC")
    preferred.add("ETH/USDT")
    preferred.add("ETH/USD")
    for (sym in preferred) { candidates.add(sym) }
    for (sym in exchange.symbols) { candidates.add(sym) }
    var pass = 0
    while (pass < 3) {
        for (sym in candidates) {
            if (!markets.contains(sym)) { continue }
            if (let Some(market) <- (markets.jsGet(sym) as Dict)) {
                var isActive = true
                if (let Some(b) <- (market.jsGet("active") as Bool)) {
                    isActive = b
                }
                if (pass < 2) {
                    if (!isActive) { continue }
                }
                if (pass == 0) {
                    var isSpot = true
                    if (let Some(mtype) <- (market.jsGet("type") as String)) {
                        isSpot = (mtype == "spot")
                    }
                    if (!isSpot) { continue }
                }
                return Some(sym)
            }
        }
        pass += 1
    }
    None
}

func TestRunUnifiedTests(exchangeId: String, symbolOverride: ?String, root: String): Int64 {
    println("[INFO:MAIN] Running Cangjie unified-method public tests for ${exchangeId}")
    let config = Dict([
        ("enableRateLimit", false),
        ("rateLimit", Int64(1)),
        ("timeout", Int64(30000))
    ])
    let harness = TestHarness(config)
    let exchange = harness.asExchange()
    exchange.ensureDescribed()
    var failures: Int64 = 0
    println("[INFO] TESTING  ${exchange.id} loadMarkets")
    let loadStarted = exchange.milliseconds()
    try {
        TestCallLive(harness, "loadMarkets", ArrayList<Any>())
        TestCheckLoadedMarkets(exchange)
        println("[INFO] TESTING DONE ${exchange.id} loadMarkets (${(exchange.milliseconds() - loadStarted).toString()} ms)")
        println("[INFO:MAIN] Exchange loaded ${exchange.symbols.size.toString()} symbols")
    } catch (e: Exception) {
        failures += 1
        println("[INFO] TESTING FAILED ${exchange.id} loadMarkets: ${e.toString()}")
        println("[TEST_FAILURE][CANGJIE][UNIFIED][${exchange.id}][loadMarkets] ${e.toString()}")
        try { exchange.close() } catch (_: Exception) { }
        return 1
    }
    let symbolOpt = TestPickSymbol(exchange, symbolOverride)
    if (symbolOpt.isNone()) {
        println("[TEST_FAILURE][CANGJIE][UNIFIED][${exchange.id}][symbol] no active market symbol found")
        try { exchange.close() } catch (_: Exception) { }
        return 1
    }
    let symbol = symbolOpt.getOrThrow()
    println("[INFO:MAIN] Testing public unified methods on ${symbol}")
    var f = TestRunLiveMethod(harness, "fetchCurrencies", ArrayList<Any>(), symbol, "", None, None)
    failures += f
    let tickerArgs = ArrayList<Any>()
    tickerArgs.add(symbol)
    f = TestRunLiveMethod(harness, "fetchTicker", tickerArgs, symbol, "", None, None)
    failures += f
    let tickersList = ArrayList<Any>()
    tickersList.add(symbol)
    let tickersArgs = ArrayList<Any>()
    tickersArgs.add(tickersList)
    f = TestRunLiveMethod(harness, "fetchTickers", tickersArgs, symbol, "", None, None)
    failures += f
    let orderBookArgs = ArrayList<Any>()
    orderBookArgs.add(symbol)
    f = TestRunLiveMethod(harness, "fetchOrderBook", orderBookArgs, symbol, "", None, None)
    failures += f
    let tradeLimit: Int64 = 100
    let tradesArgs = ArrayList<Any>()
    tradesArgs.add(symbol)
    tradesArgs.add(NULL)
    tradesArgs.add(tradeLimit)
    f = TestRunLiveMethod(harness, "fetchTrades", tradesArgs, symbol, "", None, Some(tradeLimit))
    failures += f
    var timeframe = ""
    if (let Some(timeframes) <- exchange.timeframes) {
        if (timeframes.contains("1m")) {
            timeframe = "1m"
        } else {
            let timeframeKeys = timeframes.keys()
            if (timeframeKeys.size > 0) { timeframe = timeframeKeys[0] }
        }
    }
    if (timeframe.size == 0) {
        println("[INFO] TESTING  ${exchange.id} fetchOHLCV")
        failures += 1
        println("[INFO] TESTING FAILED ${exchange.id} fetchOHLCV: timeframes is empty")
        println("[TEST_FAILURE][CANGJIE][UNIFIED][${exchange.id}][fetchOHLCV] exchange.timeframes is empty")
    } else {
        let ohlcvLimit: Int64 = 50
        let ohlcvArgs = ArrayList<Any>()
        ohlcvArgs.add(symbol)
        ohlcvArgs.add(timeframe)
        ohlcvArgs.add(NULL)
        ohlcvArgs.add(ohlcvLimit)
        f = TestRunLiveMethod(harness, "fetchOHLCV", ohlcvArgs, symbol, timeframe, None, Some(ohlcvLimit))
        failures += f
    }
    f = TestRunLiveMethod(harness, "fetchStatus", ArrayList<Any>(), symbol, "", None, None)
    failures += f
    f = TestRunLiveMethod(harness, "fetchTime", ArrayList<Any>(), symbol, "", None, None)
    failures += f
    try { exchange.close() } catch (_: Exception) { }
    if (failures > 0) { return 1 }
    println("[INFO][CANGJIE][TEST_SUCCESS] unified-method public tests passed for ${exchangeId}.")
    0
}

// ---------------------------------------------------------------------------
// Broker-id tests (offline; subclass of tests.ts runBrokerIdTests)
// ---------------------------------------------------------------------------

func TestOptionsString(options: Dict, keys: ArrayList<String>, expected: String, label: String): Unit {
    var current: Any = options
    var missing = false
    for (key in keys) {
        if (let Some(d) <- (current as Dict)) {
            current = d.jsGet(key)
        } else {
            missing = true
            break
        }
    }
    let path = keys.jsJoin(".")
    if (missing) {
        TestRequire(false, "${label}: options.${path} is missing")
    } else if (let Some(value) <- (current as String)) {
        TestRequire(value == expected, "${label}: options.${path} is '${value}', expected '${expected}'")
    } else {
        TestRequire(false, "${label}: options.${path} is missing or not a string")
    }
}

func TestOptionBrokerId(exchange: Exchange, expected: String, label: String): Unit {
    TestOptionsString(exchange.options, ArrayList<String>(["brokerId"]), expected, label)
}

func TestOptionsMatchesDescribe(exchange: Exchange, keys: ArrayList<String>, label: String): Unit {
    var expected: Any = exchange.describe()
    if (let Some(root) <- (expected as Dict)) { expected = root.jsGet("options") } else { expected = NULL }
    var actual: Any = exchange.options
    var missing = false
    for (key in keys) {
        if (let Some(d) <- (expected as Dict)) { expected = d.jsGet(key) } else { missing = true; break }
    }
    for (key in keys) {
        if (let Some(d) <- (actual as Dict)) { actual = d.jsGet(key) } else { missing = true; break }
    }
    let path = keys.jsJoin(".")
    if (missing) {
        TestRequire(false, "${label}: options.${path} or describe.${path} is missing")
        return
    }
    let expectedText: ?String = if (let Some(s) <- (expected as String)) { Some(s) } else { None }
    let actualText: ?String = if (let Some(s) <- (actual as String)) { Some(s) } else { None }
    if (let Some(exp) <- expectedText) {
        TestRequire(exp.size > 0, "${label}: describe.${path} is empty")
        if (let Some(act) <- actualText) {
            TestRequire(act == exp, "${label}: options.${path} does not match describe.${path}")
        } else {
            TestRequire(false, "${label}: options.${path} is missing")
        }
    } else {
        TestRequire(false, "${label}: describe.${path} is missing")
    }
}

func TestInvokeAndCapture(harness: TestHarness, method: String, args: ArrayList<Any>): ArrayList<Any> {
    let exchange = harness.asExchange()
    exchange.last_request_url = None
    exchange.last_request_body = None
    exchange.last_request_headers = None
    exchange.enableFetchMock = true
    exchange.fetchMockByUrl = None
    exchange.fetchMockResponse = NULL
    var errorText: ?String = None
    var wasNotSupported = false
    try {
        harness.invoke(method, args)
    } catch (e: NotSupported) {
        wasNotSupported = true
        errorText = Some(e.toString())
    } catch (e: Exception) {
        errorText = Some(e.toString())
        if (e.toString().jsIndexOf("NotSupported") >= 0) {
            wasNotSupported = true
        }
    } finally {
        exchange.enableFetchMock = false
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
    let out = ArrayList<Any>()
    out.add(OptToAny(exchange.last_request_body))
    out.add(OptToAny(exchange.last_request_headers))
    out.add(OptToAny(exchange.last_request_url))
    out.add(OptToAny(errorText))
    out.add(wasNotSupported)
    out
}

func TestOrderArgs(symbol: String, typeStr: String, side: String, amount: Float64, price: ?Float64, params: Dict): ArrayList<Any> {
    let args = ArrayList<Any>()
    args.add(symbol)
    args.add(typeStr)
    args.add(side)
    args.add(amount)
    args.add(OptToAny(price))
    args.add(params)
    args
}

func TestCaptureOrder(harness: TestHarness, symbol: String, typeStr: String, side: String, amount: Float64, price: ?Float64, params: Dict): ArrayList<Any> {
    TestInvokeAndCapture(harness, "createOrder", TestOrderArgs(symbol, typeStr, side, amount, price, params))
}

func TestParseBodyAny(rawBody: Any): Any {
    if (IsNull(rawBody)) { return Dict() }
    if (let Some(text) <- (rawBody as String)) {
        let trimmed = text.trim()
        if (trimmed.startsWith("{") || trimmed.startsWith("[")) {
            try {
                return JsonParse(trimmed)
            } catch (_: Exception) { }
        }
        return TestUrlencodedToDict(Some(trimmed))
    }
    rawBody
}

func TestParseBodyDict(rawBody: Any): Dict {
    let parsed = TestParseBodyAny(rawBody)
    if (let Some(d) <- (parsed as Dict)) { return d }
    if (let Some(list) <- TestAsArrayListValue(parsed)) {
        if (list.size > 0) {
            if (let Some(d) <- (list[0] as Dict)) { return d }
        }
    }
    Dict()
}

func TestParseBodyList(rawBody: Any): ArrayList<Any> {
    let listOpt = TestAsArrayListValue(TestParseBodyAny(rawBody))
    if (let Some(list) <- listOpt) { return list }
    ArrayList<Any>()
}

func TestQueryDict(urlAny: Any): Dict {
    if (let Some(url) <- (urlAny as String)) {
        let queryAt = url.jsIndexOf("?")
        if (queryAt >= 0) {
            return TestUrlencodedToDict(Some(url[queryAt + 1..url.size]))
        }
    }
    Dict()
}

func TestCapturedHeaders(captured: ArrayList<Any>): Dict {
    if (captured.size > 1) {
        if (let Some(d) <- (captured[1] as Dict)) { return d }
    }
    Dict()
}

func TestRequireHeader(captured: ArrayList<Any>, key: String, expected: String, label: String): Unit {
    let headers = TestCapturedHeaders(captured)
    if (let Some(value) <- (headers.jsGet(key) as String)) {
        TestRequire(value == expected, "${label}: header '${key}' is '${value}', expected '${expected}'")
    } else {
        TestRequire(false, "${label}: header '${key}' is missing (headers=${TestJsonDebug(headers)})")
    }
}

func TestDictString(d: Dict, key: String): ?String {
    if (let Some(value) <- (d.jsGet(key) as String)) { return Some(value) }
    None
}

func TestRequireFieldEquals(rawBody: Any, field: String, expected: String, label: String): Unit {
    let request = TestParseBodyDict(rawBody)
    if (let Some(value) <- TestDictString(request, field)) {
        TestRequire(value == expected, "${label}: '${field}' is '${value}', expected '${expected}'")
    } else {
        TestRequire(false, "${label}: '${field}' is missing (body=${TestJsonDebug(request)})")
    }
}

func TestRequirePrefix(value: ?String, prefix: String, label: String): Unit {
    if (let Some(text) <- value) {
        TestRequire(text.startsWith(prefix), "${label}: '${text}' does not start with '${prefix}'")
    } else {
        TestRequire(false, "${label}: value is missing")
    }
}

func TestRequireFieldPrefix(rawBody: Any, field: String, prefix: String, label: String): Unit {
    let request = TestParseBodyDict(rawBody)
    TestRequirePrefix(TestDictString(request, field), prefix, label)
}

func TestRepeatText(part: String, count: Int64): String {
    var out = ""
    for (i in 0..count) {
        out = out + part
    }
    out
}

func TestDummyHex64(): String {
    TestRepeatText("01", 32)
}

func TestDummyHexAddress(): String {
    "0x" + TestRepeatText("01", 32)
}

func TestDummyPrivateKeyHex(): String {
    TestRepeatText("01", 32)
}

func TestDummyPrivateKeyPrefixed(): String {
    "0x" + TestDummyPrivateKeyHex()
}

func TestDummyAddress(): String {
    "0x" + TestRepeatText("01", 20)
}

func TestOptionsBool(options: Dict, key: String, expected: Bool, label: String): Unit {
    let raw = options.jsGet(key)
    if (let Some(value) <- (raw as Bool)) {
        TestRequire(value == expected, "${label}: options.${key} is ${value.toString()}, expected ${expected.toString()}")
    } else {
        TestRequire(false, "${label}: options.${key} is missing or not a bool")
    }
}

func TestOneArg(value: Any): ArrayList<Any> {
    let out = ArrayList<Any>()
    out.add(value)
    out
}

func TestCaptureCreateOrders(harness: TestHarness, orders: ArrayList<Any>): ArrayList<Any> {
    let args = ArrayList<Any>()
    args.add(orders)
    args.add(Dict())
    TestInvokeAndCapture(harness, "createOrders", args)
}

func TestRowDict(value: Any): Dict {
    if (let Some(d) <- (value as Dict)) { return d }
    if (let Some(text) <- (value as String)) {
        try {
            let parsed = JsonParse(text)
            if (let Some(d) <- (parsed as Dict)) { return d }
        } catch (_: Exception) { }
    }
    Dict()
}

func TestBatchOrdersRows(rawBody: Any): ArrayList<Any> {
    let request = TestParseBodyDict(rawBody)
    let raw = request.jsGet("batchOrders")
    if (let Some(list) <- TestAsArrayListValue(raw)) { return list }
    ArrayList<Any>()
}

func TestIdBit2me(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    TestOptionBrokerId(exchange, "CCXT", "bit2me")
    let args = ArrayList<Any>()
    args.add("BTC/USDC")
    args.add("limit")
    args.add("buy")
    args.add(0.0001)
    args.add(36000.0)
    let captured = TestInvokeAndCapture(harness, "createOrder", args)
    let request = TestParseBodyDict(captured[0])
    TestRequirePrefix(exchange.safeString(request, "clientOrderId", None), "CCXT-", "bit2me clientOrderId")
    let customArgs = ArrayList<Any>()
    customArgs.add("BTC/USDC")
    customArgs.add("limit")
    customArgs.add("buy")
    customArgs.add(0.0001)
    customArgs.add(36000.0)
    customArgs.add(Dict([("clientOrderId", "my-order")]))
    let capturedCustom = TestInvokeAndCapture(harness, "createOrder", customArgs)
    let requestCustom = TestParseBodyDict(capturedCustom[0])
    let customId = exchange.safeString(requestCustom, "clientOrderId", None)
    if (let Some(cid) <- customId) {
        TestRequire(cid == "my-order", "bit2me custom clientOrderId should be preserved, got '${cid}'")
    } else {
        TestRequire(false, "bit2me custom clientOrderId is missing")
    }
}

func TestIdCoinbase(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionBrokerId(exchange, "ccxt", "coinbase")
    let args = ArrayList<Any>()
    args.add("BTC/USDC")
    args.add("limit")
    args.add("buy")
    args.add(1.0)
    args.add(20000.0)
    let captured = TestInvokeAndCapture(harness, "createOrder", args)
    let request = TestParseBodyDict(captured[0])
    TestRequirePrefix(exchange.safeString(request, "client_order_id", None), "ccxt", "coinbase client_order_id")
}

func TestIdBybit(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionBrokerId(exchange, "CCXT", "bybit")
    let args = ArrayList<Any>()
    args.add("BTC/USDT")
    args.add("limit")
    args.add("buy")
    args.add(1.0)
    args.add(20000.0)
    let captured = TestInvokeAndCapture(harness, "createOrder", args)
    if (let Some(headers) <- (captured[1] as Dict)) {
        let referer = exchange.safeString(headers, "Referer", None)
        if (let Some(value) <- referer) {
            TestRequire(value == "CCXT", "bybit Referer header is '${value}', expected 'CCXT'")
        } else {
            TestRequire(false, "bybit Referer header is missing")
        }
    } else {
        TestRequire(false, "bybit request headers are missing")
    }
}

func TestIdCryptocom(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    let args = ArrayList<Any>()
    args.add("BTC/USDT")
    args.add("limit")
    args.add("buy")
    args.add(1.0)
    args.add(20000.0)
    let captured = TestInvokeAndCapture(harness, "createOrder", args)
    let request = TestParseBodyDict(captured[0])
    let requestParams = exchange.safeDict(request, "params", Dict())
    let brokerId = exchange.safeString(requestParams, "broker_id", None)
    if (let Some(value) <- brokerId) {
        TestRequire(value == "CCXT", "cryptocom broker_id is '${value}', expected 'CCXT'")
    } else {
        TestRequire(false, "cryptocom params.broker_id is missing")
    }
}

func TestIdBinanceImplicit(harness: TestHarness, method: String, params: Dict, field: String, prefix: String, label: String): Unit {
    let captured = TestInvokeAndCapture(harness, method, TestOneArg(params))
    TestRequireFieldPrefix(captured[0], field, prefix, label)
}

func TestIdBinanceImplicitBatch(harness: TestHarness, method: String, params: Dict, field: String, prefix: String, label: String): Unit {
    let captured = TestInvokeAndCapture(harness, method, TestOneArg(params))
    let rows = TestBatchOrdersRows(captured[0])
    TestRequire(rows.size > 0, "${label}: no batchOrders rows captured (body=${TestJsonDebug(captured[0])})")
    let first = TestRowDict(rows[0])
    TestRequirePrefix(TestDictString(first, field), prefix, label)
}

func TestIdBinance(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let spotId = "x-TKT5PX2F"
    let swapId = "x-cvBPrNm9"
    let inverseSwapId = "x-xcKtGhcu"
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(spot[0], "newClientOrderId", spotId, "binance spot clientOrderId")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swap[0], "newClientOrderId", swapId, "binance swap clientOrderId")
    let inverseSwap = TestCaptureOrder(harness, "BTC/USD:BTC", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(inverseSwap[0], "newClientOrderId", inverseSwapId, "binance inverse swap clientOrderId")
    exchange.extendExchangeOptions(Dict([("defaultType", "swap")]))
    let swapNoSubType = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swapNoSubType[0], "newClientOrderId", swapId, "binance defaultType swap without subType")
    exchange.extendExchangeOptions(Dict([("defaultSubType", "linear")]))
    let swapLinear = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swapLinear[0], "newClientOrderId", swapId, "binance defaultType swap linear")
    exchange.extendExchangeOptions(Dict([("defaultSubType", "inverse")]))
    let swapInverse = TestCaptureOrder(harness, "BTC/USD", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swapInverse[0], "newClientOrderId", inverseSwapId, "binance defaultType swap inverse")
    exchange.extendExchangeOptions(Dict([("defaultType", "spot")]))
    exchange.extendExchangeOptions(Dict([("defaultSubType", "linear")]))
    let swapAlgo = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 0.002, Some(102000.0), Dict([("triggerPrice", 101000.0)]))
    TestRequireFieldPrefix(swapAlgo[0], "clientAlgoId", swapId, "binance swap conditional clientAlgoId")
    let inverseAlgo = TestCaptureOrder(harness, "BTC/USD:BTC", "limit", "buy", 1.0, Some(20000.0), Dict([("triggerPrice", 21000.0)]))
    TestRequireFieldPrefix(inverseAlgo[0], "clientAlgoId", inverseSwapId, "binance inverse swap conditional clientAlgoId")
    let batchOrders = ArrayList<Any>()
    batchOrders.add(Dict([("symbol", "BTC/USDT:USDT"), ("type", "limit"), ("side", "sell"), ("amount", 1.0), ("price", 100000.0)]))
    batchOrders.add(Dict([("symbol", "BTC/USDT:USDT"), ("type", "market"), ("side", "buy"), ("amount", 1.0)]))
    let batchCaptured = TestCaptureCreateOrders(harness, batchOrders)
    let batchRows = TestBatchOrdersRows(batchCaptured[0])
    TestRequire(batchRows.size == 2, "binance createOrders expected 2 batchOrders rows, got ${batchRows.size.toString()} (body=${TestJsonDebug(batchCaptured[0])})")
    for (i in 0..batchRows.size) {
        let row = TestRowDict(batchRows[i])
        TestRequirePrefix(TestDictString(row, "newClientOrderId"), swapId, "binance createOrders row ${i.toString()} clientOrderId")
    }
    let linearConditional = ArrayList<Any>()
    linearConditional.add(Dict([("symbol", "BTC/USDT:USDT"), ("type", "limit"), ("side", "buy"), ("amount", 1.0), ("price", 20000.0), ("params", Dict([("triggerPrice", 21000.0)]))]))
    let linearConditionalCaptured = TestCaptureCreateOrders(harness, linearConditional)
    let linearConditionalNotSupported = if (let Some(flag) <- (linearConditionalCaptured[4] as Bool)) { flag } else { false }
    TestRequire(linearConditionalNotSupported, "binance createOrders linear conditional order must throw NotSupported")
    let inverseConditional = ArrayList<Any>()
    inverseConditional.add(Dict([("symbol", "BTC/USD:BTC"), ("type", "limit"), ("side", "buy"), ("amount", 1.0), ("price", 20000.0), ("params", Dict([("triggerPrice", 21000.0)]))]))
    let inverseConditionalCaptured = TestCaptureCreateOrders(harness, inverseConditional)
    let inverseConditionalNotSupported = if (let Some(flag) <- (inverseConditionalCaptured[4] as Bool)) { flag } else { false }
    TestRequire(!inverseConditionalNotSupported, "binance createOrders inverse conditional order must not throw NotSupported")
    let inverseConditionalRows = TestBatchOrdersRows(inverseConditionalCaptured[0])
    TestRequire(inverseConditionalRows.size > 0, "binance createOrders inverse conditional order did not capture batchOrders")
    let inverseConditionalRow = TestRowDict(inverseConditionalRows[0])
    TestRequirePrefix(TestDictString(inverseConditionalRow, "newClientOrderId"), inverseSwapId, "binance createOrders inverse conditional clientOrderId")
    let linearFuture = TestCaptureOrder(harness, "ETH/USDT:USDT-261225", "limit", "buy", 1.0, Some(2000.0), Dict())
    TestRequireFieldPrefix(linearFuture[0], "newClientOrderId", swapId, "binance linear future clientOrderId")
    let inverseFuture = TestCaptureOrder(harness, "ETH/USD:ETH-261225", "limit", "buy", 1.0, Some(2000.0), Dict())
    TestRequireFieldPrefix(inverseFuture[0], "newClientOrderId", inverseSwapId, "binance inverse future clientOrderId")
    let optionOrder = TestCaptureOrder(harness, "ETH/USDT:USDT-231229-800-C", "limit", "buy", 1.0, Some(100.0), Dict())
    TestRequireFieldPrefix(optionOrder[0], "clientOrderId", inverseSwapId, "binance option clientOrderId")
    TestIdBinanceImplicit(harness, "dapiPrivatePostOrder", Dict([("symbol", "ETHUSD_PERP"), ("side", "SELL"), ("type", "LIMIT"), ("quantity", "1"), ("price", "4100"), ("timeInForce", "GTC")]), "newClientOrderId", inverseSwapId, "binance implicit dapi order clientOrderId")
    let dapiBatch = ArrayList<Any>()
    dapiBatch.add(Dict([("symbol", "ETHUSD_PERP"), ("side", "SELL"), ("type", "LIMIT"), ("quantity", "1"), ("price", "4100"), ("timeInForce", "GTC")]))
    TestIdBinanceImplicitBatch(harness, "dapiPrivatePostBatchOrders", Dict([("batchOrders", dapiBatch)]), "newClientOrderId", inverseSwapId, "binance implicit dapi batch clientOrderId")
    TestIdBinanceImplicit(harness, "fapiPrivatePostAlgoOrder", Dict([("symbol", "ETHUSDT"), ("side", "SELL"), ("type", "STOP"), ("algoType", "CONDITIONAL"), ("quantity", "1"), ("price", "4100"), ("triggerPrice", "4200"), ("timeInForce", "GTC")]), "clientAlgoId", swapId, "binance implicit fapi algo clientAlgoId")
    TestIdBinanceImplicit(harness, "papiPostUmOrder", Dict([("symbol", "ETHUSDT"), ("side", "SELL"), ("type", "LIMIT"), ("quantity", "1"), ("price", "4100"), ("timeInForce", "GTC")]), "newClientOrderId", swapId, "binance implicit papi um order clientOrderId")
    TestIdBinanceImplicit(harness, "papiPostCmOrder", Dict([("symbol", "ETHUSD_PERP"), ("side", "SELL"), ("type", "LIMIT"), ("quantity", "1"), ("price", "4100"), ("timeInForce", "GTC")]), "newClientOrderId", inverseSwapId, "binance implicit papi cm order clientOrderId")
    TestIdBinanceImplicit(harness, "papiPostMarginOrder", Dict([("symbol", "BTCUSDT"), ("side", "BUY"), ("type", "LIMIT"), ("quantity", "0.001"), ("price", "20000"), ("timeInForce", "GTC")]), "newClientOrderId", spotId, "binance implicit papi margin order clientOrderId")
    TestIdBinanceImplicit(harness, "sapiPostMarginOrder", Dict([("symbol", "BTCUSDT"), ("side", "BUY"), ("type", "LIMIT"), ("quantity", "0.001"), ("price", "20000"), ("timeInForce", "GTC")]), "newClientOrderId", spotId, "binance implicit sapi margin order clientOrderId")
    TestIdBinanceImplicit(harness, "papiPostUmAlgoOrder", Dict([("symbol", "ETHUSDT"), ("side", "SELL"), ("algoType", "CONDITIONAL"), ("type", "STOP"), ("quantity", "1"), ("price", "4100"), ("triggerPrice", "4200"), ("timeInForce", "GTC")]), "clientAlgoId", swapId, "binance implicit papi um algo clientAlgoId")
    TestIdBinanceImplicit(harness, "papiPostCmConditionalOrder", Dict([("symbol", "ETHUSD_PERP"), ("side", "SELL"), ("strategyType", "STOP"), ("quantity", "1"), ("price", "4100"), ("stopPrice", "4200"), ("timeInForce", "GTC")]), "newClientStrategyId", inverseSwapId, "binance implicit papi cm conditional newClientStrategyId")
    TestIdBinanceImplicit(harness, "papiPostUmConditionalOrder", Dict([("symbol", "ETHUSDT"), ("side", "SELL"), ("strategyType", "STOP"), ("quantity", "1"), ("price", "4100"), ("stopPrice", "4200"), ("timeInForce", "GTC")]), "newClientStrategyId", swapId, "binance implicit papi um conditional newClientStrategyId")
    TestIdBinanceImplicit(harness, "eapiPrivatePostOrder", Dict([("symbol", "ETH-231229-800-C"), ("side", "BUY"), ("type", "LIMIT"), ("quantity", "1"), ("price", "100")]), "clientOrderId", inverseSwapId, "binance implicit eapi order clientOrderId")
    let eapiBatch = ArrayList<Any>()
    eapiBatch.add(Dict([("symbol", "ETH-231229-800-C"), ("side", "BUY"), ("type", "LIMIT"), ("quantity", "1"), ("price", "100")]))
    TestIdBinanceImplicitBatch(harness, "eapiPrivatePostBatchOrders", Dict([("batchOrders", eapiBatch)]), "clientOrderId", inverseSwapId, "binance implicit eapi batch clientOrderId")
    TestIdBinanceImplicit(harness, "sapiPostEquityOrderPlace", Dict([("symbol", "AAPLUSDC"), ("side", "BUY"), ("orderType", "LIMIT"), ("quantity", "1"), ("price", "100"), ("timeInForce", "GTC")]), "clientOrderId", spotId, "binance implicit equity order clientOrderId")
    TestIdBinanceImplicit(harness, "privatePostOrderListOco", Dict([("symbol", "BTCUSDT"), ("side", "SELL"), ("quantity", "0.001"), ("abovePrice", "110000"), ("aboveType", "LIMIT_MAKER"), ("belowType", "STOP_LOSS"), ("belowStopPrice", "95000")]), "listClientOrderId", spotId, "binance implicit oco listClientOrderId")
    let ocoCaptured = TestInvokeAndCapture(harness, "privatePostOrderListOco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("side", "SELL"), ("quantity", "0.001"), ("abovePrice", "110000"), ("aboveType", "LIMIT_MAKER"), ("belowType", "STOP_LOSS"), ("belowStopPrice", "95000")])))
    let ocoRequest = TestParseBodyDict(ocoCaptured[0])
    TestRequirePrefix(TestDictString(ocoRequest, "aboveClientOrderId"), spotId, "binance implicit oco aboveClientOrderId")
    TestRequirePrefix(TestDictString(ocoRequest, "belowClientOrderId"), spotId, "binance implicit oco belowClientOrderId")
    let otocoCaptured = TestInvokeAndCapture(harness, "privatePostOrderListOtoco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("workingType", "LIMIT"), ("workingSide", "BUY"), ("workingPrice", "100000"), ("workingQuantity", "0.001"), ("pendingSide", "SELL"), ("pendingQuantity", "0.001"), ("pendingAboveType", "LIMIT_MAKER"), ("pendingAbovePrice", "110000"), ("pendingBelowType", "STOP_LOSS"), ("pendingBelowStopPrice", "95000")])))
    let otocoRequest = TestParseBodyDict(otocoCaptured[0])
    TestRequirePrefix(TestDictString(otocoRequest, "workingClientOrderId"), spotId, "binance implicit otoco workingClientOrderId")
    TestRequirePrefix(TestDictString(otocoRequest, "pendingAboveClientOrderId"), spotId, "binance implicit otoco pendingAboveClientOrderId")
    TestRequirePrefix(TestDictString(otocoRequest, "pendingBelowClientOrderId"), spotId, "binance implicit otoco pendingBelowClientOrderId")
    let sapiOco = TestInvokeAndCapture(harness, "sapiPostMarginOrderOco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("side", "SELL"), ("quantity", "0.001"), ("price", "110000"), ("stopPrice", "95000")])))
    let sapiOcoRequest = TestParseBodyDict(sapiOco[0])
    TestRequirePrefix(TestDictString(sapiOcoRequest, "limitClientOrderId"), spotId, "binance implicit sapi margin oco limitClientOrderId")
    TestRequirePrefix(TestDictString(sapiOcoRequest, "stopClientOrderId"), spotId, "binance implicit sapi margin oco stopClientOrderId")
    let papiOco = TestInvokeAndCapture(harness, "papiPostMarginOrderOco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("side", "SELL"), ("quantity", "0.001"), ("price", "110000"), ("stopPrice", "95000")])))
    let papiOcoRequest = TestParseBodyDict(papiOco[0])
    TestRequirePrefix(TestDictString(papiOcoRequest, "listClientOrderId"), spotId, "binance implicit papi margin oco listClientOrderId")
    TestRequirePrefix(TestDictString(papiOcoRequest, "limitClientOrderId"), spotId, "binance implicit papi margin oco limitClientOrderId")
    TestRequirePrefix(TestDictString(papiOcoRequest, "stopClientOrderId"), spotId, "binance implicit papi margin oco stopClientOrderId")
    let legacyOco = TestInvokeAndCapture(harness, "privatePostOrderOco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("side", "SELL"), ("quantity", "0.001"), ("price", "110000"), ("stopPrice", "95000")])))
    let legacyOcoRequest = TestParseBodyDict(legacyOco[0])
    TestRequirePrefix(TestDictString(legacyOcoRequest, "listClientOrderId"), spotId, "binance implicit legacy oco listClientOrderId")
    TestRequirePrefix(TestDictString(legacyOcoRequest, "limitClientOrderId"), spotId, "binance implicit legacy oco limitClientOrderId")
    TestRequirePrefix(TestDictString(legacyOcoRequest, "stopClientOrderId"), spotId, "binance implicit legacy oco stopClientOrderId")
    let otoParams = Dict([("symbol", "BTCUSDT"), ("workingType", "LIMIT"), ("workingSide", "BUY"), ("workingPrice", "100000"), ("workingQuantity", "0.001"), ("pendingType", "MARKET"), ("pendingSide", "SELL"), ("pendingQuantity", "0.001")])
    let oto = TestInvokeAndCapture(harness, "privatePostOrderListOto", TestOneArg(otoParams))
    let otoRequest = TestParseBodyDict(oto[0])
    TestRequirePrefix(TestDictString(otoRequest, "listClientOrderId"), spotId, "binance implicit oto listClientOrderId")
    TestRequirePrefix(TestDictString(otoRequest, "workingClientOrderId"), spotId, "binance implicit oto workingClientOrderId")
    TestRequirePrefix(TestDictString(otoRequest, "pendingClientOrderId"), spotId, "binance implicit oto pendingClientOrderId")
    let opo = TestInvokeAndCapture(harness, "privatePostOrderListOpo", TestOneArg(otoParams))
    let opoRequest = TestParseBodyDict(opo[0])
    TestRequirePrefix(TestDictString(opoRequest, "listClientOrderId"), spotId, "binance implicit opo listClientOrderId")
    TestRequirePrefix(TestDictString(opoRequest, "workingClientOrderId"), spotId, "binance implicit opo workingClientOrderId")
    TestRequirePrefix(TestDictString(opoRequest, "pendingClientOrderId"), spotId, "binance implicit opo pendingClientOrderId")
    let opoco = TestInvokeAndCapture(harness, "privatePostOrderListOpoco", TestOneArg(Dict([("symbol", "BTCUSDT"), ("workingType", "LIMIT"), ("workingSide", "BUY"), ("workingPrice", "100000"), ("workingQuantity", "0.001"), ("pendingSide", "SELL"), ("pendingQuantity", "0.001"), ("pendingAboveType", "LIMIT_MAKER"), ("pendingAbovePrice", "110000"), ("pendingBelowType", "STOP_LOSS"), ("pendingBelowStopPrice", "95000")])))
    let opocoRequest = TestParseBodyDict(opoco[0])
    TestRequirePrefix(TestDictString(opocoRequest, "listClientOrderId"), spotId, "binance implicit opoco listClientOrderId")
    TestRequirePrefix(TestDictString(opocoRequest, "workingClientOrderId"), spotId, "binance implicit opoco workingClientOrderId")
    TestRequirePrefix(TestDictString(opocoRequest, "pendingAboveClientOrderId"), spotId, "binance implicit opoco pendingAboveClientOrderId")
    TestRequirePrefix(TestDictString(opocoRequest, "pendingBelowClientOrderId"), spotId, "binance implicit opoco pendingBelowClientOrderId")
    TestIdBinanceImplicit(harness, "privatePostOrderCancelReplace", Dict([("symbol", "BTCUSDT"), ("side", "BUY"), ("type", "LIMIT"), ("quantity", "0.001"), ("price", "20000"), ("timeInForce", "GTC"), ("cancelReplaceMode", "STOP_ON_FAILURE"), ("cancelOrderId", "12345")]), "newClientOrderId", spotId, "binance implicit cancel-replace newClientOrderId")
}

func TestIdOkx(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let id = "6b9ad766b55dBCDE"
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    let spotList = TestParseBodyList(spot[0])
    TestRequire(spotList.size > 0, "okx spot createOrder returned no body rows (body=${TestJsonDebug(spot[0])})")
    let spotOrder = TestRowDict(spotList[0])
    TestRequirePrefix(TestDictString(spotOrder, "clOrdId"), id, "okx spot clOrdId")
    TestRequire(TestDictString(spotOrder, "tag") == Some(id), "okx spot tag is not '${id}'")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    let swapList = TestParseBodyList(swap[0])
    TestRequire(swapList.size > 0, "okx swap createOrder returned no body rows (body=${TestJsonDebug(swap[0])})")
    let swapOrder = TestRowDict(swapList[0])
    TestRequirePrefix(TestDictString(swapOrder, "clOrdId"), id, "okx swap clOrdId")
    TestRequire(TestDictString(swapOrder, "tag") == Some(id), "okx swap tag is not '${id}'")
}

func TestIdBithumb(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let current = TestCaptureOrder(harness, "BTC/KRW", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(current, "OPEN-API-PARTNER", "CCXT", "bithumb v2")
    let legacy = TestCaptureOrder(harness, "BTC/KRW", "limit", "buy", 1.0, Some(20000.0), Dict([("generation", Int64(1))]))
    TestRequireHeader(legacy, "OPEN-API-PARTNER", "CCXT", "bithumb legacy")
    let ticker = TestInvokeAndCapture(harness, "fetchTicker", TestOneArg("BTC/KRW"))
    TestRequireHeader(ticker, "OPEN-API-PARTNER", "CCXT", "bithumb public")
}

func TestIdExtended(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.privateKey = TestDummyPrivateKeyPrefixed()
    exchange.options.add("account", Dict([("l2Key", TestDummyPrivateKeyPrefixed()), ("l2Vault", "123456")]))
    TestOptionsBool(exchange.options, "builderFee", true, "extended")
    TestOptionsString(exchange.options, ArrayList<String>(["builderId"]), "257624", "extended")
    TestOptionsString(exchange.options, ArrayList<String>(["builderFeeRate"]), "0.0001", "extended")
    let defaultOrder = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    let defaultRequest = TestParseBodyDict(defaultOrder[0])
    TestRequire(TestDictString(defaultRequest, "builderId") == Some("257624"), "extended default builderId mismatch (body=${TestJsonDebug(defaultRequest)})")
    TestRequire(TestDictString(defaultRequest, "builderFee") == Some("0.0001"), "extended default builderFee mismatch")
    TestRequire(TestDictString(defaultRequest, "fee") == Some("0.0005"), "extended base fee mismatch")
    let overrideOrder = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict([("builderFeeRate", "0.0002")]))
    let overrideRequest = TestParseBodyDict(overrideOrder[0])
    TestRequire(TestDictString(overrideRequest, "builderFee") == Some("0.0002"), "extended builderFee param override mismatch")
    TestRequire(TestDictString(overrideRequest, "builderId") == Some("257624"), "extended builderId changed by builderFeeRate param")
    TestRequire(!overrideRequest.contains("builderFeeRate"), "extended builderFeeRate param leaked into request")
    exchange.setSandboxMode(true)
    let sandboxOrder = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    let sandboxRequest = TestParseBodyDict(sandboxOrder[0])
    TestRequire(!sandboxRequest.contains("builderId"), "extended sandbox attached builderId from options")
    let sandboxExplicit = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict([("builderId", "999"), ("builderFeeRate", "0.0003")]))
    let sandboxExplicitRequest = TestParseBodyDict(sandboxExplicit[0])
    TestRequire(TestDictString(sandboxExplicitRequest, "builderId") == Some("999"), "extended sandbox builderId param mismatch")
    TestRequire(TestDictString(sandboxExplicitRequest, "builderFee") == Some("0.0003"), "extended sandbox builderFee param mismatch")
}

func TestIdKucoin(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.options.add("uta", false)
    TestOptionsString(exchange.options, ArrayList<String>(["partner", "spot", "id"]), "ccxt", "kucoin")
    TestOptionsMatchesDescribe(exchange, ArrayList<String>(["partner", "spot", "key"]), "kucoin")
    TestOptionsString(exchange.options, ArrayList<String>(["partner", "future", "id"]), "ccxtfutures", "kucoin")
    TestOptionsMatchesDescribe(exchange, ArrayList<String>(["partner", "future", "key"]), "kucoin")
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(spot, "KC-API-PARTNER", "ccxt", "kucoin spot")
    let spotUta = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict([("uta", true)]))
    TestRequireHeader(spotUta, "KC-API-PARTNER", "ccxt", "kucoin spot uta")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(swap, "KC-API-PARTNER", "ccxtfutures", "kucoin swap")
    let swapUta = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict([("uta", true)]))
    TestRequireHeader(swapUta, "KC-API-PARTNER", "ccxtfutures", "kucoin swap uta")
}

func TestIdKucoinfutures(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionsString(exchange.options, ArrayList<String>(["partner", "future", "id"]), "ccxtfutures", "kucoinfutures")
    TestOptionsMatchesDescribe(exchange, ArrayList<String>(["partner", "future", "key"]), "kucoinfutures")
    exchange.options.add("uta", false)
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(swap, "KC-API-PARTNER", "ccxtfutures", "kucoinfutures swap")
    exchange.options.add("uta", true)
    let swapUta = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(swapUta, "KC-API-PARTNER", "ccxtfutures", "kucoinfutures swap uta")
}

func TestIdBitget(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionsString(exchange.options, ArrayList<String>(["broker"]), "p4sve", "bitget")
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "X-CHANNEL-API-CODE", "p4sve", "bitget")
}

func TestIdMexc(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionsString(exchange.options, ArrayList<String>(["broker"]), "CCXT", "mexc")
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "source", "CCXT", "mexc")
}

func TestIdHtx(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let id = "AA03022abc"
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(spot[0], "client-order-id", id, "htx spot client-order-id")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swap[0], "channel_code", id, "htx swap channel_code")
    let inverse = TestCaptureOrder(harness, "BTC/USD:BTC", "limit", "buy", 1.0, Some(20000.0), Dict([("offset", "open")]))
    TestRequireFieldPrefix(inverse[0], "channel_code", id, "htx inverse swap channel_code")
}

func TestIdWoo(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let id = "bc830de7-50f3-460b-9ee0-f430f83f9dad"
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(spot[0], "broker_id", id, "woo spot broker_id")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict([("stopPrice", 30000.0)]))
    TestRequireFieldPrefix(swap[0], "brokerId", id, "woo swap brokerId")
}

func TestIdBingx(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    TestOptionsString(exchange.options, ArrayList<String>(["broker"]), "CCXT", "bingx")
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "X-SOURCE-KEY", "CCXT", "bingx")
}

func TestIdPhemex(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(captured[0], "clOrdID", "CCXT123456", "phemex clOrdID")
}

func TestIdBlofin(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "LTC/USDT:USDT", "market", "buy", 1.0, None, Dict())
    TestRequireFieldPrefix(captured[0], "brokerId", "ec6dd3a7dd982d0b", "blofin brokerId")
}

func TestIdHyperliquid(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.options.add("approvedBuilderFee", true)
    let brokerId = "0x6530512a6c89c7cfcebc3ba7fcd9ada5f30827a6"
    let captured = TestCaptureOrder(harness, "SOL/USDC:USDC", "limit", "buy", 1.0, Some(100.0), Dict())
    let request = TestParseBodyDict(captured[0])
    let actionValue = request.jsGet("action")
    if (let Some(action) <- (actionValue as Dict)) {
        if (let Some(builder) <- (action.jsGet("builder") as Dict)) {
            TestRequire(AnyToStr(builder.jsGet("b")) == brokerId, "hyperliquid builder b mismatch: ${AnyToStr(builder.jsGet("b"))}")
        } else {
            TestRequire(false, "hyperliquid request action has no builder (body=${TestJsonDebug(request)})")
        }
    } else {
        TestRequire(false, "hyperliquid request has no action (body=${TestJsonDebug(request)})")
    }
}

func TestIdCoinbaseinternational(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.secret = TestDummyHex64()
    exchange.token = "token"
    let tokenExpires = exchange.milliseconds() + 100000
    exchange.options.add("v2TokenExpires", tokenExpires)
    exchange.options.add("portfolio", "random")
    TestOptionBrokerId(exchange, "ccxt", "coinbaseinternational")
    let captured = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    let query = TestQueryDict(captured[2])
    TestRequirePrefix(TestDictString(query, "label"), "ccxt-", "coinbaseinternational label")
}

func TestIdWoofipro(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    // Base58 of 32 zero bytes: 32 ones, a plausible 32-byte ed25519 seed without any secret literal.
    exchange.secret = TestRepeatText("1", 32)
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    let captured = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldEquals(captured[0], "order_tag", "CCXT", "woofipro order_tag")
}

func TestIdXt(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldEquals(spot[0], "media", "CCXT", "xt spot media")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldEquals(swap[0], "clientMedia", "CCXT", "xt swap clientMedia")
}

func TestIdParadex(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.walletAddress = TestDummyAddress()
    exchange.privateKey = TestDummyPrivateKeyHex()
    exchange.options.add("authToken", "token")
    exchange.options.add("systemConfig", Dict([
        ("starknet_gateway_url", "https://potc-testnet-sepolia.starknet.io"),
        ("starknet_fullnode_rpc_url", "https://pathfinder.api.testnet.paradex.trade/rpc/v0_7"),
        ("starknet_chain_id", "PRIVATE_SN_POTC_SEPOLIA"),
        ("block_explorer_url", "https://voyager.testnet.paradex.trade/"),
        ("paraclear_address", "0x286003f7c7bfc3f94e8f0af48b48302e7aee2fb13c23b141479ba00832ef2c6"),
        ("paraclear_decimals", Int64(8)),
        ("paraclear_account_proxy_hash", "0x3530cc4759d78042f1b543bf797f5f3d647cde0388c33734cf91b7f7b9314a9"),
        ("paraclear_account_hash", "0x41cb0280ebadaa75f996d8d92c6f265f6d040bb3ba442e5f86a554f1765244e"),
        ("oracle_address", "0x2c6a867917ef858d6b193a0ff9e62b46d0dc760366920d631715d58baeaca1f"),
        ("bridged_tokens", ArrayList<Any>([Dict([("name", "TEST USDC"), ("symbol", "USDC"), ("decimals", Int64(6)), ("l1_token_address", "0x29A873159D5e14AcBd63913D4A7E2df04570c666"), ("l1_bridge_address", "0x8586e05adc0C35aa11609023d4Ae6075Cb813b4C"), ("l2_token_address", "0x6f373b346561036d98ea10fb3e60d2f459c872b1933b50b21fe6ef4fda3b75e"), ("l2_bridge_address", "0x46e9237f5408b5f899e72125dd69bd55485a287aaf24663d3ebe00d237fc7ef")])])),
        ("l1_core_contract_address", "0x582CC5d9b509391232cd544cDF9da036e55833Af"),
        ("l1_operator_address", "0x11bACdFbBcd3Febe5e8CEAa75E0Ef6444d9B45FB"),
        ("l1_chain_id", "11155111"),
        ("liquidation_fee", "0.2")
    ]))
    TestOptionsString(exchange.options, ArrayList<String>(["broker"]), "CCXT", "paradex")
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    let captured = TestCaptureOrder(harness, "BTC/USD:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "PARADEX-PARTNER", "CCXT", "paradex")
}

func TestIdHashkey(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "INPUT-SOURCE", "10000700011", "hashkey")
}

func TestIdCryptomus(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "sell", 1.0, Some(20000.0), Dict())
    TestRequireFieldEquals(captured[0], "tag", "ccxt", "cryptomus tag")
}

func TestIdDerive(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let id = "0x0ad42b8e602c2d3d475ae52d678cf63d84ab2749"
    TestOptionsString(exchange.options, ArrayList<String>(["id"]), id, "derive")
    let wallet = TestDummyAddress()
    exchange.walletAddress = wallet
    exchange.privateKey = TestDummyPrivateKeyPrefixed()
    let params = Dict([("subaccount_id", Int64(1234)), ("max_fee", Int64(10)), ("deriveWalletAddress", wallet)])
    let captured = TestCaptureOrder(harness, "LBTC/USDC", "limit", "sell", 0.01, Some(3000.0), params)
    TestRequireFieldEquals(captured[0], "referral_code", id, "derive referral_code")
}

func TestIdModeTrade(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.secret = TestRepeatText("1", 32)
    try { harness.invoke("loadMarkets", ArrayList<Any>()) } catch (_: Exception) { }
    let captured = TestCaptureOrder(harness, "BTC/USDC:USDC", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldEquals(captured[0], "order_tag", "CCXTMODE", "modetrade order_tag")
}

func TestIdBackpack(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    exchange.apiKey = exchange.secret
    let captured = TestCaptureOrder(harness, "ETH/USDC", "limit", "buy", 1.0, Some(5000.0), Dict())
    TestRequireHeader(captured, "X-Broker-Id", "1400", "backpack")
}

func TestIdToobit(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "X-BB-API-PLATFORM", "177321641268789", "toobit")
}

func TestIdWeex(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let id = "b-WEEX111125"
    TestOptionsString(exchange.options, ArrayList<String>(["partner"]), id, "weex")
    let spot = TestCaptureOrder(harness, "BTC/USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(spot[0], "newClientOrderId", id, "weex spot newClientOrderId")
    let swap = TestCaptureOrder(harness, "BTC/USDT:USDT", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireFieldPrefix(swap[0], "newClientOrderId", id, "weex swap newClientOrderId")
}

func TestIdFoxbit(harness: TestHarness): Unit {
    let exchange = harness.asExchange()
    let captured = TestCaptureOrder(harness, "BTC/BRL", "limit", "buy", 1.0, Some(20000.0), Dict())
    TestRequireHeader(captured, "X-FB-CLIENT", "ccxt", "foxbit")
    TestRequireHeader(captured, "X-FB-CLIENT-VERSION", exchange.getCcxtVersion(), "foxbit")
}

func TestRunIdTests(exchangeId: String, root: String): Int64 {
    let harness = TestCreateOfflineHarness(root, exchangeId)
    let exchange = harness.asExchange()
    var failures: Int64 = 0
    try {
        if (exchangeId == "bit2me") {
            TestIdBit2me(harness)
        } else if (exchangeId == "binance") {
            TestIdBinance(harness)
        } else if (exchangeId == "okx") {
            TestIdOkx(harness)
        } else if (exchangeId == "coinbase") {
            TestIdCoinbase(harness)
        } else if (exchangeId == "bybit") {
            TestIdBybit(harness)
        } else if (exchangeId == "cryptocom") {
            TestIdCryptocom(harness)
        } else if (exchangeId == "bithumb") {
            TestIdBithumb(harness)
        } else if (exchangeId == "extended") {
            TestIdExtended(harness)
        } else if (exchangeId == "kucoin") {
            TestIdKucoin(harness)
        } else if (exchangeId == "kucoinfutures") {
            TestIdKucoinfutures(harness)
        } else if (exchangeId == "bitget") {
            TestIdBitget(harness)
        } else if (exchangeId == "mexc") {
            TestIdMexc(harness)
        } else if (exchangeId == "htx") {
            TestIdHtx(harness)
        } else if (exchangeId == "woo") {
            TestIdWoo(harness)
        } else if (exchangeId == "bingx") {
            TestIdBingx(harness)
        } else if (exchangeId == "phemex") {
            TestIdPhemex(harness)
        } else if (exchangeId == "blofin") {
            TestIdBlofin(harness)
        } else if (exchangeId == "hyperliquid") {
            TestIdHyperliquid(harness)
        } else if (exchangeId == "coinbaseinternational") {
            TestIdCoinbaseinternational(harness)
        } else if (exchangeId == "woofipro") {
            TestIdWoofipro(harness)
        } else if (exchangeId == "xt") {
            TestIdXt(harness)
        } else if (exchangeId == "paradex") {
            TestIdParadex(harness)
        } else if (exchangeId == "hashkey") {
            TestIdHashkey(harness)
        } else if (exchangeId == "cryptomus") {
            TestIdCryptomus(harness)
        } else if (exchangeId == "derive") {
            TestIdDerive(harness)
        } else if (exchangeId == "modetrade") {
            TestIdModeTrade(harness)
        } else if (exchangeId == "backpack") {
            TestIdBackpack(harness)
        } else if (exchangeId == "toobit") {
            TestIdToobit(harness)
        } else if (exchangeId == "weex") {
            TestIdWeex(harness)
        } else if (exchangeId == "foxbit") {
            TestIdFoxbit(harness)
        } else {
            println("[TEST_WARNING][CANGJIE] brokerId tests are not implemented for ${exchangeId}")
            try { exchange.close() } catch (_: Exception) { }
            return 0
        }
    } catch (e: Exception) {
        failures += 1
        println("[TEST_FAILURE][CANGJIE][ID][${exchangeId}] ${e.toString()}")
    }
    try { exchange.close() } catch (_: Exception) { }
    if (failures > 0) { return 1 }
    println("[INFO][CANGJIE][TEST_SUCCESS] brokerId tests passed for ${exchangeId}.")
    0
}

main(args: Array<String>): Int64 {
    var requestMode = false
    var responseMode = false
    var idMode = false
    var wsMode = false
    var wsTestsMode = false
    var exchangeId = ""
    var testName: ?String = None
    for (arg in args) {
        if (arg == "--request" || arg == "--requestTests") {
            requestMode = true
        } else if (arg == "--response" || arg == "--responseTests") {
            responseMode = true
        } else if (arg == "--idTests" || arg == "--idTest") {
            idMode = true
        } else if (arg == "--wsTests" || arg == "--wsTest") {
            wsTestsMode = true
        } else if (arg == "--ws") {
            wsMode = true
        } else if (arg.startsWith("--")) {
            continue
        } else if (exchangeId.size == 0) {
            exchangeId = arg
        } else if (testName.isNone()) {
            testName = Some(arg)
        }
    }
    if (exchangeId.size == 0) {
        println("[TEST_FAILURE][CANGJIE] test runner requires an exchange id (run-tests passes it after the exchange argument)")
        return 2
    }
    if (wsMode && !wsTestsMode) {
        println("[TEST_FAILURE][CANGJIE] ${exchangeId}: live WebSocket watch* tests are not wired for Cangjie yet")
        return 1
    }
    var root = "."
    if (let Some(envRoot) <- getVariable("CCXT_ROOT")) {
        if (envRoot.size > 0) { root = envRoot }
    }
    if (idMode) {
        return TestRunIdTests(exchangeId, root)
    }
    if (wsTestsMode) {
        return TestRunStaticWsFixture(exchangeId, testName, root)
    }
    if (!requestMode && !responseMode) {
        return TestRunUnifiedTests(exchangeId, testName, root)
    }
    var failed: Int64 = 0
    if (requestMode) {
        failed += TestRunStaticFixture("request", exchangeId, testName, root)
    }
    if (responseMode) {
        failed += TestRunStaticFixture("response", exchangeId, testName, root)
    }
    if (failed > 0) { return 1 }
    0
}