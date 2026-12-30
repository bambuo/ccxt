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
    throw ExchangeError("expected string fixture arg at index ${index.toString()}, got ${TypeOf(value)}")
}

func TestArgOptStr(args: ArrayList<Any>, index: Int64): ?String {
    if (index >= args.size) { return None }
    let value = args[index]
    if (IsNull(value)) { return None }
    if (let Some(s) <- (value as String)) { return Some(s) }
    throw ExchangeError("expected string/null fixture arg at index ${index.toString()}, got ${TypeOf(value)}")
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

func TestArgOptFloat(args: ArrayList<Any>, index: Int64): ?Float64 {
    if (index >= args.size) { return None }
    let value = args[index]
    if (IsNull(value)) { return None }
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

func TestArgOptInt(args: ArrayList<Any>, index: Int64): ?Int64 {
    if (index >= args.size) { return None }
    let value = args[index]
    if (IsNull(value)) { return None }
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

func TestArgOptStrList(args: ArrayList<Any>, index: Int64): ?ArrayList<String> {
    if (index >= args.size) { return None }
    let value = args[index]
    if (IsNull(value)) { return None }
    Some(TestArgStrList(args, index))
}

func TestArgAnyList(args: ArrayList<Any>, index: Int64): ArrayList<Any> {
    if (index >= args.size) { return ArrayList<Any>() }
    let value = args[index]
    if (IsNull(value)) { return ArrayList<Any>() }
    AsArr(value)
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
    if (let Some(list) <- (value as ArrayList<Any>)) { return Some(list) }
    if (let Some(like) <- (value as WsArrayLike)) { return Some(like.items()) }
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
                TestAssertNewAndStoredOutput(exchange, skipKeys, newValue, storedValue, strictTypeCheck, assertingKey)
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
        let newNum = exchange.parseToNumeric(exchange.numberToString(newOutput))
        let storedNum = exchange.parseToNumeric(exchange.numberToString(storedOutput))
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
    exchange.accounts = ArrayList<Dict>([
        Dict([("id", "myAccount"), ("code", "USDT")]),
        Dict([("id", "myAccount"), ("code", "USDC")])
    ])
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
            exchange.accounts = converted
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
    exchange.fetchMockByUrl = None
    exchange.fetchMockResponse = NULL
    try {
        harness.invoke(method, inputArgs)
    } catch (_: Exception) {
        // best-effort: the fixture asserts the recorded request after the call
    } finally {
        exchange.enableFetchMock = false
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
    if (exchange.last_request_url.isSome()) {
        requestUrl = exchange.last_request_url
        output = exchange.last_request_body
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
    if (exchange.timeframes.contains("1m")) {
        timeframe = "1m"
    } else {
        let timeframeKeys = exchange.timeframes.keys()
        if (timeframeKeys.size > 0) { timeframe = timeframeKeys[0] }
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

func TestOptionBrokerId(exchange: Exchange, expected: String, label: String): Unit {
    let actual = exchange.safeString(exchange.options, "brokerId", None)
    if (let Some(broker) <- actual) {
        TestRequire(broker == expected, "${label}: options.brokerId is '${broker}', expected '${expected}'")
    } else {
        TestRequire(false, "${label}: options.brokerId is missing")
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
    try {
        harness.invoke(method, args)
    } catch (_: Exception) {
        // expected: mock response parsing fails after sign() has recorded the request
    } finally {
        exchange.enableFetchMock = false
        exchange.fetchMockByUrl = None
        exchange.fetchMockResponse = NULL
    }
    let out = ArrayList<Any>()
    out.add(OptToAny(exchange.last_request_body))
    out.add(OptToAny(exchange.last_request_headers))
    out
}

func TestParseBodyDict(rawBody: Any): Dict {
    if (IsNull(rawBody)) { return Dict() }
    if (let Some(text) <- (rawBody as String)) {
        let trimmed = text.trim()
        if (trimmed.startsWith("{")) {
            try {
                let parsed = JsonParse(trimmed)
                if (let Some(d) <- (parsed as Dict)) { return d }
            } catch (_: Exception) { }
        }
        return TestUrlencodedToDict(Some(trimmed))
    }
    if (let Some(d) <- (rawBody as Dict)) { return d }
    Dict()
}

func TestRequirePrefix(value: ?String, prefix: String, label: String): Unit {
    if (let Some(text) <- value) {
        TestRequire(text.startsWith(prefix), "${label}: '${text}' does not start with '${prefix}'")
    } else {
        TestRequire(false, "${label}: value is missing")
    }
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

func TestRunIdTests(exchangeId: String, root: String): Int64 {
    let harness = TestCreateOfflineHarness(root, exchangeId)
    let exchange = harness.asExchange()
    var failures: Int64 = 0
    try {
        if (exchangeId == "bit2me") {
            TestIdBit2me(harness)
        } else if (exchangeId == "coinbase") {
            TestIdCoinbase(harness)
        } else if (exchangeId == "bybit") {
            TestIdBybit(harness)
        } else if (exchangeId == "cryptocom") {
            TestIdCryptocom(harness)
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
    var exchangeId = ""
    var testName: ?String = None
    for (arg in args) {
        if (arg == "--request" || arg == "--requestTests") {
            requestMode = true
        } else if (arg == "--response" || arg == "--responseTests") {
            responseMode = true
        } else if (arg == "--idTests" || arg == "--idTest") {
            idMode = true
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
    if (wsMode) {
        println("[TEST_FAILURE][CANGJIE] ${exchangeId}: WebSocket watch* tests are not wired for Cangjie yet")
        return 1
    }
    var root = "."
    if (let Some(envRoot) <- getVariable("CCXT_ROOT")) {
        if (envRoot.size > 0) { root = envRoot }
    }
    if (idMode) {
        return TestRunIdTests(exchangeId, root)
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