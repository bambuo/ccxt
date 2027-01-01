// PLEASE DO NOT EDIT: hand-written Cangjie base for ccxt (this file is NOT generated).
//
// The `Exchange` base every generated exchange extends. Pure logic (dict utilities, safe*
// accessors, string/time helpers) is real; the network stack, crypto and JSON are NotSupported
// until the HTTP client, the ccxt-cj ed25519 binding and the stdx JSON decision land.
//
// Fields mirror CANGJIE_BASE_PROPERTIES (build/ir/printers/cangjie/types.ts) — the printer reads
// `this.<prop>` at exactly these declared types.

package ccxt

import std.collection.*
import std.time.*
import std.fs.*
import std.env.*
import std.convert.*
import std.sync.*
import std.math.numeric.BigInt

public open class Exchange {
    // dictionaries
    public var options: Dict = Dict()
    public var exceptions: ?Dict = None
    public var httpExceptions: Dict = Dict()
    public var timeframes: ?Dict = None
    public var userAgents: Dict = Dict([
        ("chrome", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/62.0.3202.94 Safari/537.36"),
        ("chrome39", "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/39.0.2171.71 Safari/537.36"),
        ("chrome100", "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/100.0.4896.75 Safari/537.36")
    ])
    public var headers: Dict = Dict()
    public var urls: Dict = Dict()
    public var has: Dict = Dict()
    public var features: ?Dict = None
    public var limits: Dict = Dict()
    public var fees: Dict = Dict()
    public var balance: Dict = Dict()
    public var currencies: Dict = Dict()
    public var markets: ?Dict = None
    public var markets_by_id: ?Dict = None
    public var currencies_by_id: ?Dict = None
    public var baseCurrencies: ?Dict = None
    public var quoteCurrencies: ?Dict = None
    /** TS base `precision` (usually undefined; some venues put it in describe()). */
    public var precision: Any = NULL
    public var api: Any = NULL
    // TS `networkAliases`(alias -> unified network code; aliases are accepted as input only)
    public var networkAliases: Dict = Dict([("ETH", "ERC20"), ("TRX", "TRC20"), ("BSC", "BEP20"), ("BSC20", "BEP20"), ("CRONOS", "CRC20"), ("ARB", "ARBITRUM"), ("ARBONE", "ARBITRUM"), ("ARBNOVA", "ARBITRUM_NOVA")])
    public var accounts: ?ArrayList<Dict> = None
    public var accountsById: ?Dict = None
    public var commonCurrencies: Dict = Dict()
    /** TS `requiredCredentials` defaults: overridden per exchange by describe(). */
    public var requiredCredentials: Dict = Dict([("apiKey", true), ("secret", true), ("uid", false), ("accountId", false), ("login", false), ("password", false), ("twofa", false), ("privateKey", false), ("walletAddress", false), ("token", false)])
    // TS `substituteCommonCurrencyCodes` (true by default): map kraken-style tickers to unified codes
    public var substituteCommonCurrencyCodes: Bool = true
    // strings
    public var id: String = "Exchange"
    public var apiKey: String = ""
    public var secret: String = ""
    public var uid: String = ""
    public var password: String = ""
    public var privateKey: String = ""
    public var walletAddress: String = ""
    public var token: String = ""
    public var twofa: String = ""
    public var accountId: String = ""
    // WS/PRO caches and clients (mirror ts/src/base/Exchange.ts fields)
    public var orderbooks: Dict = SyncDict()
    public var tickers: Dict = SyncDict()
    public var fundingRates: Dict = SyncDict()
    public var bidsasks: Dict = SyncDict()
    public var transactions: Dict = SyncDict()
    public var ohlcvs: Dict = SyncDict()
    public var positionsByType: Dict = SyncDict()
    public var clients: Dict = SyncDict()
    public var streaming: Dict = Dict()
    public var orders: ?ArrayCache = None
    public var triggerOrders: ?ArrayCache = None
    public var trades: Dict = SyncDict()
    public var myTrades: ?ArrayCache = None
    public var positions: ?ArrayCache = None
    public var liquidations: ?ArrayCache = None
    public var myLiquidations: ?ArrayCache = None
    public var name: ?String = None
    public var version: ?String = None
    public var hostname: ?String = None
    // numbers & flags
    public var precisionMode: ?Int64 = None
    public var paddingMode: ?Int64 = None
    public var rateLimit: ?Float64 = None
    public var timeout: ?Int64 = None
    public var symbols: ArrayList<String> = ArrayList<String>()
    public var codes: ?ArrayList<String> = None
    public var ids: ?ArrayList<String> = None
    public var newUpdates: Bool = true
    public var alias: Bool = false
    public var certified: Bool = false
    public var pro: Bool = false
    public var sandbox: Bool = false
    public var testnet: Bool = false
    public var isSandboxModeEnabled: Bool = false
    public var verbose: Bool = false
    public var validateServerSsl: Bool = true
    /** Used by checkAddress (TS default 1). */
    public var minFundingAddressLength: Int64 = 1
    public var login: String = ""
    public var last_http_response: ?String = None
    // config/response bookkeeping (mirrors the TS base fields folded from describe + userConfig)
    public var enableRateLimit: Bool = true
    public var rollingWindowSize: Float64 = 0.0
    public var rateLimiterAlgorithm: String = "leakyBucket"
    public var quoteJsonNumbers: Bool = true
    public var returnResponseHeaders: Bool = false
    public var enableLastJsonResponse: Bool = false
    public var enableLastHttpResponse: Bool = true
    public var enableLastResponseHeaders: Bool = true
    public var last_json_response: Any = NULL
    public var last_response_headers: ?Dict = None
    public var last_request_headers: ?Dict = None
    public var last_request_body: ?String = None
    public var last_request_url: ?String = None
    public var last_request_path: ?String = None
    public var lastRestRequestTimestamp: Int64 = 0
    public var fetchHistoryCacheSize: Int64 = 0
    public var fetchHistoryCache: ArrayList<Dict> = ArrayList<Dict>()
    /** Offline test hook (ts tests set exchange.fetch): when enabled, fetch2 returns this JSON value. */
    public var enableFetchMock: Bool = false
    public var fetchMockResponse: Any = NULL
    public var fetchMockByUrl: ?Dict = None
    /** Request-fixture mode: stop after the first captured request (TS aborts at the fake proxy). */
    public var stopAfterFirstRequest: Bool = false
    public var fetchMockCount: Int64 = 0
    public var reduceFees: Bool = true
    public var userAgent: Any = NULL
    public var origin: String = "*"
    public var proxyUrl: ?String = None
    public var httpProxy: ?String = None
    public var httpsProxy: ?String = None
    public var socksProxy: ?String = None
    public var wsProxy: ?String = None
    public var wssProxy: ?String = None
    public var wsSocksProxy: ?String = None
    // TS constructor mirrors every camelCase property onto a snake_case alias; tests read both.
    public var proxy: Any = NULL
    public var proxy_url: ?String = None
    public var proxy_url_callback: Any = NULL
    public var http_proxy: ?String = None
    public var http_proxy_callback: Any = NULL
    public var https_proxy: ?String = None
    public var https_proxy_callback: Any = NULL
    public var socks_proxy: ?String = None
    public var socks_proxy_callback: Any = NULL
    public var ws_proxy: ?String = None
    public var wss_proxy: ?String = None
    public var ws_socks_proxy: ?String = None
    public var countries: ?Any = None
    public var status: Dict = Dict([("status", "ok"), ("updated", NULL), ("eta", NULL), ("url", NULL), ("info", NULL)])
    public var httpStatusTexts: Dict = Dict()
    public var throttler: ?Throttler = None
    public var tokenBucket: ?Dict = None
    private var nonceCounter: Int64 = 0

    public init() {}

    public init(config: Dict) {
        // deferred: open-class constructors may not call instance methods, so the describe()
        // fold happens lazily in ensureDescribed() at the first network/market entry point
        this.pendingConfig = config
    }

    /** Config awaiting the deferred describe fold (see init). */
    public var pendingConfig: ?Dict = None

    private var described: Bool = false

    /**
     * The TS constructor's `Object.assign (this, deepExtend (defaults, this.describe (), config))`.
     * Cangjie forbids instance-method calls in an open class constructor, so the fold runs
     * lazily at the first entry point instead (request / loadMarkets / setSandboxMode).
     */
    public func ensureDescribed(): Unit {
        if (this.described) { return }
        this.described = true
        var extended = this.describe()
        if (let Some(cfg) <- this.pendingConfig) {
            extended = this.deepExtend(ArrayList<Any>([extended, cfg]))
        }
        this.applyFromDescribe(extended)
        // TS afterConstruct(): invert options.networks into options.networksById (explicit wins).
        let networks = this.safeDict(this.options, "networks", Dict())
        let explicitNetworkIds = this.safeDict(this.options, "networksById", Dict())
        let generatedNetworkIds = Dict()
        for (code in networks.keys()) {
            if (let Some(networkId) <- (networks.jsGet(code) as String)) {
                generatedNetworkIds.add(networkId, code)
            }
        }
        this.options.add("networksById", this.`extend`(generatedNetworkIds, explicitNetworkIds))
        // TS afterConstruct() builds markets/markets_by_id when initial markets were supplied.
        if (let Some(initialMarkets) <- this.markets) {
            let rows = ArrayList<?Dict>()
            for (key in initialMarkets.keys()) {
                if (let Some(marketRow) <- (initialMarkets.jsGet(key) as Dict)) {
                    rows.add(Some(marketRow))
                }
            }
            this.setMarkets(rows, NULL)
        }
        // TS afterConstruct(): init the request rate limiter and apply sandbox/testnet config.
        this.initRestRateLimiter()
        let isSandbox = this.safeBool2(this.options, "sandbox", "testnet", false)
        if (isSandbox) {
            this.setSandboxMode(true)
        }
        if (let Some(cfg) <- this.pendingConfig) {
            if (this.safeBool(cfg, "sandbox", false) || this.safeBool(cfg, "testnet", false)) {
                this.setSandboxMode(true)
            }
        }
    }

    /** getDefaultOptions: TS Exchange default options merged under describe/config options. */
    public open func getDefaultOptions(): Dict {
        Dict([
            ("withdrawTagRequiredCurrencies", AnyList(ArrayList<String>(["XRP", "XLM", "EOS", "ATOM", "HBAR", "TON", "KAVA", "STX", "XEM", "IOST", "OSMO", "WAXP"]))),
        ])
    }

    /** getProperty: dynamic property read for the shared test helpers (exchangeProp). */
    public open func getProperty(obj: Any, property: String, defaultValue: Any): Any {
        if (property == "apiKey") { return this.apiKey }
        if (property == "secret") { return this.secret }
        if (property == "uid") { return this.uid }
        if (property == "password") { return this.password }
        if (property == "privateKey") { return this.privateKey }
        if (property == "walletAddress") { return this.walletAddress }
        if (property == "token") { return this.token }
        if (property == "twofa") { return this.twofa }
        if (property == "accountId") { return this.accountId }
        if (property == "login") { return this.login }
        if (property == "name") { return OptToAny(this.name) }
        if (property == "version") { return OptToAny(this.version) }
        if (property == "hostname") { return OptToAny(this.hostname) }
        if (property == "rateLimit") { return OptToAny(this.rateLimit) }
        if (property == "timeout") { return OptToAny(this.timeout) }
        if (property == "precisionMode") { return OptToAny(this.precisionMode) }
        if (property == "paddingMode") { return OptToAny(this.paddingMode) }
        if (property == "tokenBucket") { return OptToAny(this.tokenBucket) }
        if (property == "proxyUrl") { return OptToAny(this.proxyUrl) }
        if (property == "httpProxy") { return OptToAny(this.httpProxy) }
        if (property == "httpsProxy") { return OptToAny(this.httpsProxy) }
        if (property == "socksProxy") { return OptToAny(this.socksProxy) }
        if (property == "wsProxy") { return OptToAny(this.wsProxy) }
        if (property == "wssProxy") { return OptToAny(this.wssProxy) }
        if (property == "wsSocksProxy") { return OptToAny(this.wsSocksProxy) }
        if (property == "myTrades") { return OptToAny(this.myTrades) }
        if (property == "myLiquidations") { return OptToAny(this.myLiquidations) }
        if (property == "baseCurrencies") { return OptToAny(this.baseCurrencies) }
        if (property == "quoteCurrencies") { return OptToAny(this.quoteCurrencies) }
        if (property == "enableRateLimit") { return this.enableRateLimit }
        if (property == "isSandboxModeEnabled") { return this.isSandboxModeEnabled }
        if (property == "newUpdates") { return this.newUpdates }
        if (property == "substituteCommonCurrencyCodes") { return this.substituteCommonCurrencyCodes }
        if (property == "quoteJsonNumbers") { return this.quoteJsonNumbers }
        if (property == "reduceFees") { return this.reduceFees }
        if (property == "returnResponseHeaders") { return this.returnResponseHeaders }
        if (property == "validateServerSsl") { return this.validateServerSsl }
        if (property == "rollingWindowSize") { return this.rollingWindowSize }
        if (property == "rateLimiterAlgorithm") { return this.rateLimiterAlgorithm }
        if (property == "minFundingAddressLength") { return this.minFundingAddressLength }
        if (property == "fetchHistoryCacheSize") { return this.fetchHistoryCacheSize }
        if (property == "lastRestRequestTimestamp") { return this.lastRestRequestTimestamp }
        if (property == "userAgents") { return this.userAgents }
        if (property == "requiredCredentials") { return this.requiredCredentials }
        if (property == "httpExceptions") { return this.httpExceptions }
        if (property == "commonCurrencies") { return this.commonCurrencies }
        if (property == "accountsById") { return OptToAny(this.accountsById) }
        if (property == "clients") { return this.clients }
        if (property == "streaming") { return this.streaming }
        if (property == "urls") { return this.urls }
        if (property == "status") { return this.status }
        defaultValue
    }

    /** Field fold of a describe() result (see ensureDescribed). */
    private func applyFromDescribe(extended: Dict): Unit {
        this.options = this.deepExtend(ArrayList<Any>([this.getDefaultOptions(), this.options]))
        this.id = this.safeString(extended, "id", this.id)
        this.apiKey = this.safeString(extended, "apiKey", this.apiKey)
        this.secret = this.safeString(extended, "secret", this.secret)
        this.uid = this.safeString(extended, "uid", this.uid)
        this.password = this.safeString(extended, "password", this.password)
        this.privateKey = this.safeString(extended, "privateKey", this.privateKey)
        this.walletAddress = this.safeString(extended, "walletAddress", this.walletAddress)
        this.token = this.safeString(extended, "token", this.token)
        this.twofa = this.safeString(extended, "twofa", this.twofa)
        this.accountId = this.safeString(extended, "accountId", this.accountId)
        this.login = this.safeString(extended, "login", this.login)
        this.name = this.safeString(extended, "name", None)
        this.version = this.safeString(extended, "version", None)
        this.hostname = this.safeString(extended, "hostname", None)
        if (extended.contains("precision")) {
            this.precision = extended.jsGet("precision")
        }
        if (let Some(describedMarkets) <- (extended.jsGet("markets") as Dict)) {
            this.markets = Some(describedMarkets)
        }
        this.precisionMode = this.safeInteger(extended, "precisionMode", None)
        this.paddingMode = this.safeInteger(extended, "paddingMode", None)
        if (this.paddingMode == Some(Int64(0))) { this.paddingMode = Some(NO_PADDING) }
        if (this.paddingMode == Some(Int64(1))) { this.paddingMode = Some(PAD_WITH_ZERO) }
        this.rateLimit = this.safeNumber(extended, "rateLimit", None)
        this.timeout = this.safeInteger(extended, "timeout", None)
        this.newUpdates = this.safeBool(extended, "newUpdates", this.newUpdates)
        this.alias = this.safeBool(extended, "alias", this.alias)
        this.certified = this.safeBool(extended, "certified", this.certified)
        this.pro = this.safeBool(extended, "pro", this.pro)
        this.enableRateLimit = this.safeBool(extended, "enableRateLimit", this.enableRateLimit)
        this.ruleLimiterConfig(extended)
        let dictKeys = ArrayList<String>(["options", "exceptions", "httpExceptions", "timeframes", "userAgents", "headers", "urls", "has", "features", "limits", "fees", "balance", "currencies", "commonCurrencies", "requiredCredentials", "streaming", "status", "api"])
        for (key in dictKeys) {
            if (let Some(v) <- (extended.jsGet(key) as Dict)) {
                if (key == "options") { this.options = this.deepExtend(ArrayList<Any>([this.getDefaultOptions(), v])) }
                if (key == "exceptions") { this.exceptions = Some(v) }
                if (key == "httpExceptions") { this.httpExceptions = v }
                if (key == "timeframes") { this.timeframes = Some(v) }
                if (key == "userAgents") { this.userAgents = this.deepExtend(ArrayList<Any>([this.userAgents, v])) }
                if (key == "headers") { this.headers = this.deepExtend(ArrayList<Any>([this.headers, v])) }
                if (key == "urls") { this.urls = v }
                if (key == "has") { this.has = v }
                if (key == "features") { this.features = Some(v) }
                if (key == "limits") { this.limits = v }
                if (key == "fees") { this.fees = v }
                if (key == "balance") { this.balance = v }
                if (key == "currencies") { this.currencies = v }
                if (key == "commonCurrencies") { this.commonCurrencies = v }
                if (key == "requiredCredentials") { this.requiredCredentials = v }
                if (key == "streaming") { this.streaming = v }
                if (key == "status") { this.status = v }
                if (key == "api") { this.api = v }
            }
        }
    }

    /** Config fields the TS constructor folds from describe()/userConfig onto the instance. */
    private func ruleLimiterConfig(extended: Dict): Unit {
        this.rollingWindowSize = this.safeNumber(extended, "rollingWindowSize", this.rollingWindowSize)
        this.rateLimiterAlgorithm = this.safeString(extended, "rateLimiterAlgorithm", this.rateLimiterAlgorithm)
        this.quoteJsonNumbers = this.safeBool(extended, "quoteJsonNumbers", this.quoteJsonNumbers)
        this.returnResponseHeaders = this.safeBool(extended, "returnResponseHeaders", this.returnResponseHeaders)
        this.enableLastJsonResponse = this.safeBool(extended, "enableLastJsonResponse", this.enableLastJsonResponse)
        this.enableLastHttpResponse = this.safeBool(extended, "enableLastHttpResponse", this.enableLastHttpResponse)
        this.enableLastResponseHeaders = this.safeBool(extended, "enableLastResponseHeaders", this.enableLastResponseHeaders)
        this.reduceFees = this.safeBool(extended, "reduceFees", this.reduceFees)
        this.validateServerSsl = this.safeBool(extended, "validateServerSsl", this.validateServerSsl)
        this.fetchHistoryCacheSize = this.safeInteger(extended, "fetchHistoryCacheSize", Float64(this.fetchHistoryCacheSize))
        this.verbose = this.safeBool(extended, "verbose", this.verbose)
        this.origin = this.safeString(extended, "origin", this.origin)
        if (extended.contains("userAgent")) {
            this.userAgent = extended.jsGet("userAgent")
        } else if (extended.contains("user_agent")) {
            this.userAgent = extended.jsGet("user_agent")
        }
        this.proxyUrl = this.proxySetting(extended, "proxyUrl", "proxy_url", this.proxyUrl)
        this.httpProxy = this.proxySetting(extended, "httpProxy", "http_proxy", this.httpProxy)
        this.httpsProxy = this.proxySetting(extended, "httpsProxy", "https_proxy", this.httpsProxy)
        this.socksProxy = this.proxySetting(extended, "socksProxy", "socks_proxy", this.socksProxy)
        this.wsProxy = this.proxySetting(extended, "wsProxy", "ws_proxy", this.wsProxy)
        this.wssProxy = this.proxySetting(extended, "wssProxy", "wss_proxy", this.wssProxy)
        this.wsSocksProxy = this.proxySetting(extended, "wsSocksProxy", "ws_socks_proxy", this.wsSocksProxy)
        if (extended.contains("tokenBucket")) {
            if (let Some(bucket) <- (extended.jsGet("tokenBucket") as Dict)) {
                this.tokenBucket = bucket
            }
        }
        if (extended.contains("last_json_response")) {
            this.last_json_response = extended.jsGet("last_json_response")
        }
        if (extended.contains("last_response_headers")) {
            if (let Some(hdrs) <- (extended.jsGet("last_response_headers") as Dict)) {
                this.last_response_headers = hdrs
            }
        }
    }

    private func proxySetting(extended: Dict, camel: String, snake: String, fallback: ?String): ?String {
        if (extended.contains(camel)) {
            return this.safeString(extended, camel, fallback)
        }
        if (extended.contains(snake)) {
            return this.safeString(extended, snake, fallback)
        }
        fallback
    }

    // -----------------------------------------------------------------------
    // describe / dict utilities (real)
    // -----------------------------------------------------------------------

    /** TS base `describe()` defaults (exchanges deepExtend their own describe() over these). */
    public open func describe(): Dict {
        Dict([
            ("id", this.id),
            ("name", if (let Some(nm) <- this.name) { nm } else { NULL }),
            ("countries", NULL),
            ("enableRateLimit", this.enableRateLimit),
            ("rateLimit", Float64(2000.0)),
            ("rateLimiterAlgorithm", this.rateLimiterAlgorithm),
            ("timeout", Int64(10000)),
            ("certified", false),
            ("pro", false),
            ("alias", this.alias),
            ("dex", false),
            ("requiredCredentials", Dict([
                ("apiKey", true), ("secret", true), ("uid", false), ("accountId", false),
                ("login", false), ("password", false), ("twofa", false), ("privateKey", false),
                ("walletAddress", false), ("token", false)])),
            ("markets", NULL),
            ("currencies", Dict()),
            ("timeframes", NULL),
            ("fees", Dict([
                ("trading", Dict([("tierBased", NULL), ("percentage", NULL), ("taker", NULL), ("maker", NULL)])),
                ("funding", Dict([("tierBased", NULL), ("percentage", NULL), ("withdraw", Dict()), ("deposit", Dict())]))])),
            ("exceptions", NULL),
            ("httpExceptions", Dict([
                ("422", "ExchangeError"), ("418", "DDoSProtection"), ("429", "RateLimitExceeded"),
                ("404", "ExchangeNotAvailable"), ("409", "ExchangeNotAvailable"), ("410", "ExchangeNotAvailable"),
                ("451", "ExchangeNotAvailable"), ("500", "ExchangeNotAvailable"), ("501", "ExchangeNotAvailable"),
                ("502", "ExchangeNotAvailable"), ("520", "ExchangeNotAvailable"), ("521", "ExchangeNotAvailable"),
                ("522", "ExchangeNotAvailable"), ("525", "ExchangeNotAvailable"), ("526", "ExchangeNotAvailable"),
                ("400", "ExchangeNotAvailable"), ("403", "ExchangeNotAvailable"), ("405", "ExchangeNotAvailable"),
                ("503", "ExchangeNotAvailable"), ("530", "ExchangeNotAvailable"), ("408", "RequestTimeout"),
                ("504", "RequestTimeout"), ("401", "AuthenticationError"), ("407", "AuthenticationError"),
                ("511", "AuthenticationError")])),
            ("commonCurrencies", Dict([("XBT", "BTC"), ("BCHSV", "BSV")])),
            ("status", Dict([("status", "ok"), ("updated", NULL), ("eta", NULL), ("url", NULL), ("info", NULL)])),
            ("urls", Dict([("logo", NULL), ("api", NULL), ("test", NULL), ("www", NULL), ("doc", NULL), ("api_management", NULL), ("fees", NULL), ("referral", NULL)])),
            ("precisionMode", TICK_SIZE),
            ("paddingMode", NO_PADDING),
            ("limits", Dict([
                ("leverage", Dict([("min", NULL), ("max", NULL)])),
                ("amount", Dict([("min", NULL), ("max", NULL)])),
                ("price", Dict([("min", NULL), ("max", NULL)])),
                ("cost", Dict([("min", NULL), ("max", NULL)]))])),
            ("rollingWindowSize", Float64(60000.0))
        ])
    }

    /** `extend(...args)`: shallow merge into a fresh Dict, later keys win. TS types it as two
     * overloads (a 2-arg generic form plus the variadic form) — the 2-arg call resolves to the
     * first, so both Cangjie shapes exist, overloaded on the argument count. */
    public open func `extend`(base: Any, params: Any): Dict {
        this.`extend`(ArrayList<Any>([base, params]))
    }

    /** `extend(...args)` variadic form: all arguments merged into a fresh Dict. */
    public open func `extend`(args: ArrayList<Any>): Dict {
        let out = Dict()
        for (a in args) {
            if (let Some(d) <- (a as Dict)) {
                out.merge(d)
            }
        }
        out
    }

    /** `deepExtend(...args)` 2-arg form (see `extend` above for the overload story). */
    public open func deepExtend(base: Any, params: Any): Dict {
        this.deepExtend(ArrayList<Any>([base, params]))
    }

    /** `deepExtend(...args)` variadic form: recursive merge into a fresh Dict. */
    public open func deepExtend(args: ArrayList<Any>): Dict {
        let out = Dict()
        for (a in args) {
            if (let Some(d) <- (a as Dict)) {
                Exchange.deepMergeInto(out, d)
            }
        }
        out
    }

    private static func deepMergeInto(target: Dict, source: Dict): Unit {
        for (k in source.keys()) {
            let v = source.jsGet(k)
            // `target.get(k)` is an Option: unwrap before the cast (casting Option<Any> to Dict
            // always fails, which used to replace nested dicts instead of merging them).
            var prev: ?Dict = None
            if (let Some(existing) <- target.get(k)) {
                if (let Some(found) <- (existing as Dict)) {
                    prev = Some(found)
                }
            }
            if (let Some(d) <- (v as Dict)) {
                if (let Some(prevDict) <- prev) {
                    let merged = Dict(prevDict)
                    Exchange.deepMergeInto(merged, d)
                    target.add(k, merged)
                } else {
                    target.add(k, v)
                }
            } else {
                target.add(k, v)
            }
        }
    }

    func collectOmitKeys(keys: Any, skip: ArrayList<String>): Unit {
        if (let Some(s) <- (keys as String)) {
            skip.add(s)
        } else if (let Some(list) <- (keys as ArrayList<String>)) {
            for (k in list) {
                skip.add(k)
            }
        } else if (let Some(list) <- (keys as ArrayList<Any>)) {
            for (k in list) {
                if (let Some(s) <- (k as String)) {
                    skip.add(s)
                } else if (let Some(inner) <- (k as ArrayList<Any>)) {
                    this.collectOmitKeys(inner, skip)
                } else if (let Some(inner2) <- (k as ArrayList<String>)) {
                    this.collectOmitKeys(inner2, skip)
                }
            }
        }
    }

    public open func omit(x: Any, keys: Any): Dict {
        // TS omit returns array input unchanged (used by sign() on implicit list bodies).
        if (let Some(listParams) <- (x as ListParams)) { return listParams }
        let src = AsDict(x)
        let skip = ArrayList<String>()
        this.collectOmitKeys(keys, skip)
        let out = Dict()
        for (k in src.keys()) {
            if (!skip.contains(k)) {
                out.add(k, src.jsGet(k))
            }
        }
        out
    }

    public open func capitalize(s: String): String {
        if (s.size == 0) { return s }
        s.charAt(0).toAsciiUpper() + s[1..s.size]
    }

    /** `{param}` placeholders of an implicit-API path, in order. */
    public open func extractParams(s: String): ArrayList<String> {
        let out = ArrayList<String>()
        var rest = s
        while (true) {
            let open = rest.jsIndexOf("{")
            if (open < 0) { break }
            let close = rest.jsIndexOf("}")
            if (close < open) { break }
            out.add(rest[open + 1..close])
            rest = rest[close + 1..rest.size]
        }
        out
    }

    public open func implodeParams(s: ?String, p: Dict): String {
        if (let Some(str) <- s) {
            var out = str
            for (k in p.keys()) {
                out = out.replaceFirst("{${k}}", AnyToStr(p.jsGet(k)))
            }
            return out
        }
        ""
    }

    /** TS functions/encode.ts `urlencode`: indices array format, RFC3986 encoding, undefined skipped. */
    public open func urlencode(params: Dict, sort: Bool): String {
        this.queryStringify(params, true, false, false)
    }

    /** TS `stringifyWalk` over Dict/ArrayList/scalars (skip NULL, array indices or repeat). */
    public func queryStringify(object: Any, encode: Bool, encodeValuesOnly: Bool, repeat: Bool): String {
        let keys = ArrayList<String>()
        let values = ArrayList<String>()
        if (let Some(d) <- (object as Dict)) {
            for (k in d.keys()) {
                this.stringifyWalk(k, d.jsGet(k), keys, values, encodeValuesOnly, repeat)
            }
        } else if (let Some(list) <- (object as ArrayList<Any>)) {
            for (i in 0..list.size) {
                this.stringifyWalk(i.toString(), list[i], keys, values, encodeValuesOnly, repeat)
            }
        }
        let parts = ArrayList<String>()
        for (i in 0..keys.size) {
            let keyText = keys[i]
            let valueText = values[i]
            let encodedKey = if (encode && !encodeValuesOnly) { PercentEncode(keyText) } else { keyText }
            let encodedValue = if (encode) { PercentEncode(valueText) } else { valueText }
            parts.add(encodedKey + "=" + encodedValue)
        }
        joinStrings(parts, "&")
    }

    func stringifyWalk(prefix: String, value: Any, keys: ArrayList<String>, values: ArrayList<String>, encodeValuesOnly: Bool, repeat: Bool): Unit {
        if (IsNull(value)) { return }
        if (let Some(list) <- (value as ArrayList<Any>)) {
            for (i in 0..list.size) {
                let item = list[i]
                if (IsNull(item)) { continue }
                let next = if (repeat) { prefix } else { prefix + "[" + i.toString() + "]" }
                this.stringifyWalk(next, item, keys, values, encodeValuesOnly, repeat)
            }
            return
        }
        if (let Some(d) <- (value as Dict)) {
            for (k in d.keys()) {
                this.stringifyWalk(prefix + "[" + k + "]", d.jsGet(k), keys, values, encodeValuesOnly, repeat)
            }
            return
        }
        keys.add(prefix)
        values.add(AnyToStr(value))
    }

    /** encode: TS `utf8.decode` in functions.crypto returns the UTF-8 bytes of the string. */
    public open func encode(s: String): Array<Byte> {
        s.toArray()
    }

    /** decode: inverse of encode (UTF-8 string from binary). */
    public open func decode(binary: Any): String {
        this.binaryToString(binary)
    }

    /** stringToBinary: UTF-8 bytes of a string (TS stringToBinary = encode). */
    public open func stringToBinary(content: String): Array<Byte> {
        this.encode(content)
    }

    /** isBinaryMessage: binary payload test (Uint8Array/ArrayBuffer on TS, Array<Byte> here). */
    public open func isBinaryMessage(msg: Any): Bool {
        msg is Array<Byte>
    }

    /** numberToBE: big-endian byte representation padded to `padding` bytes (TS numberToBytesBE). */
    public open func numberToBE(n: Float64, padding: Float64): Array<Byte> {
        let pad = ToInt(padding)
        if (pad <= 0) {
            return Array<Byte>()
        }
        let targetLength = pad * 2
        var hex = this.intToBase16(n)
        if (hex.size % 2 == 1) {
            hex = "0" + hex
        }
        while (hex.size < targetLength) {
            hex = "0" + hex
        }
        if (hex.size > targetLength) {
            hex = hex[hex.size - targetLength..hex.size]
        }
        this.base16ToBinary(hex)
    }

    // -----------------------------------------------------------------------
    // safe* accessors (real): undefined-safe reads with typed defaults
    // -----------------------------------------------------------------------

    public open func safeString(o: Any, k: Any, _default: ?String): ?String {
        let v = SafeValue(o, k)
        if (IsNull(v)) { return _default }
        if (let Some(s) <- (v as String)) { return s }
        // TS: only finite numbers stringify; bool/object/array fall back to $default.
        if (let Some(f) <- (v as Float64)) {
            if (!f.isNaN() && !f.isInf()) { return Some(AnyToStr(f)) }
            return _default
        }
        if (let Some(i) <- (v as Int64)) { return Some(AnyToStr(i)) }
        _default
    }

    public open func safeString(o: Any, k: Any, _default: String): String {
        let v = SafeValue(o, k)
        if (IsNull(v)) { return _default }
        if (let Some(s) <- (v as String)) { return s }
        if (let Some(f) <- (v as Float64)) {
            if (!f.isNaN() && !f.isInf()) { return AnyToStr(f) }
            return _default
        }
        if (let Some(i) <- (v as Int64)) { return AnyToStr(i) }
        _default
    }

    public open func safeString2(o: Any, k1: Any, k2: Any, _default: ?String): ?String {
        let first = this.safeString(o, k1, None)
        if (first.isSome()) { return first }
        this.safeString(o, k2, _default)
    }

    public open func safeString2(o: Any, k1: Any, k2: Any, _default: String): String {
        let first = this.safeString(o, k1, None)
        if (let Some(s) <- first) { return s }
        this.safeString(o, k2, _default)
    }

    public open func safeInteger2(o: Any, k1: Any, k2: Any, _default: ?Int64): ?Int64 {
        let first = this.safeInteger(o, k1, None)
        if (first.isSome()) { return first }
        if (let Some(d) <- _default) {
            return this.safeInteger(o, k2, Some(Float64(d)))
        }
        this.safeInteger(o, k2, None)
    }

    public open func safeInteger2(o: Any, k1: Any, k2: Any, _default: Int64): Int64 {
        let first = this.safeInteger(o, k1, None)
        if (let Some(n) <- first) { return n }
        this.safeInteger(o, k2, Float64(_default))
    }

    public open func safeList2(o: Any, k1: Any, k2: Any, _default: ?ArrayList<Any>): ?ArrayList<Any> {
        let first = this.safeList(o, k1, None)
        if (first.isSome()) { return first }
        this.safeList(o, k2, _default)
    }

    public open func safeList2(o: Any, k1: Any, k2: Any, _default: ArrayList<Any>): ArrayList<Any> {
        let first = this.safeList(o, k1, None)
        if (let Some(l) <- first) { return l }
        this.safeList(o, k2, _default)
    }

    public open func safeDict2(o: Any, k1: Any, k2: Any, _default: ?Dict): ?Dict {
        let first = this.safeDict(o, k1, None)
        if (first.isSome()) { return first }
        this.safeDict(o, k2, _default)
    }

    public open func safeDict2(o: Any, k1: Any, k2: Any, _default: Dict): Dict {
        let first = this.safeDict(o, k1, None)
        if (let Some(d) <- first) { return d }
        this.safeDict(o, k2, _default)
    }

    /** safeNumber2: TS declares a non-nullable `number` return; a miss with no default is NaN. */
    public open func safeNumber2(o: Any, k1: Any, k2: Any, d: ?Float64): Float64 {
        let first = this.safeNumber(o, k1, None)
        if (let Some(n) <- first) { return n }
        let second = this.safeNumber(o, k2, None)
        if (let Some(n2) <- second) { return n2 }
        if (let Some(dv) <- d) { return dv }
        Float64.NaN
    }

    /** parsePrecision: a digit count (or its negation) → the `1e±n` decimal string. */
    public open func parsePrecision(precision: ?String): ?String {
        if (let Some(p) <- precision) {
            let n = ToInt(ParseInt(p))
            if (n == 0) { return Some("1") }
            if (n > 0) {
                var out = "0."
                var i = 0
                while (i < n - 1) {
                    out = out + "0"
                    i += 1
                }
                return Some(out + "1")
            }
            var out2 = "1"
            var j = 0
            while (j < -1 - n) {
                out2 = out2 + "0"
                j += 1
            }
            return Some(out2 + "0")
        }
        None
    }

    /** mergeBalanceAccount: adds the free/used/total/debt of `account` onto result[code]. */
    public open func mergeBalanceAccount(result: Dict, code: String, account: Dict): Dict {
        if (!result.contains(code)) {
            result.add(code, account)
            return result
        }
        let fields = ArrayList<String>(["free", "used", "total", "debt"])
        let merged = Dict()
        for (i in 0..fields.size) {
            let field = fields[i]
            let current = this.safeString(result.jsGet(code), field, None)
            let incoming = this.safeString(account, field, None)
            if (current.isNone()) {
                merged.add(field, (incoming ?? NULL))
            } else {
                if (let Some(inc) <- incoming) {
                    merged.add(field, (Precise.stringAdd(current, Some(inc)) ?? NULL))
                }
            }
        }
        let mergedAccount = this.`extend`(result.jsGet(code), merged)
        result.add(code, mergedAccount)
        result
    }

    /** yymmdd: UTC `YYMMDD` (with an optional infix, default ''). */
    public open func yymmdd(timestamp: Any, infix: ?String): String {
        let ms = ToInt(Num(timestamp))
        let iso = Iso8601(ms) // 2024-01-22T00:00:00.000Z
        let sep = infix ?? ""
        iso[2..4] + sep + iso[5..7] + sep + iso[8..10]
    }

    /** parseToNumeric: int-like and float-like numbers normalise to the JS number domain. */
    public open func parseToNumeric(x: Any): Float64 {
        Num(x)
    }

    /** handleOption: `options[methodName][optionName] ?? options[optionName] ?? defaultValue`. */
    public open func handleOption(methodName: String, optionName: String, defaultValue: Any): Any {
        if (this.options.contains(methodName)) {
            let sub = this.safeDict(this.options, methodName, Dict())
            if (sub.contains(optionName)) {
                return sub.jsGet(optionName)
            }
        }
        if (this.options.contains(optionName)) {
            return this.options.jsGet(optionName)
        }
        defaultValue
    }

    /** filterBySinceLimit: drop entries before `since` (at `key`), keep at most `limit`
     * (from the end when `tail`) — TS filterBySinceLimit. */
    public open func filterBySinceLimit(entries: Any, since: ?Int64, limit: ?Int64, key: Any, tail: Bool): ArrayList<Any> {
        let list = this.toArray(entries)
        var filtered = list
        let sinceIsDefined = since.isSome()
        if (let Some(s) <- since) {
            filtered = ArrayList<Any>()
            for (i in 0..list.size) {
                if (let Some(t) <- this.safeInteger(list[i], key, None)) {
                    if (t != 0 && t >= s) {
                        filtered.add(list[i])
                    }
                }
            }
        }
        if (tail && limit.isSome()) {
            return this.arraySlice(filtered, Float64(-limit.getOrThrow()), None)
        }
        this.filterByLimit(filtered, limit, key, sinceIsDefined)
    }

    /** filterByValueSinceLimit: TS single-pass filter by `field == value` and `key >= since`. */
    public open func filterByValueSinceLimit(array: Any, field: Any, value: ?String, since: ?Int64, limit: ?Int64, key: Any, tail: Bool): ArrayList<Any> {
        let parsed = this.toArray(array)
        var result = parsed
        let valueIsDefined = value.isSome()
        let sinceIsDefined = since.isSome()
        if (valueIsDefined || sinceIsDefined) {
            result = ArrayList<Any>()
            for (i in 0..parsed.size) {
                let entry = parsed[i]
                var firstCondition = true
                if (valueIsDefined) {
                    let entryField = this.safeString(entry, field, None)
                    firstCondition = (entryField == value)
                }
                var secondCondition = true
                if (let Some(s) <- since) {
                    secondCondition = false
                    if (let Some(t) <- this.safeInteger(entry, key, None)) {
                        if (t != 0 && t >= s) {
                            secondCondition = true
                        }
                    }
                }
                if (firstCondition && secondCondition) {
                    result.add(entry)
                }
            }
        }
        if (tail && limit.isSome()) {
            return this.arraySlice(result, Float64(-limit.getOrThrow()), None)
        }
        this.filterByLimit(result, limit, key, sinceIsDefined)
    }

    /** sortBy: stable insertion sort by the slot at `key` (direction 1 asc, -1 desc).
     * Returns a copy like TS `array.slice().sort`; the input array is not mutated. */
    public open func sortBy(array: ArrayList<Any>, key: Any, descending: Bool, defaultValue: Any, direction: Float64): ArrayList<Any> {
        let out = ArrayList<Any>()
        for (item in array) { out.add(item) }
        let dir = ToInt(direction)
        let n = out.size
        var i = 1
        while (i < n) {
            let moving = out[i]
            let mv = Num(Coalesce(SafeValue(moving, key), defaultValue))
            var j = i - 1
            while (j >= 0) {
                let prev = out[j]
                let pv = Num(Coalesce(SafeValue(prev, key), defaultValue))
                if ((pv - mv) * Float64(dir) > 0.0) {
                    out[j + 1] = prev
                    j -= 1
                } else {
                    break
                }
            }
            out[j + 1] = moving
            i += 1
        }
        out
    }

    /** parseJson: TS parseJson — objects/arrays only, quoteJsonNumbers slow path, failures -> undefined. */
    public open func parseJson(jsonString: ?String): Any {
        if (let Some(rawText) <- jsonString) {
            let text = rawText.trim()
            if (text.size == 0) { return NULL }
            let first = text.toArray()[0]
            if (first != b'{' && first != b'[') { return NULL }
            let result: Any = try {
                let parsed = JsonParse(text)
                var out = parsed
                if (this.quoteJsonNumbers && HasUnsafeJsonInteger(parsed)) {
                    out = JsonParse(QuoteJsonNumbers(text))
                }
                out
            } catch (e: Exception) {
                NULL
            }
            return result
        }
        NULL
    }

    public open func parseJson(jsonString: ?String, params: Any): Any {
        this.parseJson(jsonString)
    }

    /** networkCodeToId: unified network code (or alias) -> exchange-specific network id. */
    public open func networkCodeToId(networkCode: ?String, currencyCode: ?String): ?String {
        if (let Some(code) <- networkCode) {
            let unifiedCode = this.safeString(this.networkAliases, code, code)
            let networkIdsByCodes = this.safeDict(this.options, "networks", Dict())
            let networkId = this.safeString(networkIdsByCodes, unifiedCode, None)
            if (networkId.isSome()) { return networkId }
            let aliasKeys = this.networkAliases.keys()
            for (alias in aliasKeys) {
                let aliasValue = this.safeString(this.networkAliases, alias, None)
                if (aliasValue == Option<String>.Some(unifiedCode) && networkIdsByCodes.contains(alias)) {
                    return this.safeString(networkIdsByCodes, alias, None)
                }
            }
            if (let Some(currencyCodeValue) <- currencyCode) {
                let currency = this.safeDict(this.currencies, currencyCodeValue, Dict())
                let networks = this.safeDict(currency, "networks", Dict())
                if (networks.contains(unifiedCode)) {
                    let networkEntry = this.safeDict(networks, unifiedCode, Dict())
                    return this.safeString(networkEntry, "id", None)
                }
            }
            return Some(code)
        }
        None
    }

    /** handleNetworkCodeAndParams: params['network'] split off, typed [Str, Dict]. */
    public open func handleNetworkCodeAndParams(params: Dict): (?String, Dict) {
        this.ensureDescribed()
        let networkCode = this.safeString2(params, "network", "networkCode", None)
        var paramsOmitted = params
        if (networkCode.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>(["network", "networkCode"]))
        }
        (networkCode, paramsOmitted)
    }

    public open func parseTransfer(transfer: Dict, currency: ?Dict): Dict {
        throw NotSupported("${this.id} parseTransfer() is not supported yet")
    }

    /** parseTransfers: TS parseTransfers — parse, extend params, sort by timestamp, filter currency/since/limit. */
    public open func parseTransfers(transfers: Any, currency: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let transfersArray = this.toArray(transfers)
        let result = ArrayList<Dict>()
        for (i in 0..transfersArray.size) {
            let parsed = this.parseTransfer(this.safeDict(transfersArray, i, Dict()), currency)
            result.add(this.`extend`(parsed, params))
        }
        let sorted = this.sortBy(AnyList(result), "timestamp", false, 0, Float64(1.0))
        let code: ?String = if (let Some(c) <- currency) { this.safeString(c, "code", None) } else { None }
        let filtered = this.filterByCurrencySinceLimit(sorted, code, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) { out.add(AsDict(item)) }
        out
    }

    public open func fetchDepositWithdrawFees(codes: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchDepositWithdrawFees() is not supported yet")
        }
    }

    public open func fetchDepositWithdrawFee(code: String, params: Dict): Future<Dict> {
        return spawn {
            var supported = false
            let flag = this.has.jsGet("fetchDepositWithdrawFees")
            if (let Some(b) <- (flag as Bool)) { supported = b }
            else if (let Some(s) <- (flag as String)) { supported = s.size > 0 }
            if (!supported) {
                throw NotSupported("${this.id} fetchDepositWithdrawFee() is not supported yet")
            }
            let fees = this.fetchDepositWithdrawFees(Some(ArrayList<String>([code])), params).get()
            this.safeDict(fees, code, Dict())
        }
    }

    public open func parseDepositWithdrawFee(fee: ?Dict, currency: ?Dict): Any {
        throw NotSupported("${this.id} parseDepositWithdrawFee() is not supported yet")
    }

    public open func parseDepositWithdrawFees(response: Any, codes: ?ArrayList<String>, currencyIdKey: ?String): Dict {
        let depositWithdrawFees = Dict()
        if (let Some(list) <- (response as ArrayList<Any>)) {
            for (i in 0..list.size) {
                if (let Some(dictionary) <- (list[i] as Dict)) {
                    var currencyId: ?String = None
                    if (let Some(key) <- currencyIdKey) {
                        currencyId = this.safeString(dictionary, key, None)
                    }
                    let currency = this.safeCurrency(currencyId, None)
                    let code = this.safeString(currency, "code", None)
                    var allowed = codes.isNone()
                    if (let Some(codeList) <- codes) {
                        if (let Some(c) <- code) {
                            allowed = codeList.contains(c)
                        }
                    }
                    if (allowed && code.isSome()) {
                        depositWithdrawFees.add(code.getOrThrow(), this.parseDepositWithdrawFee(dictionary, Some(currency)))
                    }
                }
            }
            return depositWithdrawFees
        }
        let dictResponse = this.`extend`(Dict(), response)
        for (currencyId in dictResponse.keys()) {
            let currency = this.safeCurrency(Some(currencyId), None)
            let code = this.safeString(currency, "code", None)
            var allowed = codes.isNone()
            if (let Some(codeList) <- codes) {
                if (let Some(c) <- code) {
                    allowed = codeList.contains(c)
                }
            }
            if (allowed && code.isSome()) {
                let entryRaw = dictResponse.jsGet(currencyId)
                if (let Some(entry) <- (entryRaw as Dict)) {
                    depositWithdrawFees.add(code.getOrThrow(), this.parseDepositWithdrawFee(entry, Some(currency)))
                }
            }
        }
        depositWithdrawFees
    }

    /** depositWithdrawFee: the unified { network, deposit, withdraw } triple. */
    public open func depositWithdrawFee(info: ?Dict): Dict {
        let infoAny: Any = if (let Some(i) <- info) { i } else { NULL }
        Dict([
            ("info", infoAny),
            ("withdraw", Dict([("fee", NULL), ("percentage", NULL)])),
            ("deposit", Dict([("fee", NULL), ("percentage", NULL)])),
            ("networks", Dict())
        ])
    }

    /** handleMarginModeAndParams: `marginMode` through the string option/params machinery. */
    public open func handleMarginModeAndParams(methodName: String, params: Dict, defaultValue: ?String): (?String, Dict) {
        let (value, paramsOmitted) = this.handleMarginModeAndParams(methodName, Some(params), defaultValue)
        (value, paramsOmitted)
    }

    public open func handleMarginModeAndParams(methodName: String, params: ?Dict, defaultValue: ?String): (?String, Dict) {
        let source = params ?? Dict()
        this.handleOptionStringAndParams(source, methodName, "marginMode", defaultValue)
    }

    /** handleOptionBoolAndParams2: `handleOptionAndParams2` read as a boolean (see checkOptionBool). */
    public open func handleOptionBoolAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: Bool): (Bool, Dict) {
        let (value, paramsOmitted) = this.handleOptionAndParams2(params, methodName, optionName1, optionName2, defaultValue)
        (Truthy(value), paramsOmitted)
    }

    public open func handleOptionBoolAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: ?Bool): (?Bool, Dict) {
        let (value, paramsOmitted) = this.handleOptionAndParams2(params, methodName, optionName1, optionName2, OptToAny(defaultValue))
        (this.checkOptionBool(Some(methodName), optionName1, value), paramsOmitted)
    }

    public open func safeBool2(o: Any, k1: Any, k2: Any, _default: Bool): Bool {
        if (let Some(b) <- (SafeValue(o, k1) as Bool)) { return b }
        if (let Some(b2) <- (SafeValue(o, k2) as Bool)) { return b2 }
        _default
    }

    public open func safeBool2(o: Any, k1: Any, k2: Any, _default: ?Bool): ?Bool {
        if (let Some(b) <- (SafeValue(o, k1) as Bool)) { return Some(b) }
        if (let Some(b2) <- (SafeValue(o, k2) as Bool)) { return Some(b2) }
        _default
    }

    /** safeIntegerN: the first listed key that holds an integer. */
    public open func safeIntegerN(o: Any, keys: ArrayList<Any>, _default: ?Int64): ?Int64 {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (IsNull(v) || v is Option<Any>) { continue }
            if (let Some(n) <- (v as Int64)) {
                return Some(n)
            }
            if (let Some(f) <- (v as Float64)) {
                return Some(ToInt(f))
            }
            let n = Num(v)
            if (!n.isNaN()) {
                return Some(ToInt(n))
            }
        }
        _default
    }

    /** safeNumberOmitZero: a numeric read that answers undefined for a zero/empty value. */
    public open func safeNumberOmitZero(o: Any, k: Any, _default: ?Float64): ?Float64 {
        let raw = SafeValue(o, k)
        if (let Some(s) <- (raw as String)) {
            let kept = this.omitZero(Some(s))
            if (kept.isSome()) {
                return Some(ParseFloat(kept.getOrThrow()))
            }
            return _default
        }
        if (let Some(n) <- (raw as Float64)) {
            if (n == 0.0) { return _default }
            return Some(n)
        }
        if (let Some(n2) <- (raw as Int64)) {
            if (n2 == 0) { return _default }
            return Some(Float64(n2))
        }
        _default
    }

    public open func requireValue(value: Any, message: ?String): Any {
        if (IsNull(value)) {
            let msg = message ?? "value is required"
            throw ArgumentsRequired("${this.id} ${msg}")
        }
        value
    }

    public open func handleMaxEntriesPerRequestAndParams(method: String, maxEntriesPerRequest: ?Int64, params: Dict): (Int64, Dict) {
        let maxEntriesPerRequestDefault: Float64 = if (let Some(m) <- maxEntriesPerRequest) { Float64(m) } else { 1000.0 }
        this.handleOptionIntegerAndParams(params, method, "maxEntriesPerRequest", maxEntriesPerRequestDefault)
    }

    public open func removeRepeatedElementsFromArray(input: ArrayList<Any>, fallbackToTimestamp: Bool): ArrayList<Any> {
        let uniqueDic = Dict()
        let uniqueResult = ArrayList<Any>()
        for (i in 0..input.size) {
            let entry = input[i]
            var uniqValue = this.safeString(entry, "id", None)
            if (fallbackToTimestamp) {
                uniqValue = this.safeStringN(entry, ArrayList<Any>(["id", "timestamp", Int64(0)]), None)
            }
            if (let Some(uv) <- uniqValue) {
                if (!uniqueDic.contains(uv)) {
                    uniqueDic.add(uv, 1)
                    uniqueResult.add(entry)
                }
            }
        }
        if (uniqueResult.size > 0) {
            return uniqueResult
        }
        input
    }

    public open func sortCursorPaginatedResult(result: ArrayList<Any>): ArrayList<Any> {
        let first = this.safeDict(result, 0, None)
        if (let Some(f) <- first) {
            if (f.contains("timestamp")) {
                return this.sortBy(result, "timestamp", true, 0, -1.0)
            }
            if (f.contains("id")) {
                return this.sortBy(result, "id", true, 0, -1.0)
            }
        }
        result
    }

    func anyListOfDicts(rows: ArrayList<Dict>): ArrayList<Any> {
        let out = ArrayList<Any>()
        for (r in rows) {
            out.add(r)
        }
        out
    }

    /** Dispatch a `(first, since, limit, params)` unified list method by name. */
    func callUnifiedList4(method: String, symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Any> {
        if (method == "fetchTrades") { return this.anyListOfDicts(this.fetchTrades(symbol ?? "", since, limit, params).get()) }
        if (method == "fetchMyTrades") { return this.anyListOfDicts(this.fetchMyTrades(symbol, since, limit, params).get()) }
        if (method == "fetchOrders") { return this.anyListOfDicts(this.fetchOrders(symbol, since, limit, params).get()) }
        if (method == "fetchClosedOrders") { return this.anyListOfDicts(this.fetchClosedOrders(symbol, since, limit, params).get()) }
        if (method == "fetchOpenOrders") { return this.anyListOfDicts(this.fetchOpenOrders(symbol, since, limit, params).get()) }
        if (method == "fetchCanceledOrders") { return this.anyListOfDicts(this.fetchCanceledOrders(symbol, since, limit, params).get()) }
        if (method == "fetchCanceledAndClosedOrders") { return this.anyListOfDicts(this.fetchCanceledAndClosedOrders(symbol, since, limit, params).get()) }
        if (method == "fetchDeposits") { return this.anyListOfDicts(this.fetchDeposits(symbol, since, limit, params).get()) }
        if (method == "fetchWithdrawals") { return this.anyListOfDicts(this.fetchWithdrawals(symbol, since, limit, params).get()) }
        if (method == "fetchTransfers") { return this.anyListOfDicts(this.fetchTransfers(symbol, since, limit, params).get()) }
        if (method == "fetchLedger") { return this.anyListOfDicts(this.fetchLedger(symbol, since, limit, params).get()) }
        if (method == "fetchFundingRateHistory") { return this.anyListOfDicts(this.fetchFundingRateHistory(symbol, since, limit, params).get()) }
        if (method == "fetchFundingHistory") { return this.anyListOfDicts(this.fetchFundingHistory(symbol, since, limit, params).get()) }
        if (method == "fetchLiquidations") { return this.anyListOfDicts(this.fetchLiquidations(symbol ?? "", since, limit, params).get()) }
        if (method == "fetchOpenInterestHistory") { return this.anyListOfDicts(this.fetchOpenInterestHistory(symbol ?? "", "1m", since, limit, params).get()) }
        throw NotSupported("${this.id} pagination method '${method}' is not supported")
    }

    /** Dispatch a `(symbol, timeframe, since, limit, params)` unified list method by name. */
    func callUnifiedList5(method: String, symbol: ?String, timeframe: ?String, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Any> {
        if (method == "fetchOHLCV") {
            let rows = this.fetchOHLCV(symbol ?? "", timeframe ?? "1m", since, limit, params).get()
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
            return out
        }
        if (method == "fetchOpenInterestHistory") {
            return this.anyListOfDicts(this.fetchOpenInterestHistory(symbol ?? "", timeframe ?? "1m", since, limit, params).get())
        }
        return this.callUnifiedList4(method, symbol, since, limit, params)
    }

    public open func safeDeterministicCall(method: String, symbol: ?String, since: ?Int64, limit: ?Int64, timeframe: ?String, params: Dict): Future<ArrayList<Any>> {
        return spawn {
            let res = this.handleOptionIntegerAndParams(params, method, "maxRetries", 3.0)
            let maxRetriesOption = res[0]
            let paramsMaxRetries = res[1]
            var errors: Int64 = 0
            while (errors <= maxRetriesOption) {
                try {
                    var hasTimeframe = false
                    if (let Some(tf) <- timeframe) {
                        hasTimeframe = tf.size > 0
                    }
                    if (hasTimeframe && method != "fetchFundingRateHistory" && method != "fetchLiquidations" && method != "fetchFundingHistory") {
                        return this.callUnifiedList5(method, symbol, timeframe, since, limit, paramsMaxRetries)
                    }
                    return this.callUnifiedList4(method, symbol, since, limit, paramsMaxRetries)
                } catch (e: Exception) {
                    if (e is RateLimitExceeded) {
                        throw e
                    }
                    errors += 1
                    if (errors > maxRetriesOption) {
                        throw e
                    }
                }
            }
            ArrayList<Any>()
        }
    }

    /** fetchPaginatedCallDeterministic: cursor-free fixed-step pagination over `fetchOHLCV` etc. */
    public open func fetchPaginatedCallDeterministic(method: String, symbol: ?String, since: ?Int64, limit: ?Int64, timeframe: ?String, params: Dict, maxEntriesPerRequest: ?Int64): Future<ArrayList<Any>> {
        return spawn {
            let p1 = this.handleOptionIntegerAndParams(params, method, "paginationCalls", 10.0)
            let maxCallsLimit = p1[0]
            let paramsPaginationCalls = p1[1]
            let p2 = this.handleMaxEntriesPerRequestAndParams(method, maxEntriesPerRequest, paramsPaginationCalls)
            let maxEntriesPerRequestOption = p2[0]
            let paramsMaxEntriesPerRequest = p2[1]
            let paramsOmitted = this.omit(paramsMaxEntriesPerRequest, "paginationDirection")
            let current = this.milliseconds()
            let time = this.parseTimeframe(timeframe) * 1000
            let step = time * maxEntriesPerRequestOption
            let until = this.safeInteger2(paramsOmitted, "until", "till", None)
            var firstSince: Int64 = current - (maxCallsLimit * step) - 1
            if (let Some(s) <- since) {
                if (until.isSome()) {
                    firstSince = s
                } else if (firstSince < s) {
                    firstSince = s
                }
            } else if (firstSince < 1241440531000) {
                firstSince = 1241440531000
            }
            if (let Some(u) <- until) {
                if (since.isNone()) {
                    throw ArgumentsRequired("${this.id} fetchPaginatedCallDeterministic() requires a since argument when until is set")
                }
                let gap = u - since.getOrThrow()
                let requiredCalls = (gap + step - 1) / step
                if (requiredCalls > maxCallsLimit) {
                    throw BadRequest("${this.id} the number of required calls is greater than the max number of calls allowed, either increase the paginationCalls or decrease the since-until gap. Current paginationCalls limit is ${maxCallsLimit} required calls is ${requiredCalls}")
                }
            }
            let windowSize = current - firstSince
            let results = ArrayList<Any>()
            var i: Int64 = 0
            while (i < maxCallsLimit) {
                let pageOffset = (i * (step - 1)) - windowSize
                let currentSince = pageOffset + current
                if (let Some(u) <- until) {
                    if (currentSince >= u) { break }
                }
                if (currentSince >= current) { break }
                let part = this.safeDeterministicCall(method, symbol, currentSince, maxEntriesPerRequestOption, timeframe, paramsOmitted).get()
                for (row in part) {
                    results.add(row)
                }
                i += 1
            }
            let uniqueResults = this.removeRepeatedElementsFromArray(results, true)
            let key: Any = if (method == "fetchOHLCV") { Int64(0) } else { "timestamp" }
            this.filterBySinceLimit(this.sortBy(uniqueResults, key, false, 0, 1.0), since, limit, key, false)
        }
    }
    /** TS safeStringList: a string value becomes a one-element list, a list value is returned as-is. */
    public open func safeStringList(o: Any, keys: ArrayList<Any>): ?ArrayList<String> {
        let str = this.safeStringN(o, keys, None)
        if (let Some(s) <- str) {
            return Some(ArrayList<String>([s]))
        }
        let found = this.safeListN(o, keys, None)
        if (let Some(list) <- found) {
            let out = ArrayList<String>()
            for (i in 0..list.size) {
                let item = list[i]
                if (let Some(s) <- (item as String)) {
                    out.add(s)
                } else if (let Some(f) <- (item as Float64)) {
                    out.add(AnyToStr(f))
                } else if (let Some(k) <- (item as Int64)) {
                    out.add(AnyToStr(k))
                }
            }
            return Some(out)
        }
        None
    }

    /** loadTimeDifference: server-clock offset in ms stored at options.timeDifference. */
    public open func loadTimeDifference(params: Dict): Future<Int64> {
        return spawn {
            let serverTime = this.fetchTime(params).get()
            let after = this.milliseconds()
            if (let Some(st) <- serverTime) {
                let diff = after - st
                this.options.add("timeDifference", diff)
                return diff
            }
            throw ExchangeError("${this.id} loadTimeDifference() missing serverTime")
        }
    }

    public open func safeStringLower(o: Any, k: Any, _default: ?String): ?String {
        let v = this.safeString(o, k, None)
        if (let Some(s) <- v) { return Some(s.toAsciiLower()) }
        _default
    }

    public open func safeStringLower2(o: Any, k1: Any, k2: Any, _default: ?String): ?String {
        let v = this.safeString2(o, k1, k2, None)
        if (let Some(s) <- v) { return Some(s.toAsciiLower()) }
        _default
    }

    /** decimalToPrecision: the runtime implementation behind the *ToPrecision family. */
    public open func decimalToPrecision(x: Any, roundingMode: Any, numDecimals: Any, countMode: Any, paddingMode: Any): ?String {
        DecimalToPrecision(x, ToInt(Num(roundingMode)), numDecimals, ToInt(Num(countMode)), ToInt(Num(paddingMode)))
    }

    public open func safeStringUpper(o: Any, k: Any, _default: ?String): ?String {
        let v = this.safeString(o, k, None)
        if (let Some(s) <- v) { return Some(s.toAsciiUpper()) }
        _default
    }

    public open func safeInteger(o: Any, k: Any, _default: ?Float64): ?Int64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return _default.map({ __x => ToInt(__x) }) }
        let n = Num(v)
        if (n.isNaN()) { return _default.map({ __x => ToInt(__x) }) }
        Some(ToInt(n))
    }

    public open func safeInteger(o: Any, k: Any, _default: Float64): Int64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return ToInt(_default) }
        let n = Num(v)
        if (n.isNaN()) { return ToInt(_default) }
        ToInt(n)
    }

    public open func safeIntegerProduct(o: Any, k: Any, factor: Float64, _default: ?Int64): ?Int64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return _default }
        let n = Num(v)
        if (n.isNaN()) { return _default }
        Some(ToInt(n * factor))
    }

    public open func safeTimestamp(o: Any, k: Any, _default: ?Int64): ?Int64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return _default }
        let n = Num(v)
        if (n.isNaN()) { return _default }
        Some(ToInt(n * 1000.0))
    }

    public open func safeTimestamp(o: Any, k: Any, _default: Int64): Int64 {
        let v = this.safeTimestamp(o, k, None)
        if (let Some(n) <- v) { return n }
        _default
    }

    public open func safeNumber(o: Any, k: Any, _default: ?Float64): ?Float64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return _default }
        let n = Num(v)
        if (n.isNaN()) { return _default }
        Some(n)
    }

    public open func safeNumber(o: Any, k: Any, _default: Float64): Float64 {
        let v = SafeValue(o, k)
        if (IsNull(v) || v is Option<Any>) { return _default }
        let n = Num(v)
        if (n.isNaN()) { return _default }
        n
    }

    public open func safeDict(o: Any, k: Any, _default: ?Dict): ?Dict {
        let v = SafeValue(o, k)
        if (let Some(d) <- (v as Dict)) { return d }
        _default
    }

    public open func safeDict(o: Any, k: Any, _default: Dict): Dict {
        let v = SafeValue(o, k)
        if (let Some(d) <- (v as Dict)) { return d }
        _default
    }

    public open func safeList(o: Any, k: Any, _default: ?ArrayList<Any>): ?ArrayList<Any> {
        let v = SafeValue(o, k)
        if (let Some(l) <- (v as ArrayList<Any>)) { return l }
        if (let Some(like) <- (v as WsArrayLike)) { return like.items() }
        if (let Some(l) <- (v as ArrayList<String>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<Dict>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<Int64>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<Float64>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<Bool>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<ArrayList<String>>)) { return AnyList(l) }
        if (let Some(l) <- (v as ArrayList<ArrayList<Any>>)) { return AnyList(l) }
        _default
    }

    public open func safeList(o: Any, k: Any, _default: ArrayList<Any>): ArrayList<Any> {
        let resolved = this.safeList(o, k, Some(_default))
        if (let Some(l) <- resolved) { return l }
        _default
    }

    public open func parseNumber(value: Any, d: ?Float64): Float64 {
        if (let Some(s) <- (value as String)) {
            let parsed = ParseFloat(s)
            if (!parsed.isNaN()) { return parsed }
        }
        if (IsNull(value)) {
            if (let Some(fallback) <- d) { return fallback }
            return Float64.NaN
        }
        Num(value)
    }

    /** numberToString: expands scientific notation for numbers (TS number.ts); strings pass through; undefined stays None. */
    public open func numberToString(x: Any): ?String {
        if (IsNull(x)) { return None }
        if (let Some(opt) <- (x as Option<Float64>)) {
            if (let Some(n) <- opt) { return Some(ExpandScientificString(FloatStr(n))) }
            return None
        }
        if (let Some(n) <- (x as Float64)) { return Some(ExpandScientificString(FloatStr(n))) }
        if (let Some(optInt) <- (x as Option<Int64>)) {
            if (let Some(n) <- optInt) { return Some(n.toString()) }
            return None
        }
        if (let Some(n) <- (x as Int64)) { return Some(n.toString()) }
        if (let Some(s) <- (x as String)) { return Some(s) }
        if (let Some(optStr) <- (x as Option<String>)) {
            if (let Some(s) <- optStr) { return Some(s) }
            return None
        }
        Some(AnyToStr(x))
    }

    // -----------------------------------------------------------------------
    // time (real)
    // -----------------------------------------------------------------------

    public open func milliseconds(): Int64 {
        Now()
    }

    public open func seconds(): Int64 {
        Now() / 1000
    }

    public open func iso8601(x: Any): ?String {
        let maxMs: Int64 = 8640000000000000
        var ts: ?Int64 = None
        if (let Some(n) <- (x as Int64)) {
            ts = Some(n)
        } else if (let Some(f) <- (x as Float64)) {
            if (!f.isNaN() && !f.isInf() && f >= 0.0 && f <= 8640000000000000.0) {
                ts = Some(ToInt(f))
            }
        } else if (let Some(s) <- (x as String)) {
            let bytes = s.toArray()
            if (bytes.size > 0) {
                var allDigits = true
                for (b in bytes) {
                    if (b < b'0' || b > b'9') {
                        allDigits = false
                        break
                    }
                }
                if (allDigits) {
                    var start = 0
                    while (start < bytes.size - 1 && bytes[start] == b'0') {
                        start += 1
                    }
                    let digits = if (start > 0) { s[start..s.size] } else { s }
                    if (digits.size <= 16) {
                        let value = Int64.parse(digits)
                        if (value <= maxMs) {
                            ts = Some(value)
                        }
                    }
                }
            }
        }
        if (let Some(v) <- ts) {
            if (v < 0 || v > maxMs) {
                return None
            }
            return Some(Iso8601(v))
        }
        None
    }

    public open func parseDate(x: Any): ?Int64 {
        if (let Some(s) <- (x as String)) {
            return Parse8601(s)
        }
        if (let Some(n) <- (x as Int64)) { return Some(n) }
        if (let Some(n) <- (x as Float64)) { return Some(ToInt(n)) }
        None
    }

    /** `'1m' -> 60`, `'1h' -> 3600`, ... seconds per timeframe unit (TS parseTimeframe). */
    public open func parseTimeframe(timeframe: ?String): Int64 {
        if (timeframe.isNone()) {
            throw NotSupported("timeframe is required")
        }
        let tf = timeframe.getOrThrow()
        if (tf.size < 2) {
            throw NotSupported("timeframe unit ${tf} is not supported")
        }
        let amount = ParseFloat(tf[0..tf.size - 1])
        let unit = tf.charAt(tf.size - 1)
        let scale: Float64 = match (unit) {
            case "s" => 1.0
            case "m" => 60.0
            case "h" => 3600.0
            case "d" => 86400.0
            case "w" => 604800.0
            case "M" => 2592000.0
            case "y" => 31536000.0
            case _ => throw NotSupported("timeframe unit ${unit} is not supported")
        }
        ToInt(amount * scale)
    }

    public open func incrementingNonce(): Int64 {
        let currentNonce = this.nonce()
        this.lockLastNonce()
        let lastNonce = this.safeInteger(this.options, "lastNonce", 0.0)
        let result = if (currentNonce > lastNonce) { currentNonce } else { lastNonce + 1 }
        this.options.add("lastNonce", result)
        this.unlockLastNonce()
        result
    }

    // -----------------------------------------------------------------------
    // small collection helpers (real)
    // -----------------------------------------------------------------------

    public open func inArray(x: Any, arr: ArrayList<Any>): Bool {
        arr.containsAny(x)
    }

    public open func sum(xs: ArrayList<Any>): Float64 {
        var total: Float64 = 0.0
        for (x in xs) {
            total += Num(x)
        }
        total
    }

    public open func arrayConcat(a: ArrayList<Any>, b: ArrayList<Any>): ArrayList<Any> {
        a.jsConcat(b)
    }

    public open func toArray(x: Any): ArrayList<Any> {
        if (IsNull(x)) { return ArrayList<Any>() }
        if (let Some(like) <- (x as WsArrayLike)) { return like.items() }
        if (let Some(d) <- (x as Dict)) { return d.values() }
        AsArr(x)
    }

    public open func filterBy(objects: Any, key: String, value: Any, out: ArrayList<Any>): ArrayList<Any> {
        let src = AsArr(objects)
        for (o in src) {
            if (Eq(Prop(o, key), value)) {
                out.add(o)
            }
        }
        out
    }

    public open func groupBy(x: Any, k: String, out: Dict): Dict {
        for (o in this.toValues(x)) {
            let key = AnyToStr(Prop(o, k))
            let bucket = out.get(key)
            if (bucket.isSome() && bucket.getOrThrow() is ArrayList<Any>) {
                AsArr(bucket.getOrThrow()).add(o)
            } else {
                let list = ArrayList<Any>()
                list.add(o)
                out.add(key, list)
            }
        }
        out
    }

    /** TS `values (x)`: a list's elements or a dict's values, as one list. */
    public open func toValues(x: Any): ArrayList<Any> {
        if (let Some(list) <- (x as ArrayList<Any>)) { return list }
        if (let Some(like) <- (x as WsArrayLike)) { return like.items() }
        if (let Some(d) <- (x as Dict)) { return d.values() }
        ArrayList<Any>()
    }

    public open func indexBy(x: Any, k: Any, out: Dict): Dict {
        let keyName = AnyToStr(k)
        for (o in this.toValues(x)) {
            // TS `if (k in v) out[v[k]] = v`: rows without the key are skipped.
            if (let Some(d) <- (o as Dict)) {
                if (d.contains(keyName)) {
                    out.add(AnyToStr(d.jsGet(keyName)), o)
                }
            } else if (let Some(row) <- (o as ArrayList<Any>)) {
                if (let Some(idx) <- arrayIndexKey(k, row.size)) {
                    out.add(AnyToStr(row[idx]), o)
                }
            }
        }
        out
    }

    // -----------------------------------------------------------------------
    // structure helpers — TRANSPILE-ME: replace with the below-marker base IR
    // printout once the driver grows a base tier; these pass-throughs keep the
    // unified shapes and defaults honest in the meantime.
    // -----------------------------------------------------------------------

    public open func account(): Dict {
        Dict([("free", NULL), ("used", NULL), ("total", NULL)])
    }

    /** TS safeBalance: derives free/used/total/debt per currency and parses numbers. */
    public open func safeBalance(balance: Dict): Dict {
        let balances = this.omit(balance, ArrayList<String>(["info", "timestamp", "datetime", "free", "used", "total"]))
        let codes = balances.keys()
        let freeBalance = Dict()
        let usedBalance = Dict()
        let totalBalance = Dict()
        let debtBalance = Dict()
        for (code in codes) {
            let entryValue = balances.jsGet(code)
            var total = this.safeString(entryValue, "total", None)
            var free = this.safeString(entryValue, "free", None)
            var used = this.safeString(entryValue, "used", None)
            let debt = this.safeString(entryValue, "debt", None)
            if (total.isNone() && free.isSome() && used.isSome()) {
                total = Precise.stringAdd(free, used)
            }
            if (free.isNone() && total.isSome() && used.isSome()) {
                free = Precise.stringSub(total, used)
            }
            if (used.isNone() && total.isSome() && free.isSome()) {
                used = Precise.stringSub(total, free)
            }
            freeBalance.add(code, OptToAny(this.parseNumberOpt(OptToAny(free))))
            usedBalance.add(code, OptToAny(this.parseNumberOpt(OptToAny(used))))
            totalBalance.add(code, OptToAny(this.parseNumberOpt(OptToAny(total))))
            let entry = Dict([("free", freeBalance.jsGet(code)), ("used", usedBalance.jsGet(code)), ("total", totalBalance.jsGet(code))])
            if (let Some(dbt) <- debt) {
                debtBalance.add(code, OptToAny(this.parseNumberOpt(dbt)))
                entry.add("debt", debtBalance.jsGet(code))
            }
            let baseEntry: Any = if (let Some(d) <- (entryValue as Dict)) { d } else { Dict() }
            balance.add(code, this.`extend`(baseEntry, entry))
        }
        balance.add("free", freeBalance)
        balance.add("used", usedBalance)
        balance.add("total", totalBalance)
        if (debtBalance.keys().size != 0) {
            balance.add("debt", debtBalance)
        }
        balance
    }

    /** TS safeMarketStructure: full default key set + nested precision/limits/marginModes defaults. */
    public open func safeMarketStructure(market: ?Dict): ?Dict {
        let cleanStructure = Dict([
            ("id", NULL), ("lowercaseId", NULL), ("symbol", NULL), ("base", NULL), ("quote", NULL),
            ("settle", NULL), ("baseId", NULL), ("quoteId", NULL), ("settleId", NULL), ("type", NULL),
            ("spot", false), ("margin", NULL), ("swap", false), ("future", false), ("option", false),
            ("index", NULL), ("active", NULL), ("contract", false), ("linear", NULL), ("inverse", NULL),
            ("subType", NULL), ("taker", NULL), ("maker", NULL), ("contractSize", NULL), ("expiry", NULL),
            ("expiryDatetime", NULL), ("strike", NULL), ("optionType", NULL), ("precision", NULL),
            ("limits", NULL), ("marginModes", NULL), ("created", NULL), ("info", NULL)
        ])
        var result: Dict
        if (let Some(m) <- market) {
            result = this.`extend`(cleanStructure, m)
            if (!m.contains("precision")) {
                result.add("precision", Dict([("amount", NULL), ("price", NULL), ("cost", NULL), ("base", NULL), ("quote", NULL)]))
            }
            if (!m.contains("limits")) {
                result.add("limits", Dict([
                    ("leverage", Dict([("min", NULL), ("max", NULL)])),
                    ("amount", Dict([("min", NULL), ("max", NULL)])),
                    ("price", Dict([("min", NULL), ("max", NULL)])),
                    ("cost", Dict([("min", NULL), ("max", NULL)]))]))
            }
            if (!m.contains("marginModes")) {
                result.add("marginModes", Dict([("cross", NULL), ("isolated", NULL)]))
            }
        } else {
            result = Dict(cleanStructure)
            result.add("precision", Dict([("amount", NULL), ("price", NULL), ("cost", NULL), ("base", NULL), ("quote", NULL)]))
            result.add("limits", Dict([
                ("leverage", Dict([("min", NULL), ("max", NULL)])),
                ("amount", Dict([("min", NULL), ("max", NULL)])),
                ("price", Dict([("min", NULL), ("max", NULL)])),
                ("cost", Dict([("min", NULL), ("max", NULL)]))]))
            result.add("marginModes", Dict([("cross", NULL), ("isolated", NULL)]))
        }
        if (this.safeBool(result, "spot", false)) {
            if (!(result.jsGet("contract") is Bool)) { result.add("contract", false) }
            if (!(result.jsGet("swap") is Bool)) { result.add("swap", false) }
            if (!(result.jsGet("future") is Bool)) { result.add("future", false) }
            if (!(result.jsGet("option") is Bool)) { result.add("option", false) }
            if (!(result.jsGet("index") is Bool)) { result.add("index", false) }
        }
        Some(result)
    }

    /** markets_by_id values are lists of markets (TS shape); a plain dict is wrapped as a list. */
    func marketsByIdListOf(byId: Dict, key: String): ?ArrayList<Any> {
        if (let Some(list) <- (byId.jsGet(key) as ArrayList<Any>)) {
            return Some(list)
        }
        if (let Some(found) <- DictGetDict(byId, key)) {
            let one = ArrayList<Any>()
            one.add(found)
            return Some(one)
        }
        None
    }

    /** TS safeMarket: market table lookup with marketType disambiguation and delimiter synthesis. */
    public open func safeMarket(marketId: ?String, market: ?Dict, delimiter: ?String, marketType: ?String): Dict {
        if (marketId.isNone() && market.isSome()) {
            return market.getOrThrow()
        }
        if (let Some(id) <- marketId) {
            var markets: ?ArrayList<Any> = None
            if (let Some(byId) <- this.markets_by_id) {
                if (let Some(list) <- (byId.jsGet(id) as ArrayList<Any>)) {
                    markets = Some(list)
                } else if (byId.contains(id)) {
                    markets = Some(ArrayList<Any>())
                }
            }
            if (let Some(ms) <- markets) {
                if (ms.size == 1) {
                    return AsDict(ms[0])
                }
                if (marketType.isNone() && market.isNone()) {
                    throw ArgumentsRequired("${this.id} safeMarket() requires a fourth argument for ${id} to disambiguate between different markets with the same market id")
                }
                let marketTypeResolved: String = if (let Some(mt) <- marketType) { mt } else { this.safeString(market, "type", "") }
                for (i in 0..ms.size) {
                    if (let Some(currentMarket) <- (ms[i] as Dict)) {
                        if (this.safeBool(currentMarket, marketTypeResolved, false)) {
                            return currentMarket
                        }
                    }
                }
            } else if (let Some(delim) <- delimiter) {
                if (delim.size > 0) {
                    let parts = id.jsSplit(delim)
                    let result = this.safeMarketStructure(Some(Dict([("symbol", id), ("marketId", id)]))).getOrThrow()
                    if (parts.size == 2) {
                        let baseId = parts[0]
                        let quoteId = parts[1]
                        let baseCode = this.safeCurrencyCode(Some(baseId), None)
                        let quoteCode = this.safeCurrencyCode(Some(quoteId), None)
                        result.add("baseId", baseId)
                        result.add("quoteId", quoteId)
                        if (let Some(b) <- baseCode) { result.add("base", b) }
                        if (let Some(q) <- quoteCode) { result.add("quote", q) }
                        if (baseCode.isSome() && quoteCode.isSome()) {
                            result.add("symbol", baseCode.getOrThrow() + "/" + quoteCode.getOrThrow())
                        }
                    }
                    return result
                }
            }
        }
        if (let Some(m) <- market) {
            return m
        }
        let emptyMarket = this.safeMarketStructure(Some(Dict([("symbol", (marketId ?? NULL)), ("marketId", (marketId ?? NULL))])))
        if (emptyMarket.isNone()) {
            throw ExchangeError("${this.id} safeMarket() failed to build market structure")
        }
        emptyMarket.getOrThrow()
    }

    public open func market(symbol: ?String): Dict {
        if (let Some(s) <- symbol) {
            if (let Some(markets) <- this.markets) {
                if (markets.contains(s)) {
                    if (let Some(found) <- DictGetDict(markets, s)) {
                        return found
                    }
                }
            }
            if (let Some(byId) <- this.markets_by_id) {
                if (let Some(list) <- this.marketsByIdListOf(byId, s)) {
                    if (list.size > 0) {
                        let defaultType = this.safeString2(this.options, "defaultType", "defaultSubType", "spot")
                        let typeName = defaultType
                        for (i in 0..list.size) {
                            if (let Some(m) <- (list[i] as Dict)) {
                                if (this.safeBool(m, typeName, false)) {
                                    return m
                                }
                            }
                        }
                        if (let Some(first) <- (list[0] as Dict)) {
                            return first
                        }
                    }
                }
            }
            if (s.endsWith("-C") || s.endsWith("-P") || s.startsWith("C-") || s.startsWith("P-")) {
                return this.createExpiredOptionMarket(s)
            }
            throw BadSymbol("${this.id} does not have market symbol ${s}")
        }
        throw BadSymbol("${this.id} market() requires a symbol")
    }

    /** Build a synthetic market for an expired option symbol (TS createExpiredOptionMarket). */
    public open func createExpiredOptionMarket(symbol: String): Dict {
        throw NotSupported("${this.id} createExpiredOptionMarket() is not supported yet")
    }

    public open func currency(code: ?String): Dict {
        if (code.isNone()) {
            throw ArgumentsRequired("${this.id} currency() requires a code argument")
        }
        let codeValue = code.getOrThrow()
        if (this.currencies.size == 0) {
            throw ExchangeError("${this.id} currencies not loaded")
        }
        if (this.currencies.contains(codeValue)) {
            return AsDict(this.currencies.jsGet(codeValue))
        }
        if (let Some(byId) <- this.currencies_by_id) {
            if (byId.contains(codeValue)) {
                return AsDict(byId.jsGet(codeValue))
            }
        }
        throw ExchangeError("${this.id} does not have currency code ${codeValue}")
    }

    public open func safeSymbol(marketId: ?String, market: ?Dict, delimiter: ?String, marketType: ?String): String {
        let marketResolved = this.safeMarket(marketId, market, delimiter, marketType)
        this.safeString(marketResolved, "symbol", "")
    }

    public open func safeCurrencyCode(currencyId: ?String, currency: ?Dict): ?String {
        if (currencyId.isNone()) {
            return this.safeString(currency, "code", None)
        }
        let id = currencyId.getOrThrow()
        if (let Some(byId) <- this.currencies_by_id) {
            if (let Some(cached) <- DictGetDict(byId, id)) {
                return this.safeString(cached, "code", None)
            }
        }
        let code = this.commonCurrencyCode(id.toAsciiUpper())
        if (code.size == 0) { return None }
        Some(code)
    }

    public open func currencyToPrecision(code: ?String, fee: Any, networkCode: ?String): ?String {
        if (code.isNone()) {
            throw ArgumentsRequired("${this.id} currencyToPrecision() requires a code argument")
        }
        let codeValue = code.getOrThrow()
        let currency = this.safeDict(this.currencies, codeValue, Dict())
        var precision = SafeValue(currency, "precision")
        if (let Some(nc) <- networkCode) {
            let networks = this.safeDict(currency, "networks", Dict())
            let networkItem = this.safeDict(networks, nc, Dict())
            let networkPrecision = SafeValue(networkItem, "precision")
            if (!IsNull(networkPrecision)) {
                precision = networkPrecision
            }
        }
        if (IsNull(precision)) {
            if (let Some(s) <- (fee as String)) { return Some(s) }
            return this.numberToString(fee)
        }
        let roundingMode = this.safeInteger(this.options, "currencyToPrecisionRoundingMode", Float64(ROUND))
        let mode = this.precisionMode ?? DECIMAL_PLACES
        let padding = this.paddingMode ?? NO_PADDING
        this.decimalToPrecision(fee, roundingMode, precision, mode, padding)
    }

    public open func isTickPrecision(): Bool {
        (this.precisionMode ?? DECIMAL_PLACES) == TICK_SIZE
    }

    /** TS `parseNumber (value)`: parse a string/number, answer None where TS answers undefined. */
    public open func parseNumberOpt(value: Any): ?Float64 {
        if (IsNull(value)) { return None }
        if (let Some(s) <- (value as String)) {
            let parsed = ParseFloat(s)
            if (parsed.isNaN()) { return None }
            return Some(parsed)
        }
        if (let Some(n) <- (value as Float64)) { return Some(n) }
        if (let Some(i) <- (value as Int64)) { return Some(Float64(i)) }
        if (let Some(b) <- (value as Bool)) {
            if (b) { return Some(1.0) }
            return Some(0.0)
        }
        None
    }

    /** safeTicker: normalises the OHLCV slots of a raw ticker (the TS base `safeTicker`). */
    public open func safeTicker(ticker: Dict, market: ?Dict): Dict {
        var open: ?String = this.omitZero(this.safeString(ticker, "open", None))
        var close: ?String = this.omitZero(this.safeString2(ticker, "close", "last", None))
        var change: ?String = this.safeString(ticker, "change", None)
        var percentage: ?String = this.omitZero(this.safeString(ticker, "percentage", None))
        var average: ?String = this.omitZero(this.safeString(ticker, "average", None))
        var vwap: ?String = this.safeString(ticker, "vwap", None)
        let baseVolume: ?String = this.safeString(ticker, "baseVolume", None)
        let quoteVolume: ?String = this.safeString(ticker, "quoteVolume", None)
        if (vwap.isNone() && baseVolume.isSome() && quoteVolume.isSome()) {
            vwap = Precise.stringDiv(this.omitZero(quoteVolume), baseVolume, 18)
        }
        if (change.isSome()) {
            if (close.isNone() && average.isSome()) {
                close = Precise.stringAdd(average, Precise.stringDiv(change, Option<String>.Some("2"), 18))
            }
            if (open.isNone() && close.isSome()) {
                open = Precise.stringSub(close, change)
            }
        } else if (percentage.isSome()) {
            if (close.isNone() && average.isSome()) {
                let openAddClose = Precise.stringMul(average, Option<String>.Some("2"))
                let denominator = Precise.stringAdd(Option<String>.Some("2"), Precise.stringDiv(percentage, Option<String>.Some("100"), 18))
                let calcOpen = if (open.isSome()) { open } else { Precise.stringDiv(openAddClose, denominator, 18) }
                close = Precise.stringMul(calcOpen, Precise.stringAdd(Option<String>.Some("1"), Precise.stringDiv(percentage, Option<String>.Some("100"), 18)))
            }
            if (open.isNone() && close.isSome()) {
                open = Precise.stringDiv(close, Precise.stringAdd(Option<String>.Some("1"), Precise.stringDiv(percentage, Option<String>.Some("100"), 18)), 18)
            }
        }
        if (change.isNone()) {
            if (close.isSome() && open.isSome()) {
                change = Precise.stringSub(close, open)
            } else if (close.isSome() && percentage.isSome()) {
                change = Precise.stringMul(Precise.stringDiv(percentage, Option<String>.Some("100"), 18), Precise.stringDiv(close, Option<String>.Some("100"), 18))
            } else if (open.isSome() && percentage.isSome()) {
                change = Precise.stringMul(open, Precise.stringDiv(percentage, Option<String>.Some("100"), 18))
            }
        }
        if (open.isSome()) {
            if (percentage.isNone() && change.isSome()) {
                percentage = Precise.stringMul(Precise.stringDiv(change, open, 18), Option<String>.Some("100"))
            }
            if (close.isNone() && change.isSome()) {
                close = Precise.stringAdd(open, change)
            }
            if (close.isNone() && average.isSome()) {
                close = Precise.stringSub(Precise.stringMul(average, Option<String>.Some("2")), open)
            }
            if (average.isNone() && close.isSome()) {
                var precision: Int64 = 18
                if (let Some(m) <- market) {
                    if (this.isTickPrecision()) {
                        let marketPrecision = this.safeDict(m, "precision", None)
                        let precisionPrice = this.safeString(marketPrecision, "price", None)
                        if (let Some(pp) <- precisionPrice) {
                            if (let Some(p) <- this.precisionFromString(Some(pp))) { precision = p }
                        }
                    }
                }
                average = Precise.stringDiv(Precise.stringAdd(open, close), Option<String>.Some("2"), precision)
            }
        }
        let closeParsed: ?Float64 = this.parseNumberOpt(OptToAny(this.omitZero(close)))
        let out = Dict(ticker)
        out.add("bid", OptToAny(this.parseNumberOpt(OptToAny(this.omitZero(this.safeString(ticker, "bid", None))))))
        out.add("bidVolume", OptToAny(this.safeNumber(ticker, "bidVolume", None)))
        out.add("ask", OptToAny(this.parseNumberOpt(OptToAny(this.omitZero(this.safeString(ticker, "ask", None))))))
        out.add("askVolume", OptToAny(this.safeNumber(ticker, "askVolume", None)))
        out.add("high", OptToAny(this.parseNumberOpt(OptToAny(this.omitZero(this.safeString(ticker, "high", None))))))
        out.add("low", OptToAny(this.parseNumberOpt(OptToAny(this.omitZero(this.safeString(ticker, "low", None))))))
        out.add("open", OptToAny(this.parseNumberOpt(OptToAny(this.omitZero(open)))))
        out.add("close", OptToAny(closeParsed))
        out.add("last", OptToAny(closeParsed))
        out.add("change", OptToAny(this.parseNumberOpt(OptToAny(change))))
        out.add("percentage", OptToAny(this.parseNumberOpt(OptToAny(percentage))))
        out.add("average", OptToAny(this.parseNumberOpt(OptToAny(average))))
        out.add("vwap", OptToAny(this.parseNumberOpt(OptToAny(vwap))))
        out.add("baseVolume", OptToAny(this.parseNumberOpt(OptToAny(baseVolume))))
        out.add("quoteVolume", OptToAny(this.parseNumberOpt(OptToAny(quoteVolume))))
        out.add("previousClose", OptToAny(this.safeNumber(ticker, "previousClose", None)))
        out.add("indexPrice", OptToAny(this.safeNumber(ticker, "indexPrice", None)))
        out.add("markPrice", OptToAny(this.safeNumber(ticker, "markPrice", None)))
        out
    }

    /** TS safeTrade: derives cost, normalises fee/fees, parses amount/price/cost to numbers. */
    public open func safeTrade(trade: Dict, market: ?Dict): Dict {
        let marketAny: Any = if (let Some(m) <- market) { m } else { NULL }
        let amount = this.safeString(trade, "amount", None)
        let price = this.safeString(trade, "price", None)
        var cost = this.safeString(trade, "cost", None)
        if (cost.isNone() && price.isSome() && amount.isSome()) {
            let contractSize = this.safeString(marketAny, "contractSize", None)
            if (contractSize.isNone()) {
                cost = Precise.stringMul(price, amount)
            } else {
                let inverse = this.safeBool(marketAny, "inverse", false)
                let multiplyPrice: ?String = if (inverse) { Precise.stringDiv(Option<String>.Some("1"), price, 18) } else { price }
                cost = Precise.stringMul(Precise.stringMul(multiplyPrice, contractSize), amount)
            }
        }
        if (this.safeDict(trade, "fee", None).isNone() && this.safeList(trade, "fees", None).isNone()) {
            trade.add("fee", Dict([("cost", NULL), ("currency", NULL)]))
            trade.add("fees", ArrayList<Any>())
        } else {
            let parsed = this.parsedFeeAndFees(trade)
            trade.add("fee", parsed[0])
            trade.add("fees", parsed[1])
        }
        trade.add("amount", OptToAny(this.parseNumberOpt(OptToAny(amount))))
        trade.add("price", OptToAny(this.parseNumberOpt(OptToAny(price))))
        trade.add("cost", OptToAny(this.parseNumberOpt(OptToAny(cost))))
        trade
    }

    public open func parseFeeNumeric(fee: Dict): Dict {
        let result = this.`extend`(Dict(), fee)
        result.add("cost", OptToAny(this.safeNumber(result, "cost", None)))
        if (result.contains("rate")) {
            result.add("rate", OptToAny(this.safeNumber(result, "rate", None)))
        }
        result
    }

    public open func parsedFeeAndFees(container: Dict): (Dict, ArrayList<Any>) {
        let parsedFees = ArrayList<Any>()
        var fee = this.safeDict(container, "fee", None)
        let feeDefined = fee.isSome()
        let feesDefined = this.safeList(container, "fees", None).isSome()
        if (!feeDefined && !feesDefined) {
            return (Dict([("cost", NULL), ("currency", NULL)]), parsedFees)
        }
        if (feeDefined || feesDefined) {
            let feeList = ArrayList<Any>()
            if (let Some(fd) <- fee) {
                let parsedFee = this.parseFeeNumeric(fd)
                fee = Some(parsedFee)
                feeList.add(parsedFee)
            }
            let feesList = this.safeList(container, "fees", feeList)
            let rawFees = this.arrayConcat(feesList, ArrayList<Any>())
            let reducedFees = if (this.reduceFees) { this.reduceFeesByCurrency(rawFees) } else { rawFees }
            let reducedLength = reducedFees.size
            for (i in 0..reducedLength) {
                let parsedFee = this.parseFeeNumeric(AsDict(reducedFees[i]))
                parsedFees.add(parsedFee)
                if (reducedLength == 1) {
                    fee = Some(this.parseFeeNumeric(AsDict(reducedFees[i])))
                }
            }
            if (reducedLength == 0) { fee = None }
        }
        var resultFee: Dict
        if (let Some(fd2) <- fee) {
            resultFee = fd2
        } else {
            resultFee = Dict([("cost", NULL), ("currency", NULL)])
        }
        (this.`extend`(Dict(), resultFee), parsedFees)
    }

    public open func reduceFeesByCurrency(fees: Any): ArrayList<Any> {
        let reduced = Dict()
        let feesList = this.toArray(fees)
        for (i in 0..feesList.size) {
            let fee = feesList[i]
            let code = this.safeString(fee, "currency", None)
            let feeCurrencyCode: String = if (let Some(c) <- code) { c } else { i.toString() }
            let rate = this.safeString(fee, "rate", None)
            let cost = this.safeString(fee, "cost", None)
            if (cost.isNone()) { continue }
            let rates = this.safeDict(reduced, feeCurrencyCode, Dict())
            let rateKey: String = if (let Some(r) <- rate) { r } else { "" }
            if (rates.contains(rateKey)) {
                let previousCost = this.safeString(rates.jsGet(rateKey), "cost", None)
                let summedRateFee = Dict([("currency", OptToAny(code)), ("cost", OptToAny(Precise.stringAdd(previousCost, cost)))])
                if (let Some(r) <- rate) { summedRateFee.add("rate", r) }
                rates.add(rateKey, summedRateFee)
            } else {
                let newRateFee = Dict([("currency", OptToAny(code)), ("cost", cost.getOrThrow())])
                if (let Some(r) <- rate) { newRateFee.add("rate", r) }
                rates.add(rateKey, newRateFee)
            }
            reduced.add(feeCurrencyCode, rates)
        }
        let result = ArrayList<Any>()
        for (feeKey in reduced.keys()) {
            if (let Some(feeValue) <- (reduced.jsGet(feeKey) as Dict)) {
                for (rk in feeValue.keys()) {
                    result.add(feeValue.jsGet(rk))
                }
            }
        }
        result
    }

    /** TS safeOrder: derives filled/remaining/amount/average/cost, normalises trades and fees. */
    public open func safeOrder(order: Dict, market: ?Dict): Dict {
        let orderDict = order
        let marketAny: Any = if (let Some(m) <- market) { m } else { NULL }
        var amount = this.omitZero(this.safeString(orderDict, "amount", None))
        var remaining = this.safeString(orderDict, "remaining", None)
        var filled = this.safeString(orderDict, "filled", None)
        var cost = this.safeString(orderDict, "cost", None)
        var average = this.omitZero(this.safeString(orderDict, "average", None))
        var price = this.omitZero(this.safeString(orderDict, "price", None))
        var lastTradeTimeTimestamp = this.safeInteger(orderDict, "lastTradeTimestamp", None)
        var symbol = this.safeString(orderDict, "symbol", None)
        var side = this.safeString(orderDict, "side", None)
        let status = this.safeString(orderDict, "status", None)
        let parseFilled = filled.isNone()
        let parseCost = cost.isNone()
        let parseLastTradeTimeTimestamp = lastTradeTimeTimestamp.isNone()
        let fee = this.safeDict(orderDict, "fee", None)
        let parseFee = fee.isNone()
        let parseFees = this.safeList(orderDict, "fees", None).isNone()
        let parseSymbol = symbol.isNone()
        let parseSide = side.isNone()
        let shouldParseFees = parseFee || parseFees
        let tradeFeeCopies = ArrayList<Any>()
        var trades = ArrayList<Any>()
        if (parseFilled || parseCost || shouldParseFees) {
            trades = this.safeList(orderDict, "trades", ArrayList<Any>())
            if (trades.size > 0) {
                let firstTrade = this.safeDict(trades, 0, None)
                var tradesAreParsed = false
                if (let Some(ft) <- firstTrade) {
                    if (ft.contains("info") && ft.contains("id")) { tradesAreParsed = true }
                }
                if (!tradesAreParsed) {
                    let parsedTrades = ArrayList<Any>()
                    for (t in trades) {
                        parsedTrades.add(this.parseTrade(AsDict(t), market))
                    }
                    trades = parsedTrades
                }
                if (trades.size > 0) {
                    if (parseFilled) { filled = Some("0") }
                    if (parseCost) { cost = Some("0") }
                    for (i in 0..trades.size) {
                        let trade = AsDict(trades[i])
                        if (i == 0) {
                            if (parseSymbol) {
                                let ts = this.safeString(trade, "symbol", None)
                                if (let Some(s) <- ts) { orderDict.add("symbol", s) }
                            }
                            if (parseSide) {
                                let ts = this.safeString(trade, "side", None)
                                if (let Some(s) <- ts) { orderDict.add("side", s) }
                            }
                            if (this.safeString(orderDict, "type", None).isNone()) {
                                let tt = this.safeString(trade, "type", None)
                                if (let Some(t) <- tt) { orderDict.add("type", t) }
                            }
                            if (this.safeString(orderDict, "id", None).isNone()) {
                                let ti = this.safeString(trade, "order", None)
                                if (let Some(t) <- ti) { orderDict.add("id", t) }
                            }
                        }
                        let tradeAmount = this.safeString(trade, "amount", None)
                        if (parseFilled && tradeAmount.isSome()) {
                            filled = Precise.stringAdd(filled, tradeAmount)
                        }
                        let tradeCost = this.safeString(trade, "cost", None)
                        if (parseCost && tradeCost.isSome()) {
                            cost = Precise.stringAdd(cost, tradeCost)
                        }
                        if (parseSymbol) { symbol = this.safeString(trade, "symbol", None) }
                        if (parseSide) { side = this.safeString(trade, "side", None) }
                        let tradeTimestamp = this.safeInteger(trade, "timestamp", None)
                        if (parseLastTradeTimeTimestamp && tradeTimestamp.isSome()) {
                            if (lastTradeTimeTimestamp.isNone() || tradeTimestamp.getOrThrow() > lastTradeTimeTimestamp.getOrThrow()) {
                                lastTradeTimeTimestamp = tradeTimestamp
                            }
                        }
                        if (shouldParseFees) {
                            let tradeFees = this.safeList(trade, "fees", None)
                            if (let Some(tfs) <- tradeFees) {
                                for (j in 0..tfs.size) {
                                    tradeFeeCopies.add(this.`extend`(Dict(), this.safeDict(tfs, j, Dict())))
                                }
                            } else {
                                let tradeFee = this.safeDict(trade, "fee", None)
                                if (let Some(tf) <- tradeFee) {
                                    tradeFeeCopies.add(this.`extend`(Dict(), tf))
                                }
                            }
                        }
                    }
                }
            }
        }
        let tradeFeeCount = tradeFeeCopies.size
        if (parseFee && parseFees && tradeFeeCount == 0) {
            orderDict.add("fees", ArrayList<Any>())
        } else if (shouldParseFees) {
            let orderFees = this.safeList(orderDict, "fees", ArrayList<Any>())
            let fees = this.arrayConcat(orderFees, tradeFeeCopies)
            let reducedFees = if (this.reduceFees) { this.reduceFeesByCurrency(fees) } else { fees }
            let reducedLength = reducedFees.size
            let numericFees = ArrayList<Any>()
            for (i in 0..reducedLength) {
                let parsedFee = this.parseFeeNumeric(AsDict(reducedFees[i]))
                numericFees.add(parsedFee)
                if (parseFee && reducedLength == 1) {
                    orderDict.add("fee", this.parseFeeNumeric(AsDict(reducedFees[i])))
                }
            }
            if (!parseFee && reducedLength == 0) {
                if (let Some(f) <- fee) {
                    let feeList = ArrayList<Any>()
                    feeList.add(this.parseFeeNumeric(f))
                    orderDict.add("fees", feeList)
                }
            } else {
                orderDict.add("fees", numericFees)
            }
        }
        if (amount.isNone()) {
            if (filled.isSome() && remaining.isSome()) {
                amount = Precise.stringAdd(filled, remaining)
            } else if (status == Some("closed")) {
                amount = filled
            }
        }
        if (filled.isNone()) {
            if (amount.isSome() && remaining.isSome()) {
                filled = Precise.stringSub(amount, remaining)
            } else if (status == Some("closed") && amount.isSome()) {
                filled = amount
            }
        }
        if (remaining.isNone()) {
            if (amount.isSome() && filled.isSome()) {
                remaining = Precise.stringSub(amount, filled)
            } else if (status == Some("closed")) {
                remaining = Some("0")
            }
        }
        let calculateAverage = average.isNone() && filled.isSome() && cost.isSome() && Precise.stringGt(filled, Option<String>.Some("0"))
        let calculateCost = parseCost && filled.isSome() && (average.isSome() || price.isSome() || calculateAverage)
        if (calculateAverage || calculateCost) {
            let inverse = this.safeBool(marketAny, "inverse", false)
            let contractSize = this.numberToString(Coalesce(SafeValue(marketAny, "contractSize"), 1))
            let filledTimesContractSize = Precise.stringMul(filled, contractSize)
            if (calculateAverage) {
                if (inverse) {
                    average = Precise.stringDiv(filledTimesContractSize, cost, 18)
                } else {
                    average = Precise.stringDiv(cost, filledTimesContractSize, 18)
                }
            }
            if (parseCost && (average.isSome() || price.isSome())) {
                let multiplyPrice: ?String = if (average.isSome()) { average } else { price }
                if (inverse) {
                    cost = Precise.stringDiv(filledTimesContractSize, multiplyPrice, 18)
                } else {
                    cost = Precise.stringMul(filledTimesContractSize, multiplyPrice)
                }
            }
        }
        let orderType = this.safeString(orderDict, "type", None)
        if (orderType == Some("market") && (price.isNone() || Precise.stringEquals(price, Option<String>.Some("0")))) {
            price = average
        }
        let numericTrades = ArrayList<Any>()
        for (i in 0..trades.size) {
            let entry = this.`extend`(Dict(), this.safeDict(trades, i, Dict()))
            entry.add("amount", OptToAny(this.safeNumber(entry, "amount", None)))
            entry.add("price", OptToAny(this.safeNumber(entry, "price", None)))
            entry.add("cost", OptToAny(this.safeNumber(entry, "cost", None)))
            let tradeFee = this.safeDict(entry, "fee", Dict())
            tradeFee.add("cost", OptToAny(this.safeNumber(tradeFee, "cost", None)))
            if (tradeFee.contains("rate")) {
                tradeFee.add("rate", OptToAny(this.safeNumber(tradeFee, "rate", None)))
            }
            let entryFees = this.safeList(entry, "fees", None)
            let numericEntryFees = ArrayList<Any>()
            if (let Some(efs) <- entryFees) {
                for (j in 0..efs.size) {
                    let entryFee = this.`extend`(Dict(), this.safeDict(efs, j, Dict()))
                    entryFee.add("cost", OptToAny(this.safeNumber(entryFee, "cost", None)))
                    numericEntryFees.add(entryFee)
                }
            }
            entry.add("fees", numericEntryFees)
            entry.add("fee", tradeFee)
            numericTrades.add(entry)
        }
        trades = numericTrades
        var timeInForce = this.safeString(orderDict, "timeInForce", None)
        let requestedPostOnly = this.safeBool(orderDict, "postOnly", None)
        var postOnly = requestedPostOnly
        if (timeInForce.isNone()) {
            if (orderType == Some("market") && this.safeString(orderDict, "triggerPrice", None).isNone() && this.safeString(orderDict, "stopLossPrice", None).isNone() && this.safeString(orderDict, "takeProfitPrice", None).isNone()) {
                timeInForce = Some("IOC")
            }
            if (requestedPostOnly == Some(true)) {
                timeInForce = Some("PO")
            }
        } else if (requestedPostOnly.isNone()) {
            postOnly = Some(timeInForce.getOrThrow() == "PO")
        }
        let timestamp = this.safeInteger(orderDict, "timestamp", None)
        let lastUpdateTimestamp = this.safeInteger(orderDict, "lastUpdateTimestamp", None)
        var datetime = this.safeString(orderDict, "datetime", None)
        if (datetime.isNone()) {
            datetime = this.iso8601(OptToAny(timestamp))
        }
        let triggerPrice = OptToAny(this.parseNumberOpt(OptToAny(this.safeString2(orderDict, "triggerPrice", "stopPrice", None))))
        let takeProfitPrice = OptToAny(this.parseNumberOpt(OptToAny(this.safeString(orderDict, "takeProfitPrice", None))))
        let stopLossPrice = OptToAny(this.parseNumberOpt(OptToAny(this.safeString(orderDict, "stopLossPrice", None))))
        let result = Dict([
            ("id", OptToAny(this.safeString(orderDict, "id", None))),
            ("clientOrderId", OptToAny(this.safeString(orderDict, "clientOrderId", None))),
            ("timestamp", OptToAny(timestamp)),
            ("datetime", OptToAny(datetime)),
            ("symbol", OptToAny(symbol)),
            ("type", OptToAny(orderType)),
            ("side", OptToAny(side)),
            ("lastTradeTimestamp", OptToAny(lastTradeTimeTimestamp)),
            ("lastUpdateTimestamp", OptToAny(lastUpdateTimestamp)),
            ("price", OptToAny(this.parseNumberOpt(OptToAny(price)))),
            ("amount", OptToAny(this.parseNumberOpt(OptToAny(amount)))),
            ("cost", OptToAny(this.parseNumberOpt(OptToAny(cost)))),
            ("average", OptToAny(this.parseNumberOpt(OptToAny(average)))),
            ("filled", OptToAny(this.parseNumberOpt(OptToAny(filled)))),
            ("remaining", OptToAny(this.parseNumberOpt(OptToAny(remaining)))),
            ("timeInForce", OptToAny(timeInForce)),
            ("postOnly", OptToAny(postOnly)),
            ("trades", trades),
            ("reduceOnly", OptToAny(this.safeBool(orderDict, "reduceOnly", None))),
            ("stopPrice", triggerPrice),
            ("triggerPrice", triggerPrice),
            ("takeProfitPrice", takeProfitPrice),
            ("stopLossPrice", stopLossPrice),
            ("status", OptToAny(status)),
            ("fee", OptToAny(this.safeDict(orderDict, "fee", None)))
        ])
        this.`extend`(orderDict, result)
    }

    public open func parseTrades(trades: ArrayList<Any>, market: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let tradesArray = this.toArray(trades)
        let result = ArrayList<Dict>()
        for (i in 0..tradesArray.size) {
            let parsed = this.parseTrade(tradesArray[i], market)
            result.add(this.`extend`(parsed, params))
        }
        let sorted = this.sortBy2(AnyList(result), "timestamp", "id", false, Float64(1.0))
        let symbol = this.safeString(market, "symbol", None)
        let filtered = this.filterBySymbolSinceLimit(sorted, symbol, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) { out.add(AsDict(item)) }
        out
    }

    public open func parseTrade(trade: Any, market: ?Dict): Dict {
        AsDict(trade)
    }

    public open func parseOrderBook(orderbook: ?Dict, symbol: ?String, timestamp: ?Int64, bidsKey: String, asksKey: String, priceKey: Any, amountKey: Any, countOrIdKey: Any): WsOrderBook {
        let src = orderbook ?? Dict()
        let bids = this.parseOrderBookBidsAsks(this.safeList(src, bidsKey, ArrayList<Any>()), priceKey, amountKey, countOrIdKey)
        let asks = this.parseOrderBookBidsAsks(this.safeList(src, asksKey, ArrayList<Any>()), priceKey, amountKey, countOrIdKey)
        let bidLevels = ArrayList<Any>()
        for (rowAny in bids) {
            if (let Some(row) <- (rowAny as ArrayList<?Float64>)) {
                let converted = ArrayList<Any>()
                for (v in row) { converted.add(OptToAny(v)) }
                bidLevels.add(converted)
            }
        }
        let askLevels = ArrayList<Any>()
        for (rowAny in asks) {
            if (let Some(row) <- (rowAny as ArrayList<?Float64>)) {
                let converted = ArrayList<Any>()
                for (v in row) { converted.add(OptToAny(v)) }
                askLevels.add(converted)
            }
        }
        let sortedBids = this.sortBy(bidLevels, 0, true, 0, Float64(-1))
        let sortedAsks = this.sortBy(askLevels, 0, false, 0, Float64(1))
        let snapshot = Dict([
            ("symbol", (symbol ?? NULL)),
            ("timestamp", (timestamp ?? NULL)),
            ("datetime", (this.iso8601(OptToAny(timestamp)) ?? NULL)),
            ("nonce", NULL),
            ("bids", sortedBids),
            ("asks", sortedAsks),
        ])
        let book = WsOrderBook()
        book.setup(snapshot, None)
        book
    }

    public open func parseDepositAddresses(addresses: ArrayList<Any>, codes: ?ArrayList<String>, indexed: Bool, params: Dict): ArrayList<Dict> {
        var result = ArrayList<Dict>()
        for (i in 0..addresses.size) {
            let parsed = this.parseDepositAddress(this.safeDict(addresses, i, Dict()), None)
            let address = this.`extend`(parsed, params)
            var keep = true
            if (let Some(codeList) <- codes) {
                let currency = this.safeString(address, "currency", None)
                if (let Some(cur) <- currency) {
                    keep = codeList.contains(cur)
                } else {
                    keep = false
                }
            }
            if (keep) {
                result.add(address)
            }
        }
        if (indexed) {
            let filtered = this.filterByArray(AnyList(result), "currency", NULL, Option<Bool>.Some(true))
            let out = ArrayList<Dict>()
            for (item in this.toArray(filtered)) {
                out.add(AsDict(item))
            }
            return out
        }
        result
    }

    public open func parseDepositAddress(depositAddress: Dict, currency: ?Dict): Dict {
        throw NotSupported("${this.id} parseDepositAddress() is not supported yet")
    }

    public open func requiredCredentialValue(key: String): Any {
        if (key == "apiKey") { return this.apiKey }
        if (key == "secret") { return this.secret }
        if (key == "uid") { return this.uid }
        if (key == "accountId") { return this.accountId }
        if (key == "login") { return this.login }
        if (key == "password") { return this.password }
        if (key == "twofa") { return this.twofa }
        if (key == "privateKey") { return this.privateKey }
        if (key == "walletAddress") { return this.walletAddress }
        if (key == "token") { return this.token }
        NULL
    }

    public open func checkRequiredCredentials(error: Bool): Bool {
        this.ensureDescribed()
        for (key in this.requiredCredentials.keys()) {
            if (!Truthy(this.requiredCredentials.jsGet(key))) {
                continue
            }
            let value = this.requiredCredentialValue(key)
            let missing = this.isEmptyString(value) || ((value as Bool) == Option<Bool>.Some(false))
            if (missing) {
                if (error) {
                    throw AuthenticationError("${this.id} requires \"${key}\" credential")
                }
                return false
            }
        }
        true
    }

    // -----------------------------------------------------------------------
    // base-method surface used by generated exchanges (hand-written until the
    // below-marker base IR layer lands; semantics follow ts/src/base/Exchange.ts)
    // -----------------------------------------------------------------------

    public open func parse8601(x: Any): ?Int64 {
        if (let Some(s) <- (x as String)) {
            return Parse8601(s)
        }
        None
    }

    /** omitZero: a string number that reads as 0 (or is empty) travels as undefined. */
    public open func omitZero(stringNumber: ?String): ?String {
        if (let Some(s) <- stringNumber) {
            if (s.size == 0) { return None }
            let n = ParseFloat(s)
            if (!n.isNaN() && n == 0.0) { return None }
            return s
        }
        None
    }

    /** handleSubTypeAndParams: params['subType'|'defaultSubType'] → market linear/inverse → option → default. */
    public open func handleSubTypeAndParams(methodName: String, market: ?Dict, params: Dict, defaultValue: Any): (?String, Dict) {
        let subTypeInParams = this.safeString2(params, "subType", "defaultSubType", None)
        if (let Some(st) <- subTypeInParams) {
            var resolved: ?String = None
            if (st == "linear" || st == "inverse") {
                resolved = Some(st)
            }
            return (resolved, this.omit(params, ArrayList<String>(["subType", "defaultSubType"])))
        }
        var subType: ?String = None
        if (let Some(m) <- market) {
            if (this.safeBool(m, "linear", false)) {
                subType = Some("linear")
            } else if (this.safeBool(m, "inverse", false)) {
                subType = Some("inverse")
            } else {
                subType = this.safeString(m, "subType", None)
            }
        }
        if (subType.isNone()) {
            let values = this.handleOptionAndParams(Dict(), methodName, "subType", defaultValue)
            if (let Some(s) <- (values[0] as String)) {
                subType = Some(s)
            } else if (let Some(opt) <- (values[0] as Option<String>)) {
                subType = opt
            }
        }
        (subType, params)
    }

    /** convertExpireDate: YYMMDD → ISO 8601 with milliseconds (fixed midnight UTC). */
    public open func convertExpireDate(date: ?String): ?String {
        if (let Some(d) <- date) {
            if (d.size < 6) { return None }
            let year = d[0..2]
            let month = d[2..4]
            let day = d[4..6]
            return Some("20" + year + "-" + month + "-" + day + "T00:00:00.000Z")
        }
        None
    }

    /** convertTypeToAccount: maps a unified account type through `options.accountsByType` (or a market id). */
    public open func convertTypeToAccount(account: String): String {
        let accountsByType = this.safeDict(this.options, "accountsByType", Dict())
        let lowercaseAccount = account.toAsciiLower()
        if (accountsByType.contains(lowercaseAccount)) {
            return this.safeString(accountsByType, lowercaseAccount, account)
        }
        if (let Some(markets) <- this.markets) {
            if (markets.contains(account)) {
                let market = this.market(Some(account))
                return this.safeString(market, "id", account)
            }
        }
        if (let Some(marketsById) <- this.markets_by_id) {
            if (marketsById.contains(account)) {
                let market = this.market(Some(account))
                return this.safeString(market, "id", account)
            }
        }
        account
    }

    /** isRoundNumber: no fractional part (1.000 is round, isInteger-wise it is not). */
    public open func isRoundNumber(value: Float64): Bool {
        value == Float64(ToInt(value))
    }

    /** safeIntegerOmitZero: an integer read that answers undefined for a zero/empty value. */
    public open func safeIntegerOmitZero(o: Any, k: Any, _default: ?Int64): ?Int64 {
        let defaultFloat: ?Float64 = if (let Some(d) <- _default) { Some(Float64(d)) } else { None }
        let timestamp = this.safeInteger(o, k, defaultFloat)
        if (timestamp.isNone()) { return None }
        if (timestamp.getOrThrow() == 0) { return None }
        timestamp
    }

    public open func parseADLRank(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseADLRank() is not supported yet")
    }

    public open func parseADLRanks(response: Any, symbols: ?ArrayList<String>, params: Any): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        let rows: ArrayList<Any> = AsArr(response)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                result.add(this.parseADLRank(entry, None))
            }
        }
        result
    }

    public open func parseLongShortRatio(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseLongShortRatio() is not supported yet")
    }

    public open func parseLongShortRatioHistory(response: Any, market: ?Dict, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        let rates = ArrayList<Dict>()
        let rows: ArrayList<Any> = AsArr(response)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                rates.add(this.parseLongShortRatio(entry, market))
            }
        }
        this.filterBySinceLimit(AnyList(rates), since, limit, "timestamp", false).map({ __x => AsDict(__x) })
    }

    /** createSafeDictionary: an empty Dict (a SyncDict for the ws/client cache placeholders). */
    public open func createSafeDictionary(isWs: Bool): Dict {
        if (isWs) {
            return SyncDict()
        }
        Dict()
    }

    /** safePosition: the passed position with the unified string slots normalised. */
    public open func safePosition(position: Dict): Dict {
        this.safePosition2(position, None)
    }

    public open func safePosition2(position: Dict, marketArg: ?Dict): Dict {
        let contractSizeValue = this.safeNumber(position, "contractSize", None)
        let symbol = this.safeString(position, "symbol", None)
        var resolvedMarket: ?Dict = marketArg
        if (resolvedMarket.isNone()) {
            if (let Some(sym) <- symbol) {
                resolvedMarket = this.safeDict(this.markets, sym, None)
            }
        }
        if (contractSizeValue.isNone()) {
            if (let Some(m) <- resolvedMarket) {
                let marketContractSize = this.safeNumber(m, "contractSize", None)
                if (let Some(cs) <- marketContractSize) {
                    position.add("contractSize", cs)
                }
            }
        }
        let isInverse = if (let Some(m) <- resolvedMarket) { this.safeBool(m, "inverse", false) } else { false }
        let side = this.safeString(position, "side", None)
        let marginMode = this.safeString(position, "marginMode", None)
        var unrealizedPnlString = this.safeString(position, "unrealizedPnl", None)
        var initialMarginString = this.safeString(position, "initialMargin", None)
        var maintenanceMarginString = this.safeString(position, "maintenanceMargin", None)
        var collateralString = this.safeString(position, "collateral", None)
        var entryPriceString = this.safeString(position, "entryPrice", None)
        var liquidationPriceString = this.safeString(position, "liquidationPrice", None)
        var contractsString = this.safeString(position, "contracts", None)
        var contractSizeString = this.safeString(position, "contractSize", None)
        var marginString = this.safeString(position, "positionMargin", None)
        if (marginString.isNone() && marginMode == Option<String>.Some("isolated") && collateralString.isSome()) {
            var derivedMargin = collateralString.getOrThrow()
            if (unrealizedPnlString.isSome() && !Precise.stringEq(collateralString, initialMarginString)) {
                if (let Some(sub) <- Precise.stringSub(collateralString, unrealizedPnlString)) {
                    derivedMargin = sub
                }
            }
            if (Precise.stringGt(Option<String>.Some(derivedMargin), Option<String>.Some("0"))) {
                marginString = Some(derivedMargin)
                position.add("positionMargin", this.parseNumber(derivedMargin, None))
            }
        }
        if (!position.contains("positionMargin")) {
            position.add("positionMargin", NULL)
        }
        if (collateralString.isNone() && marginString.isSome() && unrealizedPnlString.isSome()) {
            collateralString = Precise.stringAdd(marginString, unrealizedPnlString)
            position.add("collateral", OptToAny(this.parseNumberOpt(OptToAny(collateralString))))
        }
        if (marginMode == Option<String>.Some("isolated")) {
            var entryMarginString: ?String = marginString
            if (entryMarginString.isNone() && collateralString.isNone()) {
                entryMarginString = initialMarginString
            }
            let hasEntryMargin = entryMarginString.isSome() && Precise.stringGt(entryMarginString, Option<String>.Some("0"))
            let hasEntryPrice = entryPriceString.isSome() && Precise.stringGt(entryPriceString, Option<String>.Some("0"))
            let hasLiqPrice = liquidationPriceString.isSome() && Precise.stringGt(liquidationPriceString, Option<String>.Some("0"))
            let hasContracts = contractsString.isSome() && Precise.stringGt(contractsString, Option<String>.Some("0"))
            let hasContractSize = contractSizeString.isSome() && Precise.stringGt(contractSizeString, Option<String>.Some("0"))
            let hasMm = maintenanceMarginString.isSome() && Precise.stringGt(maintenanceMarginString, Option<String>.Some("0"))
            var priceDiff: ?String = None
            if (hasEntryPrice && hasLiqPrice) {
                if (isInverse) {
                    let invEntry = Precise.stringDiv(Option<String>.Some("1"), entryPriceString, 18)
                    let invLiq = Precise.stringDiv(Option<String>.Some("1"), liquidationPriceString, 18)
                    if (side == Option<String>.Some("long")) {
                        priceDiff = Precise.stringSub(invLiq, invEntry)
                    } else if (side == Option<String>.Some("short")) {
                        priceDiff = Precise.stringSub(invEntry, invLiq)
                    } else {
                        priceDiff = Precise.stringAbs(Precise.stringSub(invEntry, invLiq))
                    }
                } else {
                    if (side == Option<String>.Some("long")) {
                        priceDiff = Precise.stringSub(entryPriceString, liquidationPriceString)
                    } else if (side == Option<String>.Some("short")) {
                        priceDiff = Precise.stringSub(liquidationPriceString, entryPriceString)
                    } else {
                        priceDiff = Precise.stringAbs(Precise.stringSub(entryPriceString, liquidationPriceString))
                    }
                }
            }
            let hasPriceDiff = priceDiff.isSome() && Precise.stringGt(priceDiff, Option<String>.Some("0"))
            if (maintenanceMarginString.isNone() && hasEntryMargin && hasPriceDiff && hasContracts && hasContractSize) {
                let lossFromEntry = Precise.stringMul(priceDiff, Precise.stringMul(contractsString, contractSizeString))
                let derivedMm = Precise.stringSub(entryMarginString, lossFromEntry)
                if (Precise.stringGt(derivedMm, Option<String>.Some("0"))) {
                    maintenanceMarginString = derivedMm
                    position.add("maintenanceMargin", OptToAny(this.parseNumberOpt(OptToAny(derivedMm))))
                }
            } else if (collateralString.isNone() && initialMarginString.isNone() && hasMm && hasPriceDiff && hasContracts && hasContractSize) {
                let lossFromEntry = Precise.stringMul(priceDiff, Precise.stringMul(contractsString, contractSizeString))
                let derivedEntryMargin = Precise.stringAdd(maintenanceMarginString, lossFromEntry)
                if (Precise.stringGt(derivedEntryMargin, Option<String>.Some("0"))) {
                    initialMarginString = derivedEntryMargin
                    position.add("initialMargin", OptToAny(this.parseNumberOpt(OptToAny(derivedEntryMargin))))
                    marginString = derivedEntryMargin
                    position.add("positionMargin", OptToAny(this.parseNumberOpt(OptToAny(derivedEntryMargin))))
                    var derivedCollateral: ?String = derivedEntryMargin
                    if (unrealizedPnlString.isSome()) {
                        derivedCollateral = Precise.stringAdd(derivedEntryMargin, unrealizedPnlString)
                    }
                    if (Precise.stringGt(derivedCollateral, Option<String>.Some("0"))) {
                        collateralString = derivedCollateral
                        position.add("collateral", OptToAny(this.parseNumberOpt(OptToAny(derivedCollateral))))
                    }
                }
            } else if (liquidationPriceString.isNone() && hasEntryMargin && hasMm && hasEntryPrice && hasContracts && hasContractSize && (side == Option<String>.Some("long") || side == Option<String>.Some("short"))) {
                let marginBuffer = Precise.stringSub(entryMarginString, maintenanceMarginString)
                let totalSize = Precise.stringMul(contractsString, contractSizeString)
                if (Precise.stringGt(marginBuffer, Option<String>.Some("0")) && Precise.stringGt(totalSize, Option<String>.Some("0"))) {
                    let bufferPerUnit = Precise.stringDiv(marginBuffer, totalSize, 18)
                    var derivedLp = Precise.stringAdd(entryPriceString, bufferPerUnit)
                    if (side == Option<String>.Some("long")) {
                        derivedLp = Precise.stringSub(entryPriceString, bufferPerUnit)
                    }
                    if (isInverse) {
                        let invEntry = Precise.stringDiv(Option<String>.Some("1"), entryPriceString, 18)
                        var invDerivedLp = Precise.stringSub(invEntry, bufferPerUnit)
                        if (side == Option<String>.Some("long")) {
                            invDerivedLp = Precise.stringAdd(invEntry, bufferPerUnit)
                        }
                        derivedLp = Precise.stringDiv(Option<String>.Some("1"), invDerivedLp, 18)
                    }
                    if (derivedLp.isSome() && Precise.stringGt(derivedLp, Option<String>.Some("0"))) {
                        liquidationPriceString = derivedLp
                        position.add("liquidationPrice", OptToAny(this.parseNumberOpt(OptToAny(derivedLp))))
                    }
                }
            } else if (entryPriceString.isNone() && hasEntryMargin && hasMm && hasLiqPrice && hasContracts && hasContractSize && (side == Option<String>.Some("long") || side == Option<String>.Some("short"))) {
                let marginBuffer = Precise.stringSub(entryMarginString, maintenanceMarginString)
                let totalSize = Precise.stringMul(contractsString, contractSizeString)
                if (Precise.stringGt(marginBuffer, Option<String>.Some("0")) && Precise.stringGt(totalSize, Option<String>.Some("0"))) {
                    let bufferPerUnit = Precise.stringDiv(marginBuffer, totalSize, 18)
                    var derivedEp = Precise.stringSub(liquidationPriceString, bufferPerUnit)
                    if (side == Option<String>.Some("long")) {
                        derivedEp = Precise.stringAdd(liquidationPriceString, bufferPerUnit)
                    }
                    if (isInverse) {
                        let invLp = Precise.stringDiv(Option<String>.Some("1"), liquidationPriceString, 18)
                        var invEp = Precise.stringAdd(invLp, bufferPerUnit)
                        if (side == Option<String>.Some("long")) {
                            invEp = Precise.stringSub(invLp, bufferPerUnit)
                        }
                        derivedEp = Precise.stringDiv(Option<String>.Some("1"), invEp, 18)
                    }
                    if (derivedEp.isSome() && Precise.stringGt(derivedEp, Option<String>.Some("0"))) {
                        entryPriceString = derivedEp
                        position.add("entryPrice", OptToAny(this.parseNumberOpt(OptToAny(derivedEp))))
                    }
                }
            } else if (contractsString.isNone() && hasEntryMargin && hasMm && hasPriceDiff && hasContractSize) {
                let marginBuffer = Precise.stringSub(entryMarginString, maintenanceMarginString)
                let denom = Precise.stringMul(priceDiff, contractSizeString)
                if (Precise.stringGt(marginBuffer, Option<String>.Some("0")) && Precise.stringGt(denom, Option<String>.Some("0"))) {
                    let derivedContracts = Precise.stringDiv(marginBuffer, denom, 18)
                    if (Precise.stringGt(derivedContracts, Option<String>.Some("0"))) {
                        contractsString = derivedContracts
                        position.add("contracts", OptToAny(this.parseNumberOpt(OptToAny(derivedContracts))))
                    }
                }
            } else if (contractSizeString.isNone() && hasEntryMargin && hasMm && hasPriceDiff && hasContracts) {
                let marginBuffer = Precise.stringSub(entryMarginString, maintenanceMarginString)
                let denom = Precise.stringMul(priceDiff, contractsString)
                if (Precise.stringGt(marginBuffer, Option<String>.Some("0")) && Precise.stringGt(denom, Option<String>.Some("0"))) {
                    let derivedContractSize = Precise.stringDiv(marginBuffer, denom, 18)
                    if (Precise.stringGt(derivedContractSize, Option<String>.Some("0"))) {
                        contractSizeString = derivedContractSize
                        position.add("contractSize", OptToAny(this.parseNumberOpt(OptToAny(derivedContractSize))))
                    }
                }
            }
        }
        let isZeroPosition = contractsString.isSome() && Precise.stringEq(contractsString, Option<String>.Some("0"))
        if (!isZeroPosition) {
            var notionalString = this.safeString(position, "notional", None)
            var markPriceString = this.safeString(position, "markPrice", None)
            let lastPriceString = this.safeString(position, "lastPrice", None)
            let hasContracts = contractsString.isSome() && Precise.stringGt(contractsString, Option<String>.Some("0"))
            let hasContractSize = contractSizeString.isSome() && Precise.stringGt(contractSizeString, Option<String>.Some("0"))
            let hasMarkPrice = markPriceString.isSome() && Precise.stringGt(markPriceString, Option<String>.Some("0"))
            let hasNotional = notionalString.isSome() && Precise.stringGt(notionalString, Option<String>.Some("0"))
            if (notionalString.isNone() && hasMarkPrice && hasContracts && hasContractSize) {
                let totalSize = Precise.stringMul(contractsString, contractSizeString)
                var derivedNotional = Precise.stringMul(totalSize, markPriceString)
                if (isInverse) {
                    derivedNotional = Precise.stringDiv(totalSize, markPriceString, 18)
                }
                if (Precise.stringGt(derivedNotional, Option<String>.Some("0"))) {
                    notionalString = derivedNotional
                    position.add("notional", OptToAny(this.parseNumberOpt(OptToAny(derivedNotional))))
                }
            } else if (markPriceString.isNone() && entryPriceString.isNone() && lastPriceString.isNone() && hasNotional && hasContracts && hasContractSize) {
                let totalSize = Precise.stringMul(contractsString, contractSizeString)
                var derivedMark = Precise.stringDiv(notionalString, totalSize, 18)
                if (isInverse) {
                    derivedMark = Precise.stringDiv(totalSize, notionalString, 18)
                }
                if (Precise.stringGt(derivedMark, Option<String>.Some("0"))) {
                    markPriceString = derivedMark
                    position.add("markPrice", OptToAny(this.parseNumberOpt(OptToAny(derivedMark))))
                }
            } else if (contractsString.isNone() && hasNotional && hasMarkPrice && hasContractSize) {
                var notionalContracts = Precise.stringDiv(notionalString, Precise.stringMul(markPriceString, contractSizeString), 18)
                if (isInverse) {
                    notionalContracts = Precise.stringDiv(Precise.stringMul(notionalString, markPriceString), contractSizeString, 18)
                }
                if (Precise.stringGt(notionalContracts, Option<String>.Some("0"))) {
                    contractsString = notionalContracts
                    position.add("contracts", OptToAny(this.parseNumberOpt(OptToAny(notionalContracts))))
                }
            } else if (contractSizeString.isNone() && hasNotional && hasMarkPrice && hasContracts) {
                var notionalContractSize = Precise.stringDiv(notionalString, Precise.stringMul(markPriceString, contractsString), 18)
                if (isInverse) {
                    notionalContractSize = Precise.stringDiv(Precise.stringMul(notionalString, markPriceString), contractsString, 18)
                }
                if (Precise.stringGt(notionalContractSize, Option<String>.Some("0"))) {
                    contractSizeString = notionalContractSize
                    position.add("contractSize", OptToAny(this.parseNumberOpt(OptToAny(notionalContractSize))))
                }
            }
            if (unrealizedPnlString.isNone() && entryPriceString.isSome() && markPriceString.isSome() && contractsString.isSome() && contractSizeString.isSome()) {
                if (Precise.stringGt(entryPriceString, Option<String>.Some("0")) && Precise.stringGt(markPriceString, Option<String>.Some("0")) && Precise.stringGt(contractsString, Option<String>.Some("0")) && Precise.stringGt(contractSizeString, Option<String>.Some("0"))) {
                    let totalSize = Precise.stringMul(contractsString, contractSizeString)
                    var pnlDiff: ?String = None
                    if (isInverse) {
                        let invEntry = Precise.stringDiv(Option<String>.Some("1"), entryPriceString, 18)
                        let invMark = Precise.stringDiv(Option<String>.Some("1"), markPriceString, 18)
                        if (side == Option<String>.Some("long")) {
                            pnlDiff = Precise.stringSub(invEntry, invMark)
                        } else if (side == Option<String>.Some("short")) {
                            pnlDiff = Precise.stringSub(invMark, invEntry)
                        }
                    } else {
                        if (side == Option<String>.Some("long")) {
                            pnlDiff = Precise.stringSub(markPriceString, entryPriceString)
                        } else if (side == Option<String>.Some("short")) {
                            pnlDiff = Precise.stringSub(entryPriceString, markPriceString)
                        }
                    }
                    if (pnlDiff.isSome()) {
                        let candidateUpnl = Precise.stringMul(pnlDiff, totalSize)
                        if (Precise.stringEq(candidateUpnl, Option<String>.Some("0")) || Precise.stringGte(Precise.stringAbs(candidateUpnl), Option<String>.Some("0.000001"))) {
                            unrealizedPnlString = candidateUpnl
                            position.add("unrealizedPnl", OptToAny(this.parseNumberOpt(OptToAny(candidateUpnl))))
                        }
                    }
                }
            }
            let hasValidNotional = notionalString.isSome() && Precise.stringGt(notionalString, Option<String>.Some("0"))
            let hasNegativeCollateral = collateralString.isSome() && Precise.stringLt(collateralString, Option<String>.Some("0"))
            var initialMarginPercentageString = this.safeString(position, "initialMarginPercentage", None)
            let leverageString = this.safeString(position, "leverage", None)
            let hasLeverage = leverageString.isSome() && Precise.stringGt(leverageString, Option<String>.Some("0"))
            let hasInitialMargin = initialMarginString.isSome() && Precise.stringGt(initialMarginString, Option<String>.Some("0"))
            let hadInitialMargin = initialMarginString.isSome()
            if (initialMarginPercentageString.isNone() && !hasNegativeCollateral && (hasInitialMargin || !hadInitialMargin)) {
                if (hasInitialMargin && hasValidNotional) {
                    initialMarginPercentageString = Precise.stringDiv(initialMarginString, notionalString, 18)
                } else if (hasLeverage) {
                    initialMarginPercentageString = Precise.stringDiv(Option<String>.Some("1"), leverageString, 18)
                }
                if (initialMarginPercentageString.isSome() && Precise.stringGt(initialMarginPercentageString, Option<String>.Some("0"))) {
                    position.add("initialMarginPercentage", OptToAny(this.parseNumberOpt(OptToAny(initialMarginPercentageString))))
                }
            }
            let hasImp = initialMarginPercentageString.isSome() && Precise.stringGt(initialMarginPercentageString, Option<String>.Some("0"))
            if (initialMarginString.isNone() && !hasNegativeCollateral && hasValidNotional) {
                if (hasLeverage) {
                    initialMarginString = Precise.stringDiv(notionalString, leverageString, 18)
                } else if (hasImp) {
                    initialMarginString = Precise.stringMul(notionalString, initialMarginPercentageString)
                }
                if (initialMarginString.isSome() && Precise.stringGt(initialMarginString, Option<String>.Some("0"))) {
                    position.add("initialMargin", OptToAny(this.parseNumberOpt(OptToAny(initialMarginString))))
                }
            }
            if (leverageString.isNone() && !hadInitialMargin && hasImp) {
                let derivedLeverage = Precise.stringDiv(Option<String>.Some("1"), initialMarginPercentageString, 18)
                if (Precise.stringGt(derivedLeverage, Option<String>.Some("0")) && Precise.stringLe(derivedLeverage, Option<String>.Some("200"))) {
                    position.add("leverage", OptToAny(this.parseNumberOpt(OptToAny(derivedLeverage))))
                }
            }
            var maintenanceMarginPercentageString = this.safeString(position, "maintenanceMarginPercentage", None)
            let hasValidMm = maintenanceMarginString.isSome() && Precise.stringGt(maintenanceMarginString, Option<String>.Some("0"))
            let hasValidMmp = maintenanceMarginPercentageString.isSome() && Precise.stringGt(maintenanceMarginPercentageString, Option<String>.Some("0"))
            if (maintenanceMarginString.isNone() && hasValidNotional && hasValidMmp) {
                let derivedMm = Precise.stringMul(notionalString, maintenanceMarginPercentageString)
                if (Precise.stringGt(derivedMm, Option<String>.Some("0"))) {
                    maintenanceMarginString = derivedMm
                    position.add("maintenanceMargin", OptToAny(this.parseNumberOpt(OptToAny(derivedMm))))
                }
            } else if (maintenanceMarginPercentageString.isNone() && hasValidNotional && hasValidMm) {
                let derivedMmp = Precise.stringDiv(maintenanceMarginString, notionalString, 18)
                if (Precise.stringGt(derivedMmp, Option<String>.Some("0"))) {
                    maintenanceMarginPercentageString = derivedMmp
                    position.add("maintenanceMarginPercentage", OptToAny(this.parseNumberOpt(OptToAny(derivedMmp))))
                }
            }
            let marginRatio = this.safeString(position, "marginRatio", None)
            if (marginRatio.isNone() && maintenanceMarginString.isSome() && collateralString.isSome()) {
                if (Precise.stringGt(maintenanceMarginString, Option<String>.Some("0")) && Precise.stringGt(collateralString, Option<String>.Some("0"))) {
                    let derivedMarginRatio = Precise.stringDiv(maintenanceMarginString, collateralString, 4)
                    if (Precise.stringGt(derivedMarginRatio, Option<String>.Some("0"))) {
                        position.add("marginRatio", OptToAny(this.parseNumberOpt(OptToAny(derivedMarginRatio))))
                    }
                }
            }
        }
        let percentage = this.safeString(position, "percentage", None)
        if (percentage.isNone() && unrealizedPnlString.isSome() && initialMarginString.isSome()) {
            let percentageString = Precise.stringMul(Precise.stringDiv(unrealizedPnlString, initialMarginString, 4), Option<String>.Some("100"))
            position.add("percentage", OptToAny(this.parseNumberOpt(OptToAny(percentageString))))
        }
        position
    }

    /** parseLeverageTiers: dict of tiers keyed by symbol (TS base implementation). */
    public open func parseLeverageTiers(response: Any, symbols: ?ArrayList<String>, marketIdKey: ?String): Dict {
        let symbolsNormalized = this.marketSymbols(symbols, None, None, None, None)
        let tiers = Dict()
        var noSymbols = true
        var wanted = ArrayList<String>()
        if (let Some(norm) <- symbolsNormalized) {
            wanted = norm
            noSymbols = norm.size == 0
        }
        let rows = this.toArray(response)
        if (IsArr(response)) {
            for (i in 0..rows.size) {
                let item = rows[i]
                let id: ?String = if (let Some(key) <- marketIdKey) { this.safeString(item, key, None) } else { None }
                let market = this.safeMarket(id, None, None, Some("swap"))
                let symbol = this.safeString(market, "symbol", "")
                let contract = Truthy(market.jsGet("contract"))
                if (contract && (noSymbols || this.inArray(symbol, AnyList(wanted)))) {
                    tiers.add(symbol, this.parseMarketLeverageTiers(item, market))
                }
            }
        } else {
            let tiersById = AsDict(response)
            let keys = tiersById.keys()
            for (i in 0..keys.size) {
                let marketId = keys[i]
                let item = tiersById.jsGet(marketId)
                let market = this.safeMarket(Some(marketId), None, None, Some("swap"))
                let symbol = this.safeString(market, "symbol", "")
                let contract = Truthy(market.jsGet("contract"))
                if (contract && (noSymbols || this.inArray(symbol, AnyList(wanted)))) {
                    tiers.add(symbol, this.parseMarketLeverageTiers(item, market))
                }
            }
        }
        tiers
    }

    /** parseMarketLeverageTiers: per-market leverage tiers (overridden by exchanges). */
    public open func parseMarketLeverageTiers(info: Any, market: ?Dict): ArrayList<Dict> {
        throw NotSupported("${this.id} parseMarketLeverageTiers() is not supported yet")
    }

    /**
     * filterByArray: rows whose `key` value is listed in `values` survive; an absent/empty/false
     * `values` answers every row. `indexed` re-indexes the answer by `key` (TS returns Dict | List,
     * so this answers Any).
     */
    public open func filterByArray(objects: Any, key: String, values: Any, indexed: ?Bool): Any {
        var indexedResolved = true
        if (let Some(flag) <- indexed) { indexedResolved = flag }
        let rows = this.toArray(objects)
        var emptyValues = IsNull(values)
        if (let Some(s) <- (values as String)) {
            emptyValues = s.size == 0
        }
        if (let Some(b) <- (values as Bool)) {
            emptyValues = !b
        }
        if (emptyValues) {
            if (indexedResolved) {
                return this.indexBy(rows, key, Dict())
            }
            return rows
        }
        let wanted = AsArr(values)
        let results = ArrayList<Any>()
        for (i in 0..rows.size) {
            let item = rows[i]
            if (this.inArray(RawValue(item, key), wanted)) {
                results.add(item)
            }
        }
        if (indexedResolved) {
            return this.indexBy(results, key, Dict())
        }
        results
    }

    /** filterByArrayPositions: positions kept when their `key` value is listed. */
    public open func filterByArrayPositions(objects: Any, key: String, values: Any): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        let rows = this.toArray(objects)
        var emptyValues = IsNull(values)
        if (let Some(s) <- (values as String)) {
            emptyValues = s.size == 0
        }
        if (let Some(b) <- (values as Bool)) {
            emptyValues = !b
        }
        if (emptyValues) {
            for (i in 0..rows.size) {
                if (let Some(t) <- (rows[i] as Dict)) { result.add(t) }
            }
            return result
        }
        var wanted: ?ArrayList<String> = None
        if (let Some(opt) <- (values as Option<ArrayList<String>>)) {
            wanted = opt
        } else if (let Some(list) <- (values as ArrayList<String>)) {
            wanted = Some(list)
        } else if (let Some(listAny) <- (values as ArrayList<Any>)) {
            let converted = ArrayList<String>()
            for (item in listAny) {
                if (let Some(s) <- (item as String)) { converted.add(s) }
            }
            wanted = Some(converted)
        }
        for (i in 0..rows.size) {
            if (let Some(t) <- (rows[i] as Dict)) {
                let keyValue = this.safeString(t, key, None)
                if (let Some(k) <- keyValue) {
                    if (let Some(list) <- wanted) {
                        var matched = false
                        for (wantedSymbol in list) {
                            if (wantedSymbol == k) { matched = true }
                        }
                        if (matched) { result.add(t) }
                    } else {
                        result.add(t)
                    }
                }
            }
        }
        result
    }

    public open func parseIncome(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseIncome() is not supported yet")
    }

    public open func parseIncomes(incomes: Any, market: ?Dict, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        let result = ArrayList<Any>()
        let rows = this.toArray(incomes)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                result.add(this.parseIncome(this.`extend`(Dict(), entry), market))
            }
        }
        let sorted = this.sortBy(result, "timestamp", false, 0, Float64(1.0))
        let symbol: ?String = if (let Some(m) <- market) { this.safeString(m, "symbol", None) } else { None }
        AsDictArr(this.filterBySymbolSinceLimit(AnyList(sorted), symbol, since, limit, false))
    }

    public open func parseLeverage(leverage: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseLeverage() is not supported yet")
    }

    /** checkRequiredArgument: throws MissingRequiredArgument when `argument` is absent. */
    public open func checkRequiredArgument(methodName: String, argument: Any, argumentName: String, options: ArrayList<String>): Unit {
        if (argument is Option<Any>) {
            throw ArgumentsRequired("${this.id} ${methodName}() requires a ${argumentName} argument")
        }
    }

    /** filterBySymbolSinceLimit: rows kept by symbol, since and limit. */
    public open func filterBySymbolSinceLimit(array: Any, symbol: ?String, since: ?Int64, limit: ?Int64, tail: Bool): ArrayList<Any> {
        this.filterByValueSinceLimit(array, "symbol", symbol, since, limit, "timestamp", tail)
    }

    public open func parseLedgerEntry(item: Dict, currency: ?Dict): Dict {
        throw NotSupported("${this.id} parseLedgerEntry() is not supported yet")
    }

    /** parseLedger: a list of parsed ledger entries (TS parseLedger semantics). */
    public open func parseLedger(data: Any, currency: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let arrayData = this.toArray(data)
        let result = ArrayList<Dict>()
        for (i in 0..arrayData.size) {
            let parsed = this.parseLedgerEntry(this.safeDict(arrayData, i, Dict()), currency)
            result.add(this.`extend`(parsed, params))
        }
        let sorted = this.sortBy(AnyList(result), "timestamp", false, 0, Float64(1.0))
        let code: ?String = if (let Some(c) <- currency) { this.safeString(c, "code", None) } else { None }
        let filtered = this.filterByCurrencySinceLimit(sorted, code, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) { out.add(AsDict(item)) }
        out
    }

    public open func parseLeverages(response: Any, symbols: ?ArrayList<String>, symbolKey: ?String, marketType: ?String): Dict {
        let leverageStructures = Dict()
        let marketTypeResolved: String = if (let Some(mt) <- marketType) { mt } else { "swap" }
        let rows = this.toArray(response)
        for (i in 0..rows.size) {
            let info = AsDict(rows[i])
            let marketId: ?String = if (let Some(sk) <- symbolKey) { this.safeString(info, sk, None) } else { None }
            let market = this.safeMarket(marketId, None, None, Some(marketTypeResolved))
            let marketSymbol = this.safeString(market, "symbol", "")
            var keep = true
            if (let Some(want) <- symbols) {
                keep = this.inArray(marketSymbol, AnyList(want))
            }
            if (keep) {
                let leverageSymbol = this.safeString(market, "symbol", "")
                leverageStructures.add(leverageSymbol, this.parseLeverage(this.`extend`(ArrayList<Any>([Dict(), info])), market))
            }
        }
        leverageStructures
    }

    /** precisionFromString: TS number.ts — trailing zeros stripped, scientific notation supported. */
    public open func precisionFromString(s: ?String): ?Int64 {
        if (let Some(text) <- s) {
            return Some(PrecisionFromStringValue(text))
        }
        None
    }

    public open func parseFundingRate(contract: ?Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseFundingRate() is not supported yet")
    }

    /** parseFundingRates: dict of parsed rates keyed by symbol, filtered by `symbols`. */
    public open func parseFundingRates(response: ArrayList<Any>, symbols: ?ArrayList<String>): Dict {
        let fundingRates = Dict()
        for (i in 0..response.size) {
            let parsed = this.parseFundingRate(AsDict(response[i]), None)
            let symbol = this.safeString(parsed, "symbol", None)
            if (let Some(s) <- symbol) {
                fundingRates.add(s, parsed)
            }
        }
        if (let Some(want) <- symbols) {
            let filtered = Dict()
            for (s in want) {
                if (fundingRates.contains(s)) {
                    filtered.add(s, fundingRates.jsGet(s))
                }
            }
            return filtered
        }
        fundingRates
    }

    public open func parseFundingRateHistory(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseFundingRateHistory() is not supported yet")
    }

    public open func parseFundingRateHistories(response: ArrayList<Any>, market: ?Dict, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        let rates = ArrayList<Any>()
        for (i in 0..response.size) {
            if (let Some(entry) <- (response[i] as Dict)) {
                rates.add(this.parseFundingRateHistory(entry, market))
            }
        }
        let sorted = this.sortBy(rates, "timestamp", false, 0, Float64(1.0))
        let symbol: ?String = if (let Some(m) <- market) { this.safeString(m, "symbol", None) } else { None }
        AsDictArr(this.filterBySymbolSinceLimit(AnyList(sorted), symbol, since, limit, false))
    }

    /**
     * safeCurrencyStructure: promotes network-level deposit/withdraw/active/fee facts onto the
     * currency when the currency itself leaves them unset (simplified vs TS: the per-network
     * limits/precision merge is pending the markets/currencies layer).
     */
    public open func safeCurrencyStructure(currency: Dict): Dict {
        let out = Dict(currency)
        if (out.contains("networks")) {
            let networks = this.safeDict(out, "networks", Dict())
            for (key in networks.keys()) {
                let network = this.safeDict(networks, key, Dict())
                let deposit = this.safeBool(network, "deposit", None)
                let currencyDeposit = this.safeBool(out, "deposit", None)
                if (currencyDeposit.isNone() || deposit == Some(true)) {
                    out.add("deposit", (deposit ?? NULL))
                }
                let withdraw = this.safeBool(network, "withdraw", None)
                let currencyWithdraw = this.safeBool(out, "withdraw", None)
                if (currencyWithdraw.isNone() || withdraw == Some(true)) {
                    out.add("withdraw", (withdraw ?? NULL))
                }
                // find lowest fee (which is more desired)
                let fee = this.safeString(network, "fee", None)
                let feeMain = this.safeString(out, "fee", None)
                if (feeMain.isNone() || Precise.stringLt(fee, feeMain)) {
                    out.add("fee", OptToAny(this.parseNumberOpt(OptToAny(fee))))
                }
                // find lowest precision (which is more desired)
                let precision = this.safeString(network, "precision", None)
                let precisionMain = this.safeString(out, "precision", None)
                if (precisionMain.isNone() || Precise.stringGt(precision, precisionMain)) {
                    out.add("precision", OptToAny(this.parseNumberOpt(OptToAny(precision))))
                }
                // limits
                let limits = this.safeDict(network, "limits", Dict())
                let limitsMain = this.safeDict(out, "limits", Dict())
                let limitsDeposit = this.safeDict(limits, "deposit", Dict())
                let limitsDepositMain = this.safeDict(limitsMain, "deposit", Dict())
                let limitsDepositNew = Dict()
                let limitsDepositMin = this.safeString(limitsDeposit, "min", None)
                let limitsDepositMax = this.safeString(limitsDeposit, "max", None)
                let limitsDepositMinMain = this.safeString(limitsDepositMain, "min", None)
                let limitsDepositMaxMain = this.safeString(limitsDepositMain, "max", None)
                if (limitsDepositMinMain.isNone() || Precise.stringLt(limitsDepositMin, limitsDepositMinMain)) {
                    limitsDepositNew.add("min", OptToAny(this.parseNumberOpt(OptToAny(limitsDepositMin))))
                }
                if (limitsDepositMaxMain.isNone() || Precise.stringGt(limitsDepositMax, limitsDepositMaxMain)) {
                    limitsDepositNew.add("max", OptToAny(this.parseNumberOpt(OptToAny(limitsDepositMax))))
                }
                let limitsWithdraw = this.safeDict(limits, "withdraw", Dict())
                let limitsWithdrawMain = this.safeDict(limitsMain, "withdraw", Dict())
                let limitsWithdrawNew = Dict()
                let limitsWithdrawMin = this.safeString(limitsWithdraw, "min", None)
                let limitsWithdrawMax = this.safeString(limitsWithdraw, "max", None)
                let limitsWithdrawMinMain = this.safeString(limitsWithdrawMain, "min", None)
                let limitsWithdrawMaxMain = this.safeString(limitsWithdrawMain, "max", None)
                if (limitsWithdrawMinMain.isNone() || Precise.stringLt(limitsWithdrawMin, limitsWithdrawMinMain)) {
                    limitsWithdrawNew.add("min", OptToAny(this.parseNumberOpt(OptToAny(limitsWithdrawMin))))
                }
                if (limitsWithdrawMaxMain.isNone() || Precise.stringGt(limitsWithdrawMax, limitsWithdrawMaxMain)) {
                    limitsWithdrawNew.add("max", OptToAny(this.parseNumberOpt(OptToAny(limitsWithdrawMax))))
                }
                let mergedDeposit = this.`extend`(limitsDepositMain, limitsDepositNew)
                let mergedWithdraw = this.`extend`(limitsWithdrawMain, limitsWithdrawNew)
                let mergedLimits = this.`extend`(limitsMain, Dict([("deposit", mergedDeposit), ("withdraw", mergedWithdraw)]))
                out.add("limits", mergedLimits)
            }
        }
        // TS safeCurrencyStructure default key set (undefined placeholders become explicit nulls here).
        let defaults = Dict([
            ("info", NULL), ("id", NULL), ("numericId", NULL), ("code", NULL),
            ("precision", NULL), ("type", NULL), ("name", NULL), ("active", NULL),
            ("deposit", NULL), ("withdraw", NULL), ("fee", NULL), ("fees", Dict()),
            ("networks", Dict())
        ])
        if (!out.contains("limits")) {
            defaults.add("limits", Dict([
                ("deposit", Dict([("min", NULL), ("max", NULL)])),
                ("withdraw", Dict([("min", NULL), ("max", NULL)]))
            ]))
        }
        for (key in out.keys()) {
            defaults.add(key, out.jsGet(key))
        }
        defaults
    }

    public open func parseTicker(ticker: Dict, market: ?Dict): Dict {
        this.parseTicker(Option<Dict>.Some(ticker), market)
    }

    public open func parseTicker(ticker: ?Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseTicker() is not supported yet")
    }

    public open func marketId(symbol: ?String): ?String {
        this.safeString(this.market(symbol), "id", symbol)
    }

    public open func symbol(symbol: ?String): String {
        if (let Some(s) <- symbol) {
            let market = this.market(s)
            return this.safeString(market, "symbol", s)
        }
        throw ArgumentsRequired("${this.id} symbol() requires a symbol argument")
    }

    public open func parseMarket(market: Any): ?Dict {
        throw NotSupported("${this.id} parseMarket() is not supported yet")
    }

    public open func parseMarkets(markets: ArrayList<Any>): ArrayList<?Dict> {
        let result = ArrayList<?Dict>()
        for (i in 0..markets.size) {
            let raw = markets[i]
            var parsed: ?Dict = None
            if (let Some(m) <- (raw as Dict)) {
                parsed = this.parseMarket(m)
            } else if (let Some(row) <- (raw as ArrayList<Any>)) {
                // TS types parseMarket's argument `Dict` while some venues (bitfinex) pass a row
                // list; wrap it index-keyed so numeric `safe*` reads work through the Dict param.
                let wrapped = Dict()
                for (j in 0..row.size) {
                    wrapped.add(j.toString(), row.jsGet(j))
                }
                parsed = this.parseMarket(wrapped)
            }
            if (let Some(m) <- parsed) {
                let idv = this.safeString(m, "id", None)
                if (idv.isSome()) {
                    result.add(m)
                }
            }
        }
        result
    }

    public open func parseOHLCV(ohlcv: Any, market: ?Dict): (?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64) {
        if (IsArr(ohlcv)) {
            let row = AsArr(ohlcv)
            let rawTs = this.safeInteger(AnyList(row), 0, None)
            let ts: ?Float64 = if (let Some(t) <- rawTs) { Some(Float64(t)) } else { None }
            return (ts, this.safeNumber(AnyList(row), 1, None), this.safeNumber(AnyList(row), 2, None), this.safeNumber(AnyList(row), 3, None), this.safeNumber(AnyList(row), 4, None), this.safeNumber(AnyList(row), 5, None))
        }
        let rawTs = this.safeInteger(ohlcv, "timestamp", None)
        let ts: ?Float64 = if (let Some(t) <- rawTs) { Some(Float64(t)) } else { None }
        (ts, this.safeNumber(ohlcv, "open", None), this.safeNumber(ohlcv, "high", None), this.safeNumber(ohlcv, "low", None), this.safeNumber(ohlcv, "close", None), this.safeNumber(ohlcv, "volume", None))
    }

    public open func parseOHLCVs(ohlcvs: ?ArrayList<Any>, market: ?Dict, timeframe: String, since: ?Int64, limit: ?Int64, tail: ?Bool): ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)> {
        let results = ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>()
        if (let Some(list) <- ohlcvs) {
            for (i in 0..list.size) {
                let item = list[i]
                // already-parsed tuples (convertTradingViewToOHLCV): take them verbatim
                if (let Some(t) <- (item as (?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64))) {
                    results.add(t)
                } else {
                    results.add(this.parseOHLCV(item, market))
                }
            }
        }
        // sortBy (results, 0): insertion sort on the timestamp slot
        let n = results.size
        var i = 1
        while (i < n) {
            let moving = results[i]
            let (curTs, m1, m2, m3, m4, m5) = moving
            var j = i - 1
            while (j >= 0) {
                let prev = results[j]
                let (prevTs, p1, p2, p3, p4, p5) = prev
                if (Num(prevTs ?? NULL) > Num(curTs ?? NULL)) {
                    results[j + 1] = prev
                    j -= 1
                } else {
                    break
                }
            }
            results[j + 1] = moving
            i += 1
        }
        // filterBySinceLimit (results, since, limit, 0, tail)
        let filtered = ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>()
        for (k in 0..results.size) {
            let entry = results[k]
            let (ts, f1, f2, f3, f4, f5) = entry
            if (let Some(s) <- since) {
                if (let Some(t) <- ts) {
                    if (t < Float64(s)) { continue }
                }
            }
            filtered.add(entry)
        }
        var out = filtered
        if (let Some(lim) <- limit) {
            let sizeN = filtered.size
            if (sizeN > 0) {
                var ascending = true
                let (firstTs, a1, a2, a3, a4, a5) = filtered[0]
                let (lastTs, b1, b2, b3, b4, b5) = filtered[sizeN - 1]
                if (firstTs.isSome() && lastTs.isSome()) {
                    ascending = lastTs.getOrThrow() >= firstTs.getOrThrow()
                }
                let isTail = tail ?? false
                let takeFirst = if (isTail) {
                    false
                } else if (since.isSome()) {
                    ascending
                } else {
                    !ascending
                }
                let cut = ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>()
                if (takeFirst) {
                    var idx = 0
                    let resolved = if (lim > sizeN) { sizeN } else { lim }
                    while (idx < resolved) {
                        cut.add(filtered[idx])
                        idx += 1
                    }
                } else {
                    var idx = if (lim >= sizeN) { 0 } else { sizeN - lim }
                    while (idx < sizeN) {
                        cut.add(filtered[idx])
                        idx += 1
                    }
                }
                out = cut
            }
        }
        out
    }

    public open func parseOrder(order: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseOrder() is not supported yet")
    }

    /** parseOrders: TS parseOrders — list or dict input, extend params, sort by timestamp, filter. */
    public open func parseOrders(orders: Any, market: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        if (IsNull(orders)) { return ArrayList<Dict>() }
        if (let Some(list) <- (orders as ArrayList<Any>)) {
            let results = ArrayList<Dict>()
            for (i in 0..list.size) {
                let parsed = this.parseOrder(this.safeDict(list, i, Dict()), market)
                results.add(this.`extend`(parsed, params))
            }
            let sorted = this.sortBy(AnyList(results), "timestamp", false, 0, Float64(1.0))
            let symbol = this.safeString(market, "symbol", None)
            let filtered = this.filterBySymbolSinceLimit(sorted, symbol, since, limit, false)
            let out = ArrayList<Dict>()
            for (item in filtered) { out.add(AsDict(item)) }
            return out
        }
        if (let Some(d) <- (orders as Dict)) {
            let copy = this.`extend`(d, Dict())
            let items = this.addKeyInArrayItems(copy, "id")
            return this.parseOrders(AnyList(items), market, since, limit, params)
        }
        ArrayList<Dict>()
    }

    public open func parseTransaction(transaction: Dict, currency: ?Dict): Dict {
        throw NotSupported("${this.id} parseTransaction() is not supported yet")
    }

    /** parseTransactions: TS parseTransactions — parse, extend params, sort, filter currency/since/limit. */
    public open func parseTransactions(transactions: Any, currency: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let transactionsArray = this.toArray(transactions)
        let result = ArrayList<Dict>()
        for (i in 0..transactionsArray.size) {
            let parsed = this.parseTransaction(this.safeDict(transactionsArray, i, Dict()), currency)
            result.add(this.`extend`(parsed, params))
        }
        let sorted = this.sortBy(AnyList(result), "timestamp", false, 0, Float64(1.0))
        let code: ?String = if (let Some(c) <- currency) { this.safeString(c, "code", None) } else { None }
        let filtered = this.filterByCurrencySinceLimit(sorted, code, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) { out.add(AsDict(item)) }
        out
    }

    public open func networkIdToCode(networkId: ?String, currencyCode: ?String): ?String {
        if (let Some(id) <- networkId) {
            let networkCodesByIds = this.safeDict(this.options, "networksById", Dict())
            let mappedCode = this.safeString(networkCodesByIds, id, None)
            let networkCode: String = if (let Some(mapped) <- mappedCode) { mapped } else { id }
            return this.safeString(this.networkAliases, networkCode, networkCode)
        }
        None
    }

    public open func marketIds(symbols: ArrayList<String>): ArrayList<String> {
        let result = ArrayList<String>()
        for (i in 0..symbols.size) {
            if (let Some(id) <- this.marketId(symbols[i])) {
                result.add(id)
            }
        }
        result
    }

    public open func marketIds(symbols: ?ArrayList<String>): ?ArrayList<String> {
        if (let Some(list) <- symbols) {
            return this.marketIds(list)
        }
        None
    }

    /** Non-null symbols in, non-null list out (TS overload 1). */
    public open func marketSymbols(symbols: ArrayList<String>, marketType: ?String, allowEmpty: ?Bool, sameTypeOnly: ?Bool, sameSubTypeOnly: ?Bool): ArrayList<String> {
        // simplified vs TS: no type/sameType re-filtering until loadMarkets lands
        if (symbols.size == 0) {
            if (let Some(ae) <- allowEmpty) {
                if (!ae) {
                    throw ArgumentsRequired("${this.id} empty list of symbols is not supported")
                }
            }
        }
        symbols
    }

    /** Nullable symbols in, nullable list out (TS overload 3). */
    public open func marketSymbols(symbols: ?ArrayList<String>, marketType: ?String, allowEmpty: ?Bool, sameTypeOnly: ?Bool, sameSubTypeOnly: ?Bool): ?ArrayList<String> {
        if (let Some(list) <- symbols) {
            return this.marketSymbols(list, marketType, allowEmpty, sameTypeOnly, sameSubTypeOnly)
        }
        if (let Some(ae) <- allowEmpty) {
            if (!ae) {
                throw ArgumentsRequired("${this.id} empty list of symbols is not supported")
            }
        }
        None
    }

    /** handleMarketTypeAndParams: params['type'|'defaultType'] → market['type'] → default.
     * TS declares a single `[string, Dict]` return (a miss reads as "" — falsy either way). */
    public open func handleMarketTypeAndParams(methodName: String, market: ?Dict, params: Dict, defaultValue: ?String): (String, Dict) {
        this.ensureDescribed()
        let inParams = this.safeString2(params, "defaultType", "type", None)
        if (let Some(t) <- inParams) {
            return (t, this.omit(params, ArrayList<String>(["defaultType", "type"])))
        }
        if (let Some(m) <- market) {
            let fromMarket = this.safeString(m, "type", None)
            if (let Some(fm) <- fromMarket) {
                return (fm, params)
            }
        }
        if (let Some(dv) <- defaultValue) {
            return (dv, params)
        }
        if (let Some(methodOptions) <- this.safeDict(this.options, methodName, None)) {
            let fromMethod = this.safeString2(methodOptions, "defaultType", "type", None)
            if (let Some(tm) <- fromMethod) {
                return (tm, params)
            }
        }
        let fallback = this.safeString2(this.options, "defaultType", "type", "spot")
        (fallback, params)
    }

    /** encodeURIComponent(...parts): every part stringified and percent-encoded, concatenated. */
    public open func `encodeURIComponent`(parts: ArrayList<Any>): String {
        var out = ""
        for (i in 0..parts.size) {
            out = out + PercentEncode(AnyToStr(parts[i]))
        }
        out
    }

    /** rawencode: TS `stringify(object, { encode: false })` — keys and values stay raw. */
    public open func rawencode(params: Dict, sort: Bool): String {
        this.queryStringify(params, false, false, false)
    }

    /** urlencodeWithArrayRepeat: TS `stringify(object, { repeat: true })` — arrays repeat the key. */
    public open func urlencodeWithArrayRepeat(params: Dict): String {
        this.queryStringify(params, true, false, true)
    }

    /** safeCurrency: cached currency by id, otherwise a minimal structure with its code. */
    public open func safeCurrency(currencyId: ?String, currency: ?Dict): Dict {
        if (currencyId.isNone() && currency.isSome()) {
            return currency.getOrThrow()
        }
        if (let Some(id) <- currencyId) {
            if (let Some(byId) <- this.currencies_by_id) {
                if (let Some(cached) <- (byId.jsGet(id) as Dict)) {
                    return cached
                }
            }
        }
        var code: ?String = currencyId
        if (let Some(id) <- currencyId) {
            code = Some(this.commonCurrencyCode(id.toAsciiUpper()))
        }
        this.safeCurrencyStructure(Dict([
            ("id", OptToAny(currencyId)),
            ("code", OptToAny(code)),
            ("precision", NULL)
        ]))
    }

    /** safeLedgerEntry: fills direction/before/after/fee and the unified ledger slots. */
    public open func safeLedgerEntry(entry: Any, currency: ?Dict): Dict {
        let currencyResolved: Dict = this.safeCurrency(None, currency)
        var direction: ?String = this.safeString(entry, "direction", None)
        var before: ?String = this.safeString(entry, "before", None)
        var after: ?String = this.safeString(entry, "after", None)
        let amount: ?String = this.safeString(entry, "amount", None)
        if (amount.isSome()) {
            if (before.isNone() && after.isSome()) {
                before = Precise.stringSub(after, amount)
            } else if (before.isSome() && after.isNone()) {
                after = Precise.stringAdd(before, amount)
            }
        }
        if (before.isSome() && after.isSome()) {
            if (direction.isNone()) {
                if (Precise.stringGt(before, after)) {
                    direction = Some("out")
                }
                if (Precise.stringGt(after, before)) {
                    direction = Some("in")
                }
            }
        }
        let rawFee: ?Dict = this.safeDict(entry, "fee", None)
        var fee: ?Dict = None
        if (let Some(rawFeeValue) <- rawFee) {
            fee = Some(this.parseFeeNumeric(rawFeeValue))
        }
        let timestamp: ?Int64 = this.safeInteger(entry, "timestamp", None)
        let info: Dict = this.safeDict(entry, "info", Dict())
        let currencyCode: ?String = this.safeString(currencyResolved, "code", None)
        Dict([
            ("id", OptToAny(this.safeString(entry, "id", None))),
            ("timestamp", OptToAny(timestamp)),
            ("datetime", OptToAny(this.iso8601(OptToAny(timestamp)))),
            ("direction", OptToAny(direction)),
            ("account", OptToAny(this.safeString(entry, "account", None))),
            ("referenceId", OptToAny(this.safeString(entry, "referenceId", None))),
            ("referenceAccount", OptToAny(this.safeString(entry, "referenceAccount", None))),
            ("type", OptToAny(this.safeString(entry, "type", None))),
            ("currency", OptToAny(currencyCode)),
            ("amount", OptToAny(this.parseNumberOpt(OptToAny(amount)))),
            ("before", OptToAny(this.parseNumberOpt(OptToAny(before)))),
            ("after", OptToAny(this.parseNumberOpt(OptToAny(after)))),
            ("status", OptToAny(this.safeString(entry, "status", None))),
            ("fee", OptToAny(fee)),
            ("info", info)
        ])
    }

    /** safeLiquidation: the row with symbol/timestamp filled from the market. */
    public open func safeLiquidation(liquidation: Dict, market: ?Dict): Dict {
        let out = Dict(liquidation)
        let symbol = this.safeString(out, "symbol", None)
        if (symbol.isNone()) {
            if (let Some(m) <- market) {
                let fromMarket = this.safeString(m, "symbol", None)
                if (let Some(s) <- fromMarket) {
                    out.add("symbol", s)
                }
            }
        }
        let contracts = this.safeString(out, "contracts", None)
        let contractSize = this.safeString(OptToAny(market), "contractSize", None)
        let price = this.safeString(out, "price", None)
        var baseValue = this.safeString(out, "baseValue", None)
        var quoteValue = this.safeString(out, "quoteValue", None)
        if (baseValue.isNone() && contracts.isSome() && contractSize.isSome() && price.isSome()) {
            baseValue = Precise.stringMul(contracts, contractSize)
        }
        if (quoteValue.isNone() && baseValue.isSome() && price.isSome()) {
            quoteValue = Precise.stringMul(baseValue, price)
        }
        out.add("contracts", FloatToAny(this.parseNumber(OptToAny(contracts), None)))
        out.add("contractSize", FloatToAny(this.parseNumber(OptToAny(contractSize), None)))
        out.add("price", FloatToAny(this.parseNumber(OptToAny(price), None)))
        out.add("baseValue", FloatToAny(this.parseNumber(OptToAny(baseValue), None)))
        out.add("quoteValue", FloatToAny(this.parseNumber(OptToAny(quoteValue), None)))
        out
    }

    public open func parseGreeks(greeks: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseGreeks() is not supported yet")
    }

    /** parseAllGreeks: dict of parsed greeks keyed by symbol, filtered by `symbols`. */
    public open func parseAllGreeks(greeks: Any, symbols: ?ArrayList<String>, params: Dict): Dict {
        let results = ArrayList<Any>()
        if (IsArr(greeks)) {
            let rows: ArrayList<Any> = AsArr(greeks)
            for (i in 0..rows.size) {
                let entry = this.safeDict(rows, i, Dict())
                let parsed = this.parseGreeks(entry, None)
                results.add(this.`extend`(ArrayList<Any>([parsed, params])))
            }
        } else {
            let greeksDict = AsDict(greeks)
            let marketIds = greeksDict.keys()
            for (i in 0..marketIds.size) {
                let marketId = marketIds[i]
                let market = this.safeMarket(Some(marketId), None, None, None)
                let entry = this.safeDict(greeksDict, marketId, Dict())
                let parsed = this.parseGreeks(entry, market)
                results.add(this.`extend`(ArrayList<Any>([parsed, params])))
            }
        }
        let normalized = this.marketSymbols(symbols, None, None, None, None)
        let filtered = this.filterByArray(AnyList(results), "symbol", OptListToAny(normalized), false)
        this.indexBy(filtered, "symbol", Dict())
    }

    public open func parseConversion(conversion: Dict, fromCurrency: ?Dict, toCurrency: ?Dict): Dict {
        throw NotSupported("${this.id} parseConversion() is not supported yet")
    }

    public open func parseConversions(conversions: Any, code: ?String, fromCurrencyKey: ?String, toCurrencyKey: ?String, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let rows = this.toArray(conversions)
        let result = ArrayList<Any>()
        var fromCurrency: ?Dict = None
        var toCurrency: ?Dict = None
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                let fromId: ?String = if (let Some(k) <- fromCurrencyKey) { this.safeString(entry, k, None) } else { None }
                let toId: ?String = if (let Some(k) <- toCurrencyKey) { this.safeString(entry, k, None) } else { None }
                if (fromId.isSome()) { fromCurrency = Some(this.safeCurrency(fromId, None)) }
                if (toId.isSome()) { toCurrency = Some(this.safeCurrency(toId, None)) }
                let conversion = this.`extend`(this.parseConversion(entry, fromCurrency, toCurrency), params)
                result.add(conversion)
            }
        }
        let sorted = this.sortBy(result, "timestamp", false, 0, Float64(1.0))
        if (code.isNone()) {
            return AsDictArr(this.filterBySinceLimit(AnyList(sorted), since, limit, "timestamp", false))
        }
        let currencyCode = this.safeString(this.safeCurrency(code, None), "code", None)
        let both = ArrayList<Any>()
        for (item in sorted) {
            let fromCode = this.safeString(item, "fromCurrency", None)
            let toCode = this.safeString(item, "toCurrency", None)
            if (fromCode == currencyCode || toCode == currencyCode) { both.add(item) }
        }
        AsDictArr(this.filterBySinceLimit(AnyList(both), since, limit, "timestamp", false))
    }

    public open func parseMarginMode(marginMode: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseMarginMode() is not supported yet")
    }

    public open func parseMarginModes(response: Any, symbols: ?ArrayList<String>, symbolKey: ?String, marketType: ?String): Dict {
        let result = Dict()
        let rows: ArrayList<Any> = AsArr(response)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                let parsed = this.parseMarginMode(entry, None)
                let symbol = this.safeString(parsed, "symbol", None)
                if (let Some(s) <- symbol) {
                    result.add(s, parsed)
                }
            }
        }
        if (let Some(want) <- symbols) {
            let filtered = Dict()
            for (s in want) {
                if (result.contains(s)) {
                    filtered.add(s, result.jsGet(s))
                }
            }
            return filtered
        }
        result
    }

    public open func parseMarginModification(data: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseMarginModification() is not supported yet")
    }

    public open func parseMarginModifications(response: Any, symbols: ?ArrayList<String>, symbolKey: ?String, marketType: ?String): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        let rows: ArrayList<Any> = AsArr(response)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                result.add(this.parseMarginModification(entry, None))
            }
        }
        result
    }

    /**
     * eddsa (RFC 8032 Ed25519): signs the hex-string `data` with a 32-byte seed or a PKCS#8 PEM
     * ed25519 key and answers base64.
     */
    public open func eddsa(data: Any, secret: Any, alg: Any): String {
        let message = if (let Some(hex) <- (data as String)) { HexToBytes(hex) } else { CryptoBytes(data) }
        let seed = PemEd25519Seed(secret)
        if (let Some(priv) <- newKeyFromSeed(seed)) {
            return Base64Encode(sign(priv, message))
        }
        throw ExchangeError("${this.id} eddsa(): invalid ed25519 seed")
    }

    /** handleOptionStringAndParams2: `handleOptionAndParams2` read as a string. */
    public open func handleOptionStringAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: String): (String, Dict) {
        let (value, paramsOmitted) = this.handleOptionStringAndParams2(params, methodName, optionName1, optionName2, Some(defaultValue))
        (value ?? defaultValue, paramsOmitted)
    }

    public open func handleOptionStringAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: ?String): (?String, Dict) {
        let (value, paramsOmitted) = this.handleOptionAndParams2(params, methodName, optionName1, optionName2, OptToAny(defaultValue))
        var strValue: ?String = None
        if (!IsNull(value)) {
            if (let Some(s) <- (value as String)) {
                strValue = Some(s)
            } else {
                strValue = Some(AnyToStr(value))
            }
        }
        (strValue, paramsOmitted)
    }

    public open func parseLiquidation(liquidation: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseLiquidation() is not supported yet")
    }

    public open func parseLiquidations(liquidations: Any, market: ?Dict, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        this.parseLiquidations(liquidations, market, since, limit, Dict())
    }

    public open func parseLiquidations(liquidations: Any, market: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        if (let Some(list) <- (liquidations as ArrayList<Any>)) {
            for (i in 0..list.size) {
                if (let Some(entry) <- (list[i] as Dict)) {
                    result.add(this.parseLiquidation(entry, market))
                }
            }
            if (let Some(lim) <- limit) {
                while (result.size > lim) {
                    result.remove(at: result.size - 1)
                }
            }
        }
        result
    }

    public open func parseOpenInterestHistory(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseOpenInterestHistory() is not supported yet")
    }

    public open func parseOpenInterestsHistory(response: Any, market: ?Dict, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        if (let Some(list) <- (response as ArrayList<Any>)) {
            for (i in 0..list.size) {
                if (let Some(entry) <- (list[i] as Dict)) {
                    result.add(this.parseOpenInterest(entry, market))
                }
            }
        }
        let sorted = this.sortBy(AnyList(result), "timestamp", false, 0, Float64(1.0))
        let symbol = this.safeString(market, "symbol", None)
        let filtered = this.filterBySymbolSinceLimit(sorted, symbol, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) { out.add(AsDict(item)) }
        out
    }

    /** safeOpenInterest: fill the unified open-interest slots with their defaults. */
    public open func safeOpenInterest(interest: Dict, market: ?Dict): Dict {
        var symbol = this.safeString(interest, "symbol", None)
        if (symbol.isNone()) {
            symbol = this.safeString(market, "symbol", None)
        }
        let out = Dict(interest)
        out.add("symbol", OptToAny(symbol))
        out.add("baseVolume", OptToAny(this.safeNumber(interest, "baseVolume", None)))
        out.add("quoteVolume", OptToAny(this.safeNumber(interest, "quoteVolume", None)))
        out.add("openInterestAmount", OptToAny(this.safeNumber(interest, "openInterestAmount", None)))
        out.add("openInterestValue", OptToAny(this.safeNumber(interest, "openInterestValue", None)))
        out.add("timestamp", OptToAny(this.safeInteger(interest, "timestamp", None)))
        out.add("datetime", OptToAny(this.safeString(interest, "datetime", None)))
        out.add("info", SafeValue(interest, "info"))
        out
    }

    /** fetchPaginatedCallIncremental: page-number pagination over a unified list method. */
    public open func fetchPaginatedCallIncremental(method: String, symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict, idParamName: ?String, maxEntriesPerRequest: ?Int64): Future<ArrayList<Any>> {
        return spawn {
            let p1 = this.handleOptionIntegerAndParams(params, method, "paginationCalls", 10.0)
            let maxCallsLimit = p1[0]
            let paramsPaginationCalls = p1[1]
            let p2 = this.handleOptionIntegerAndParams(paramsPaginationCalls, method, "maxRetries", 3.0)
            let maxRetriesOption = p2[0]
            let paramsMaxRetries = p2[1]
            let p3 = this.handleMaxEntriesPerRequestAndParams(method, maxEntriesPerRequest, paramsMaxRetries)
            let maxEntriesPerRequestOption = p3[0]
            let paramsMaxEntriesPerRequest = p3[1]
            var errors: Int64 = 0
            var result = ArrayList<Any>()
            var shouldBreak = false
            let pageKey = idParamName ?? "page"
            var i: Int64 = 0
            while (i < maxCallsLimit) {
                try {
                    paramsMaxEntriesPerRequest.add(pageKey, i + 1)
                    let response = this.callUnifiedList4(method, symbol, since, maxEntriesPerRequestOption, paramsMaxEntriesPerRequest)
                    errors = 0
                    let responseLength = response.size
                    if (responseLength == 0) {
                        shouldBreak = true
                        break
                    }
                    result = this.arrayConcat(result, response)
                } catch (e: Exception) {
                    errors += 1
                    if (errors > maxRetriesOption) {
                        throw e
                    }
                }
                if (shouldBreak) {
                    break
                }
                i += 1
            }
            let key: Any = if (method == "fetchOHLCV") { Int64(0) } else { "timestamp" }
            this.filterBySinceLimit(this.sortCursorPaginatedResult(result), since, limit, key, false)
        }
    }

    public open func rsa(data: Any, secret: Any, alg: Any, padding: ?String): String {
        let algo = this.cryptoAlgoName(alg)
        let pad = padding ?? "pkcs1"
        RsaSign(data, secret, algo, pad)
    }

    /** fetch2: request + post-processing hook (implemented beside request below). */

    /** filterByCurrencySinceLimit: rows kept by currency code, since and limit. */
    public open func filterByCurrencySinceLimit(array: Any, code: ?String, since: ?Int64, limit: ?Int64, tail: Bool): ArrayList<Any> {
        this.filterByValueSinceLimit(array, "currency", code, since, limit, "timestamp", tail)
    }

    public open func parseBorrowInterest(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseBorrowInterest() is not supported yet")
    }

    public open func parseBorrowInterests(response: Any, market: ?Dict): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        if (let Some(list) <- (response as ArrayList<Any>)) {
            for (i in 0..list.size) {
                if (let Some(entry) <- (list[i] as Dict)) {
                    result.add(this.parseBorrowInterest(entry, market))
                }
            }
        }
        result
    }

    public open func parseBorrowRate(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseBorrowRate() is not supported yet")
    }

    public open func parseBorrowRateHistory(response: Any, code: ?String, since: ?Int64, limit: ?Int64): ArrayList<Dict> {
        let result = ArrayList<Any>()
        let rows = this.toArray(response)
        for (i in 0..rows.size) {
            if (let Some(entry) <- (rows[i] as Dict)) {
                result.add(this.parseBorrowRate(entry, None))
            }
        }
        let sorted = this.sortBy(result, "timestamp", false, 0, Float64(1.0))
        AsDictArr(this.filterByCurrencySinceLimit(AnyList(sorted), code, since, limit, false))
    }

    public open func parseIsolatedBorrowRate(info: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseIsolatedBorrowRate() is not supported yet")
    }

    /** parseIsolatedBorrowRates: {symbol: {base: rate, quote: rate}} keyed dict. */
    public open func parseIsolatedBorrowRates(info: Any): Dict {
        let result = Dict()
        if (let Some(list) <- (info as ArrayList<Any>)) {
            for (i in 0..list.size) {
                if (let Some(entry) <- (list[i] as Dict)) {
                    let symbol = this.safeString(entry, "symbol", None)
                    if (let Some(s) <- symbol) {
                        let baseRate = this.parseBorrowRate(AsDict(SafeValue(entry, "base")), None)
                        let quoteRate = this.parseBorrowRate(AsDict(SafeValue(entry, "quote")), None)
                        let pair = Dict()
                        pair.add("base", baseRate)
                        pair.add("quote", quoteRate)
                        result.add(s, pair)
                    }
                }
            }
        }
        result
    }

    /** parseTickers: a dict of tickers or a list of them, keyed by symbol (TS Tickers). */
    public open func parseTickers(tickers: Any, symbols: ?ArrayList<String>, params: Dict): Dict {
        let result = Dict()
        if (let Some(dictInput) <- (tickers as Dict)) {
            for (key in dictInput.keys()) {
                let market = this.safeMarket(key, None, None, None)
                let rawTicker = AsDict(dictInput.jsGet(key))
                let ticker = this.`extend`(this.parseTicker(rawTicker, market), params)
                let symbol = this.safeString(ticker, "symbol", None)
                if (let Some(s) <- symbol) {
                    result.add(s, ticker)
                }
            }
        } else {
            if (let Some(listInput) <- (tickers as ArrayList<Any>)) {
                for (i in 0..listInput.size) {
                    if (let Some(entry) <- (listInput[i] as Dict)) {
                        // TS passes no market here: the exchange parser resolves it from its own id fields.
                        let ticker = this.`extend`(this.parseTicker(entry, None), params)
                        let symbol = this.safeString(ticker, "symbol", None)
                        if (let Some(s) <- symbol) {
                            result.add(s, ticker)
                        }
                    }
                }
            }
        }
        if (let Some(want) <- symbols) {
            let filtered = Dict()
            for (s in want) {
                if (result.contains(s)) {
                    filtered.add(s, result.jsGet(s))
                }
            }
            return filtered
        }
        result
    }

    /** getMarketFromSymbols: the first symbol that resolves to a loaded market. */
    public open func getMarketFromSymbols(symbols: ?ArrayList<String>): ?Dict {
        if (let Some(list) <- symbols) {
            for (i in 0..list.size) {
                if (let Some(s) <- (list[i] as String)) {
                    return this.market(s)
                }
            }
        }
        None
    }

    public open func isLinear(marketType: ?String, subType: ?String): Bool {
        if (let Some(t) <- marketType) {
            if (t == "linear") { return true }
        }
        if (let Some(st) <- subType) {
            return st == "linear"
        }
        false
    }

    public open func isInverse(marketType: ?String, subType: ?String): Bool {
        if (let Some(t) <- marketType) {
            if (t == "inverse") { return true }
        }
        if (let Some(st) <- subType) {
            return st == "inverse"
        }
        false
    }

    public open func parseLastPrice(price: Any, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseLastPrice() is not supported yet")
    }

    /** parseLastPrices: dict-or-list input keyed by symbol, like parseTickers. */
    public open func parseLastPrices(pricesData: Any, symbols: ?ArrayList<String>, params: Dict): Dict {
        let result = Dict()
        if (let Some(dictInput) <- (pricesData as Dict)) {
            for (key in dictInput.keys()) {
                let market = this.safeMarket(key, None, None, None)
                let lastPrice = this.`extend`(this.parseLastPrice(AsDict(dictInput.jsGet(key)), market), params)
                let symbol = this.safeString(lastPrice, "symbol", None)
                if (let Some(s) <- symbol) {
                    result.add(s, lastPrice)
                }
            }
        } else {
            if (let Some(listInput) <- (pricesData as ArrayList<Any>)) {
                for (i in 0..listInput.size) {
                    if (let Some(entry) <- (listInput[i] as Dict)) {
                        let lastPrice = this.`extend`(this.parseLastPrice(entry, None), params)
                        let symbol = this.safeString(lastPrice, "symbol", None)
                        if (let Some(s) <- symbol) {
                            result.add(s, lastPrice)
                        }
                    }
                }
            }
        }
        if (let Some(want) <- symbols) {
            let filtered = Dict()
            for (s in want) {
                if (result.contains(s)) {
                    filtered.add(s, result.jsGet(s))
                }
            }
            return filtered
        }
        result
    }

    public open func filterByArrayTickers(objects: Any, key: String, values: Any): Dict {
        // TS: indexBy(filterByArray(objects, key, values, false), key). objects may be a
        // symbol-keyed dict (kraken, bigone, ...) or a list of tickers; filterByArray calls
        // toArray() for both and accepts typed symbol lists from generated code.
        let filtered = this.filterByArray(objects, key, values, false)
        let rows = this.toArray(filtered)
        this.indexBy(rows, key, Dict())
    }

    /** safeStringN: the first listed key that holds a string. */
    public open func safeStringN(o: Any, keys: ArrayList<Any>, _default: ?String): ?String {
        var found: Any = NULL
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (!IsNull(v)) {
                found = v
                break
            }
        }
        if (IsNull(found)) { return _default }
        if (let Some(s) <- (found as String)) { return Some(s) }
        if (let Some(f) <- (found as Float64)) {
            if (!f.isNaN() && !f.isInf()) { return Some(AnyToStr(f)) }
            return _default
        }
        if (let Some(k) <- (found as Int64)) { return Some(AnyToStr(k)) }
        _default
    }

    public open func safeStringN(o: Any, keys: ArrayList<Any>, _default: String): String {
        let v = this.safeStringN(o, keys, Some(_default))
        v.getOrThrow()
    }

    /** safeBoolN: the first listed key that holds a boolean. */
    public open func safeBoolN(o: Any, keys: ArrayList<Any>, _default: Bool): Bool {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (let Some(b) <- (v as Bool)) {
                return b
            }
        }
        _default
    }

    public open func safeBoolN(o: Any, keys: ArrayList<Any>, _default: ?Bool): ?Bool {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (let Some(b) <- (v as Bool)) {
                return Some(b)
            }
        }
        _default
    }

    /** handleParamBool: params[name] → (value, params-without-name). */
    public open func handleParamBool(params: Dict, paramName: String, defaultValue: ?Bool): (?Bool, Dict) {
        var value = defaultValue
        var paramsOmitted = params
        if (params.contains(paramName)) {
            value = this.safeBool(params, paramName, None)
            paramsOmitted = this.omit(params, ArrayList<String>([paramName]))
        }
        (value, paramsOmitted)
    }

    /** uuid22: a 22-char base58 clientOrderId (same time+counter source as uuid, not crypto). */
    public open func uuid22(a: Any): String {
        uuidCounter += 1
        let nowMs = Now()
        let v1 = (nowMs ^ (uuidCounter * 0x9E3779B1))
        let v2 = ((nowMs / 0x10000) ^ (uuidCounter * 0x85EBCA6B))
        let hex = HexOf(v1, 16)
        let hex2 = HexOf(v2, 16)
        // 32 hex chars → 22 by folding: keep it deterministic, unique per call
        let folded = HexOf(v1 ^ v2, 16)
        "${hex[0..8]}${folded[0..8]}${hex2[0..6]}"
    }

    /** isPostOnly: unified post-only detection across timeInForce spellings. */
    public open func isPostOnly(isMarketOrder: Bool, exchangeSpecificParam: Bool, params: Dict): Bool {
        let timeInForce = this.safeStringUpper(params, "timeInForce", None)
        var timeInForcePostOnly = false
        if (let Some(tif) <- timeInForce) {
            timeInForcePostOnly = tif == "PO"
        }
        this.safeBool2(params, "postOnly", "post_only", false) || timeInForcePostOnly || exchangeSpecificParam
    }

    /** fetchPaginatedCallDynamic: timestamp-cursor pagination over a unified list method. */
    public open func fetchPaginatedCallDynamic(method: String, symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict, maxEntriesPerRequest: ?Int64, removeRepeated: Bool): Future<ArrayList<Any>> {
        return spawn {
            let p1 = this.handleOptionIntegerAndParams(params, method, "paginationCalls", 10.0)
            let maxCallsPaginationCalls = p1[0]
            let paramsPaginationCalls = p1[1]
            let p2 = this.handleOptionIntegerAndParams(paramsPaginationCalls, method, "maxRetries", 3.0)
            let maxRetriesOption = p2[0]
            let paramsMaxRetries = p2[1]
            let p3 = this.handleOptionBoolAndParams(paramsMaxRetries, method, "removeRepeated", removeRepeated)
            let removeRepeatedOption = p3[0]
            let paramsRemoveRepeated = p3[1]
            let p4 = this.handleOptionStringAndParams(paramsRemoveRepeated, method, "paginationDirection", "backward")
            let paginationDirection = p4[0]
            let paramsPaginationDirection = p4[1]
            var paginationTimestamp: ?Int64 = None
            var result = ArrayList<Any>()
            var errors: Int64 = 0
            let until = this.safeIntegerN(paramsPaginationDirection, ArrayList<Any>(["until", "untill", "till"]), None)
            let p5 = this.handleMaxEntriesPerRequestAndParams(method, maxEntriesPerRequest, paramsPaginationDirection)
            let maxEntriesPerRequestOption = p5[0]
            let paramsSlice = Dict(p5[1])
            if (paginationDirection == "forward") {
                if (since.isNone()) {
                    throw ArgumentsRequired("${this.id} pagination requires a since argument when paginationDirection set to forward")
                }
                paginationTimestamp = since
            }
            var shouldBreak = false
            var i: Int64 = 0
            while (i < maxCallsPaginationCalls) {
                try {
                    if (paginationDirection == "backward") {
                        if (let Some(pts) <- paginationTimestamp) {
                            paramsSlice.add("until", pts - 1)
                        }
                        let response = this.callUnifiedList4(method, symbol, None, maxEntriesPerRequestOption, paramsSlice)
                        let responseLength = response.size
                        if (responseLength == 0) {
                            shouldBreak = true
                            break
                        }
                        errors = 0
                        result = this.arrayConcat(result, response)
                        let firstElement = this.safeDict(response, 0, Dict())
                        let ts = this.safeInteger2(firstElement, "timestamp", Int64(0), None)
                        paginationTimestamp = ts
                        if (ts.isNone()) {
                            shouldBreak = true
                            break
                        }
                        if (let Some(s) <- since) {
                            if (ts.getOrThrow() <= s) {
                                shouldBreak = true
                                break
                            }
                        }
                    } else {
                        let response = this.callUnifiedList4(method, symbol, paginationTimestamp, maxEntriesPerRequestOption, paramsSlice)
                        let responseLength = response.size
                        if (responseLength == 0) {
                            shouldBreak = true
                            break
                        }
                        errors = 0
                        result = this.arrayConcat(result, response)
                        let last = this.safeDict(response, responseLength - 1, Dict())
                        let lastTs = this.safeInteger(last, "timestamp", None)
                        if (lastTs.isNone()) {
                            shouldBreak = true
                            break
                        }
                        let next = lastTs.getOrThrow() + 1
                        paginationTimestamp = Some(next)
                        if (let Some(u) <- until) {
                            if (next >= u) {
                                shouldBreak = true
                                break
                            }
                        }
                    }
                } catch (e: Exception) {
                    errors += 1
                    if (errors > maxRetriesOption) {
                        throw e
                    }
                }
                if (shouldBreak) {
                    break
                }
                i += 1
            }
            var uniqueResults = result
            if (removeRepeatedOption) {
                uniqueResults = this.removeRepeatedElementsFromArray(result, true)
            }
            let key: Any = if (method == "fetchOHLCV") { Int64(0) } else { "timestamp" }
            let sortedRes = this.sortBy(uniqueResults, key, false, 0, 1.0)
            this.filterBySinceLimit(sortedRes, since, limit, key, false)
        }
    }

    public open func handleParamString(params: Dict, paramName: String, defaultValue: ?String): (?String, Dict) {
        let value = this.safeString(params, paramName, defaultValue)
        var paramsOmitted = params
        if (value.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>([paramName]))
        }
        (value, paramsOmitted)
    }

    /** TS overload 1: `defaultValue: string` — the tuple's first element is non-nullable. */
    public open func handleOptionStringAndParams(params: Dict, methodName: String, optionName: String, defaultValue: String): (String, Dict) {
        let (value, paramsOmitted) = this.handleOptionStringAndParams(params, methodName, optionName, Some(defaultValue))
        (value ?? defaultValue, paramsOmitted)
    }

    /** TS overload 2: `defaultValue?: Str` — the first tuple element stays nullable (`None`
     * only matches the Option parameter, a bare literal only the overload above). */
    public open func handleOptionStringAndParams(params: Dict, methodName: String, optionName: String, defaultValue: ?String): (?String, Dict) {
        let (value, paramsOmitted) = this.handleOptionAndParams(params, methodName, optionName, OptToAny(defaultValue))
        var strValue: ?String = None
        if (!IsNull(value)) {
            if (let Some(s) <- (value as String)) {
                strValue = Some(s)
            } else {
                strValue = Some(AnyToStr(value))
            }
        }
        (strValue, paramsOmitted)
    }

    /** TS checkOptionBool: "true"/"false" strings and 1/0 numbers read as booleans; any other
     * present non-boolean throws BadRequest. */
    public open func checkOptionBool(methodName: ?String, optionName: String, value: Any): ?Bool {
        if (IsNull(value)) { return None }
        if (let Some(b) <- (value as Bool)) { return Some(b) }
        if (let Some(s) <- (value as String)) {
            if (s == "true" || s == "1") { return Some(true) }
            if (s == "false" || s == "0") { return Some(false) }
        }
        if (let Some(i) <- (value as Int64)) {
            if (i == 1) { return Some(true) }
            if (i == 0) { return Some(false) }
        }
        if (let Some(f) <- (value as Float64)) {
            if (f == 1.0) { return Some(true) }
            if (f == 0.0) { return Some(false) }
        }
        var label = "exchange-wide"
        if (let Some(m) <- methodName) {
            label = "${m}()"
        }
        throw BadRequest("${this.id} ${label} option ${optionName} must be a boolean")
    }

    /** TS overload 1: `defaultValue: boolean` — non-nullable first tuple element. */
    public open func handleOptionBoolAndParams(params: Dict, methodName: String, optionName: String, defaultValue: Bool): (Bool, Dict) {
        let (value, paramsOmitted) = this.handleOptionBoolAndParams(params, methodName, optionName, Some(defaultValue))
        (value ?? defaultValue, paramsOmitted)
    }

    /** TS overload 2: `defaultValue?: Bool` — the first tuple element stays nullable. */
    public open func handleOptionBoolAndParams(params: Dict, methodName: String, optionName: String, defaultValue: ?Bool): (?Bool, Dict) {
        let (value, paramsOmitted) = this.handleOptionAndParams(params, methodName, optionName, OptToAny(defaultValue))
        (this.checkOptionBool(Some(methodName), optionName, value), paramsOmitted)
    }

    /** TS overload 1: `defaultValue: number` — the integer returns as a bare Int64. */
    public open func handleOptionIntegerAndParams(params: Dict, methodName: String, optionName: String, defaultValue: Float64): (Int64, Dict) {
        let (value, paramsOmitted) = this.handleOptionIntegerAndParams(params, methodName, optionName, Some(defaultValue))
        (value ?? ToInt(defaultValue), paramsOmitted)
    }

    /** TS overload 2: `defaultValue?: Int` — the first tuple element stays nullable. */
    public open func handleOptionIntegerAndParams(params: Dict, methodName: String, optionName: String, defaultValue: ?Float64): (?Int64, Dict) {
        let defaultAny: Any = if (let Some(d) <- defaultValue) { ToInt(d) } else { NULL }
        let (value, paramsOmitted) = this.handleOptionAndParams(params, methodName, optionName, defaultAny)
        if (IsNull(value)) { return (None, paramsOmitted) }
        (Some(ToInt(Num(value))), paramsOmitted)
    }

    public open func handleUntilOption(key: String, request: Dict, params: Dict, multiplier: Float64): (Dict, Dict) {
        let until = this.safeInteger2(params, "until", "till", None)
        let requestOut = Dict(request)
        if (let Some(u) <- until) {
            requestOut.add(key, ToInt(Float64(u) * multiplier))
        }
        let paramsOmitted = if (until.isSome()) { this.omit(params, ArrayList<String>(["until", "till"])) } else { params }
        (requestOut, paramsOmitted)
    }

    public open func checkAddress(address: ?String, code: ?String, tag: ?String): ?String {
        this.ensureDescribed()
        if (address.isNone()) {
            throw InvalidAddress("${this.id} address is undefined")
        }
        let a = address.getOrThrow()
        let chars = this.stringToCharsArray(a)
        var allSame = chars.size > 0
        if (chars.size > 1) {
            let first = chars[0]
            let rest = chars.jsSlice(1)
            for (i in 0..rest.size) {
                if (rest[i] != first) {
                    allSame = false
                    break
                }
            }
        }
        if (allSame || Int64(a.size) < this.minFundingAddressLength || a.jsIndexOf(" ") > -1) {
            throw InvalidAddress("${this.id} address is invalid or has less than ${this.minFundingAddressLength.toString()} characters: \"${a}\"")
        }
        if (let Some(codeValue) <- code) {
            let tagRequiredCurrencies = this.safeList(this.options, "withdrawTagRequiredCurrencies", ArrayList<Any>())
            if (this.inArray(codeValue, tagRequiredCurrencies)) {
                if (tag.isNone()) {
                    throw ArgumentsRequired("${this.id} withdraw() requires params[\"tag\"] for ${codeValue}")
                }
            }
        }
        a
    }

    public open func implodeHostname(url: String): String {
        this.implodeParams(url, Dict([("hostname", (this.hostname ?? NULL))]))
    }

    func deepCloneValue(value: Any): Any {
        if (let Some(d) <- (value as Dict)) {
            let out = Dict()
            for (k in d.keys()) {
                out.add(k, this.deepCloneValue(d.jsGet(k)))
            }
            return out
        }
        if (let Some(list) <- (value as ArrayList<Any>)) {
            let out = ArrayList<Any>()
            for (v in list) {
                out.add(this.deepCloneValue(v))
            }
            return out
        }
        value
    }

    public open func setSandboxMode(enable: Bool): Unit {
        this.ensureDescribed()
        let urls = this.urls
        if (enable) {
            if (!urls.contains("test") || IsNull(urls.jsGet("test"))) {
                throw NotSupported("${this.id} does not have a sandbox URL")
            }
            let apiValue = urls.jsGet("api")
            let testValue = urls.jsGet("test")
            if (let Some(apiUrl) <- (apiValue as String)) {
                urls.add("apiBackup", apiUrl)
            } else {
                urls.add("apiBackup", this.deepCloneValue(apiValue))
            }
            if (let Some(testUrl) <- (testValue as String)) {
                urls.add("api", testUrl)
            } else {
                urls.add("api", this.deepCloneValue(testValue))
            }
            this.isSandboxModeEnabled = true
            this.sandbox = true
            this.testnet = true
        } else if (urls.contains("apiBackup")) {
            let backup = urls.jsGet("apiBackup")
            if (let Some(backupUrl) <- (backup as String)) {
                urls.add("api", backupUrl)
            } else {
                urls.add("api", this.deepCloneValue(backup))
            }
            this.urls = this.omit(urls, ArrayList<Any>(["apiBackup"]))
            this.isSandboxModeEnabled = false
            this.sandbox = false
            this.testnet = false
        }
    }

    /** TS base enableDemoTrading: swap urls.api with urls.demo and remember the option. */
    public open func enableDemoTrading(enable: Bool): Unit {
        this.ensureDescribed()
        if (this.isSandboxModeEnabled) {
            throw NotSupported("${this.id} demo trading does not support in sandbox environment")
        }
        if (enable) {
            this.urls.add("apiBackupDemoTrading", this.deepCloneValue(this.urls.jsGet("api")))
            this.urls.add("api", this.deepCloneValue(this.urls.jsGet("demo")))
        } else if (this.urls.contains("apiBackupDemoTrading")) {
            this.urls.add("api", this.urls.jsGet("apiBackupDemoTrading"))
            this.urls = this.omit(this.urls, ArrayList<Any>(["apiBackupDemoTrading"]))
        }
        this.options.add("enableDemoTrading", enable)
    }

    public open func safeBool(o: Any, k: Any): ?Bool {
        if (let Some(b) <- (SafeValue(o, k) as Bool)) {
            return Some(b)
        }
        None
    }

    /** TS overload 1 (`defaultValue: boolean`) — non-nullable return; a bare literal only
     * matches this overload, `None` only the one below, mirroring the IR's overload pick. */
    public open func safeBool(o: Any, k: Any, _default: Bool): Bool {
        if (let Some(b) <- (SafeValue(o, k) as Bool)) {
            return b
        }
        _default
    }

    /** TS overload 2 (`defaultValue?: Bool`) — nullable return. */
    public open func safeBool(o: Any, k: Any, _default: ?Bool): ?Bool {
        if (let Some(b) <- (SafeValue(o, k) as Bool)) {
            return Some(b)
        }
        _default
    }

    public open func sort(array: ArrayList<String>): ArrayList<String> {
        // TS `sort` copies the input (`array.slice()`), sorts the copy lexicographically and
        // returns it: the caller's array must stay untouched.
        let copy = ArrayList<String>()
        for (item in array) { copy.add(item) }
        let n = copy.size
        var i = 1
        while (i < n) {
            let cur = copy[i]
            var j = i - 1
            while (j >= 0) {
                if (copy[j] > cur) {
                    copy[j + 1] = copy[j]
                    j -= 1
                } else {
                    break
                }
            }
            copy[j + 1] = cur
            i += 1
        }
        copy
    }

    public open func parseToInt(x: Any): Float64 {
        // TS: parseInt(numberToString(number)) — truncate towards zero (1703148143.996 -> 1703148143).
        ParseInt(this.numberToString(x) ?? "")
    }

    public open func throwExactlyMatchedException(exact: Dict, s: ?String, message: ?String): Unit {
        if (let Some(key) <- s) {
            if (exact.contains(key)) {
                throw ErrorFactoryOf(AnyToStr(exact.jsGet(key)), (message ?? key))
            }
        }
    }

    public open func throwBroadlyMatchedException(broad: Dict, s: ?String, message: ?String): Unit {
        if (let Some(errStr) <- s) {
            for (key in broad.keys()) {
                if (errStr.jsIndexOf(key) >= 0) {
                    throw ErrorFactoryOf(AnyToStr(broad.jsGet(key)), (message ?? errStr))
                }
            }
        }
    }

    public open func uuid(a: Any): String {
        // time+counter mixed hex — NOT cryptographically random; swap for the crypto
        // binding when it lands (call sites only need uniqueness)
        uuidCounter += 1
        let nowMs = Now()
        let v1 = (nowMs ^ (uuidCounter * 0x9E3779B1))
        let v2 = ((nowMs / 0x10000) ^ (uuidCounter * 0x85EBCA6B))
        let raw = HexOf(v1, 16) + HexOf(v2, 16)
        // 8-4-4-4-12 layout with version 4 and variant 8, like the TS uuid template.
        raw[0..8] + "-" + raw[8..12] + "-4" + raw[13..16] + "-8" + raw[17..20] + "-" + raw[20..32]
    }

    public open func priceToPrecision(symbol: ?String, price: Any): ?String {
        if (IsNull(price)) { return None }
        let market = this.market(symbol)
        let marketSymbol = this.safeString(market, "symbol", symbol)
        let precision = this.safeDict(market, "precision", Dict())
        let result = DecimalToPrecision(price, ROUND, precision.jsGet("price"), (this.precisionMode ?? DECIMAL_PLACES), (this.paddingMode ?? NO_PADDING))
        if (let Some(r) <- result) {
            if (r == "0") {
                let pricePrecision = this.numberToString(precision.jsGet("price")) ?? ""
                throw InvalidOrder("${this.id} price of ${marketSymbol} must be greater than minimum price precision of ${pricePrecision}")
            }
            return Some(r)
        }
        None
    }

    public open func amountToPrecision(symbol: ?String, amount: Any): ?String {
        if (IsNull(amount)) { return None }
        let market = this.market(symbol)
        let marketSymbol = this.safeString(market, "symbol", symbol)
        let precision = this.safeDict(market, "precision", Dict())
        let result = DecimalToPrecision(amount, TRUNCATE, precision.jsGet("amount"), (this.precisionMode ?? DECIMAL_PLACES), (this.paddingMode ?? NO_PADDING))
        if (let Some(r) <- result) {
            if (r == "0") {
                let amountPrecision = this.numberToString(precision.jsGet("amount")) ?? ""
                throw InvalidOrder("${this.id} amount of ${marketSymbol} must be greater than minimum amount precision of ${amountPrecision}")
            }
            return Some(r)
        }
        None
    }

    public open func costToPrecision(symbol: ?String, cost: Any): ?String {
        if (IsNull(cost)) { return None }
        let market = this.market(symbol)
        let precision = this.safeDict(market, "precision", Dict())
        DecimalToPrecision(cost, TRUNCATE, this.safeString2(precision, "cost", "price", None), (this.precisionMode ?? DECIMAL_PLACES), (this.paddingMode ?? NO_PADDING))
    }

    // -----------------------------------------------------------------------
    // network stack: sign → HttpFetch (libcurl) → handleErrors → JsonParse
    // -----------------------------------------------------------------------

    /** fetchMarkets stub: every exchange overrides this with generated code. */
    public open func fetchMarkets(params: Dict): Future<ArrayList<?Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchMarkets() is not supported yet")
        }
    }

    // Base declarations of the unified methods that the base pagination helpers dispatch to;
    // every generated exchange overrides the ones it implements (default bodies fail loud).
    public open func fetchTime(params: Dict): Future<?Int64> {
        return spawn {
            throw NotSupported("${this.id} fetchTime() is not supported yet")
        }
    }

    public open func fetchCurrencies(params: Dict): Future<Dict> {
        return spawn {
            this.currencies
        }
    }

    public open func fetchOHLCV(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>> {
        return spawn {
            throw NotSupported("${this.id} fetchOHLCV() is not supported yet")
        }
    }

    public open func fetchTrades(symbol: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchTrades() is not supported yet")
        }
    }

    public open func fetchMyTrades(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchMyTrades() is not supported yet")
        }
    }

    public open func fetchOrders(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchOrders() is not supported yet")
        }
    }

    public open func fetchClosedOrders(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchClosedOrders() is not supported yet")
        }
    }

    public open func fetchOpenOrders(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchOpenOrders() is not supported yet")
        }
    }

    public open func fetchCanceledOrders(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchCanceledOrders() is not supported yet")
        }
    }

    public open func fetchCanceledAndClosedOrders(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchCanceledAndClosedOrders() is not supported yet")
        }
    }

    public open func fetchDeposits(code: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchDeposits() is not supported yet")
        }
    }

    public open func fetchDepositAddresses(codes: ?ArrayList<String>, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchDepositAddresses() is not supported yet")
        }
    }

    public open func fetchDepositAddressesByNetwork(code: String, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchDepositAddressesByNetwork() is not supported yet")
        }
    }

    public open func fetchWithdrawals(code: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchWithdrawals() is not supported yet")
        }
    }

    public open func fetchTransfers(code: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchTransfers() is not supported yet")
        }
    }

    public open func fetchLedger(code: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchLedger() is not supported yet")
        }
    }

    public open func fetchFundingRateHistory(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchFundingRateHistory() is not supported yet")
        }
    }

    public open func fetchFundingHistory(symbol: ?String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchFundingHistory() is not supported yet")
        }
    }

    public open func fetchLiquidations(symbol: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchLiquidations() is not supported yet")
        }
    }

    public open func fetchOpenInterestHistory(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchOpenInterestHistory() is not supported yet")
        }
    }

    public open func fetchPositions(symbols: ?ArrayList<String>, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchPositions() is not supported yet")
        }
    }

    public open func getLeverageTiersPaginated(symbol: ?String, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} getLeverageTiersPaginated() is not supported yet")
        }
    }

    /** TS `has[name] !== undefined && has[name] !== false` (strings like "emulated" count). */
    public open func hasMethodEnabled(name: String): Bool {
        let raw = this.has.jsGet(name)
        if (IsNull(raw)) { return false }
        if (let Some(b) <- (raw as Bool)) { return b }
        if (let Some(s) <- (raw as String)) { return s.size > 0 }
        true
    }

    public open func createOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} createOrder() is not supported yet")
        }
    }

    public open func cancelOrder(id: String, symbol: ?String, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} cancelOrder() is not supported yet")
        }
    }

    public open func editOrder(id: String, symbol: String, `type`: String, side: String, amount: ?Float64, price: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} editOrder() is not supported yet")
        }
    }

    public open func fetchOrder(id: String, symbol: ?String, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchOrder() is not supported yet")
        }
    }

    public open func fetchFundingRates(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchFundingRates() is not supported yet")
        }
    }

    public open func fetchFundingIntervals(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchFundingIntervals() is not supported yet")
        }
    }

    public open func fetchMarginModes(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchMarginModes() is not supported yet")
        }
    }

    public open func fetchLeverages(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchLeverages() is not supported yet")
        }
    }

    public open func fetchLeverageTiers(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchLeverageTiers() is not supported yet")
        }
    }

    public open func fetchTradingFees(params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchTradingFees() is not supported yet")
        }
    }

    public open func fetchPositionsHistory(symbols: ?ArrayList<String>, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchPositionsHistory() is not supported yet")
        }
    }

    public open func fetchPositionsADLRank(symbols: ?ArrayList<String>, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchPositionsADLRank() is not supported yet")
        }
    }

    public open func fetchOpenInterests(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchOpenInterests() is not supported yet")
        }
    }

    public open func fetchTicker(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchTickers")) {
                throw NotSupported("${this.id} fetchTicker() is not supported yet")
            }
            this.loadMarkets(false, Dict()).get()
            let market = this.market(Some(symbol))
            let symbolResolved: String = this.safeString(market, "symbol", symbol)
            let tickers = this.fetchTickers(ArrayList<String>([symbolResolved]), params).get()
            let ticker = this.safeDict(tickers, symbolResolved, None)
            if (ticker.isNone()) {
                throw NullResponse("${this.id} fetchTickers() could not find a ticker for ${symbolResolved}")
            }
            ticker.getOrThrow()
        }
    }

    public open func fetchFundingRate(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchFundingRates")) {
                throw NotSupported("${this.id} fetchFundingRate() is not supported yet")
            }
            this.loadMarkets(false, Dict()).get()
            let market = this.market(Some(symbol))
            let symbolResolved: String = this.safeString(market, "symbol", symbol)
            if (!Truthy(market.jsGet("contract"))) {
                throw BadSymbol("${this.id} fetchFundingRate() supports contract markets only")
            }
            let rates = this.fetchFundingRates(ArrayList<String>([symbolResolved]), params).get()
            let rate = this.safeDict(rates, symbolResolved, None)
            if (rate.isNone()) {
                throw NullResponse("${this.id} fetchFundingRate() returned no data for ${symbolResolved}")
            }
            rate.getOrThrow()
        }
    }

    public open func fetchFundingInterval(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchFundingIntervals")) {
                throw NotSupported("${this.id} fetchFundingInterval() is not supported yet")
            }
            this.loadMarkets(false, Dict()).get()
            let market = this.market(Some(symbol))
            let symbolResolved: String = this.safeString(market, "symbol", symbol)
            if (!Truthy(market.jsGet("contract"))) {
                throw BadSymbol("${this.id} fetchFundingInterval() supports contract markets only")
            }
            let rates = this.fetchFundingIntervals(ArrayList<String>([symbolResolved]), params).get()
            let rate = this.safeDict(rates, symbolResolved, None)
            if (rate.isNone()) {
                throw NullResponse("${this.id} fetchFundingInterval() returned no data for ${symbolResolved}")
            }
            rate.getOrThrow()
        }
    }

    public open func fetchMarkOHLCV(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>> {
        return spawn {
            if (!this.hasMethodEnabled("fetchMarkOHLCV")) {
                throw NotSupported("${this.id} fetchMarkOHLCV() is not supported yet")
            }
            let request = Dict([("price", "mark")])
            this.fetchOHLCV(symbol, timeframe, since, limit, this.`extend`(request, params)).get()
        }
    }

    public open func fetchIndexOHLCV(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>> {
        return spawn {
            if (!this.hasMethodEnabled("fetchIndexOHLCV")) {
                throw NotSupported("${this.id} fetchIndexOHLCV() is not supported yet")
            }
            let request = Dict([("price", "index")])
            this.fetchOHLCV(symbol, timeframe, since, limit, this.`extend`(request, params)).get()
        }
    }

    public open func fetchPremiumIndexOHLCV(symbol: String, timeframe: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>> {
        return spawn {
            if (!this.hasMethodEnabled("fetchPremiumIndexOHLCV")) {
                throw NotSupported("${this.id} fetchPremiumIndexOHLCV() is not supported yet")
            }
            let request = Dict([("price", "premiumIndex")])
            this.fetchOHLCV(symbol, timeframe, since, limit, this.`extend`(request, params)).get()
        }
    }

    public open func fetchPositionADLRank(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchPositionsADLRank")) {
                throw NotSupported("${this.id} fetchPositionsADLRank() is not supported yet")
            }
            this.loadMarkets(false, Dict()).get()
            let market = this.market(Some(symbol))
            let symbolResolved: String = this.safeString(market, "symbol", symbol)
            let ranks = this.fetchPositionsADLRank(ArrayList<String>([symbolResolved]), params).get()
            if (ranks.size == 0) {
                throw NullResponse("${this.id} fetchPositionsADLRank() could not find a rank for ${symbolResolved}")
            }
            ranks[0]
        }
    }

    public open func fetchPositionHistory(symbol: String, since: ?Int64, limit: ?Int64, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            if (!this.hasMethodEnabled("fetchPositionsHistory")) {
                throw NotSupported("${this.id} fetchPositionHistory() is not supported yet")
            }
            this.fetchPositionsHistory(ArrayList<String>([symbol]), since, limit, params).get()
        }
    }

    public open func fetchMarginMode(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchMarginModes")) {
                throw NotSupported("${this.id} fetchMarginMode() is not supported yet")
            }
            let marginModes = this.fetchMarginModes(ArrayList<String>([symbol]), params).get()
            this.safeDict(marginModes, symbol, Dict())
        }
    }

    public open func fetchLeverage(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchLeverages")) {
                throw NotSupported("${this.id} fetchLeverage() is not supported yet")
            }
            let leverages = this.fetchLeverages(ArrayList<String>([symbol]), params).get()
            this.safeDict(leverages, symbol, Dict())
        }
    }

    public open func fetchMarketLeverageTiers(symbol: String, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            if (!this.hasMethodEnabled("fetchLeverageTiers")) {
                throw NotSupported("${this.id} fetchMarketLeverageTiers() is not supported yet")
            }
            let market = this.market(Some(symbol))
            if (!Truthy(market.jsGet("contract"))) {
                throw BadSymbol("${this.id} fetchMarketLeverageTiers() supports contract markets only")
            }
            let tiers = this.fetchLeverageTiers(ArrayList<String>([symbol]), Dict()).get()
            let marketTiers = this.safeList(tiers, symbol, ArrayList<Any>())
            let result = ArrayList<Dict>()
            for (item in marketTiers) {
                if (let Some(row) <- (item as Dict)) {
                    result.add(row)
                }
            }
            result
        }
    }

    public open func fetchOpenInterest(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchOpenInterests")) {
                throw NotSupported("${this.id} fetchOpenInterest() is not supported yet")
            }
            let openInterests = this.fetchOpenInterests(ArrayList<String>([symbol]), params).get()
            this.safeDict(openInterests, symbol, Dict())
        }
    }

    public open func fetchTradingFee(symbol: String, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("fetchTradingFees")) {
                throw NotSupported("${this.id} fetchTradingFee() is not supported yet")
            }
            let fees = this.fetchTradingFees(params).get()
            this.safeDict(fees, symbol, Dict())
        }
    }

    public open func createMarketBuyOrderWithCost(symbol: String, cost: Float64, params: Dict): Future<Dict> {
        return spawn {
            if (!this.safeBool(this.options, "createMarketBuyOrderRequiresPrice", false) && !this.hasMethodEnabled("createMarketBuyOrderWithCost")) {
                throw NotSupported("${this.id} createMarketBuyOrderWithCost() is not supported yet")
            }
            this.createOrder(symbol, "market", "buy", cost, Some(1.0), params).get()
        }
    }

    public open func createTriggerOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, triggerPrice: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (triggerPrice.isNone()) {
                throw ArgumentsRequired("${this.id} createTriggerOrder() requires a triggerPrice argument")
            }
            let paramsExtended = this.`extend`(params, Dict([("triggerPrice", triggerPrice.getOrThrow())]))
            if (!this.hasMethodEnabled("createTriggerOrder")) {
                throw NotSupported("${this.id} createTriggerOrder() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, paramsExtended).get()
        }
    }

    public open func createStopLossOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, stopLossPrice: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (stopLossPrice.isNone()) {
                throw ArgumentsRequired("${this.id} createStopLossOrder() requires a stopLossPrice argument")
            }
            let paramsExtended = this.`extend`(params, Dict([("stopLossPrice", stopLossPrice.getOrThrow())]))
            if (!this.hasMethodEnabled("createStopLossOrder")) {
                throw NotSupported("${this.id} createStopLossOrder() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, paramsExtended).get()
        }
    }

    public open func createTakeProfitOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, takeProfitPrice: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (takeProfitPrice.isNone()) {
                throw ArgumentsRequired("${this.id} createTakeProfitOrder() requires a takeProfitPrice argument")
            }
            let paramsExtended = this.`extend`(params, Dict([("takeProfitPrice", takeProfitPrice.getOrThrow())]))
            if (!this.hasMethodEnabled("createTakeProfitOrder")) {
                throw NotSupported("${this.id} createTakeProfitOrder() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, paramsExtended).get()
        }
    }

    public open func createTrailingAmountOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, trailingAmount: ?Float64, trailingTriggerPrice: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (trailingAmount.isNone()) {
                throw ArgumentsRequired("${this.id} createTrailingAmountOrder() requires a trailingAmount argument")
            }
            let query = Dict(params)
            query.add("trailingAmount", trailingAmount.getOrThrow())
            if (let Some(ttp) <- trailingTriggerPrice) {
                query.add("trailingTriggerPrice", ttp)
            }
            if (!this.hasMethodEnabled("createTrailingAmountOrder")) {
                throw NotSupported("${this.id} createTrailingAmountOrder() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, query).get()
        }
    }

    public open func createTrailingPercentOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, trailingPercent: ?Float64, trailingTriggerPrice: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (trailingPercent.isNone()) {
                throw ArgumentsRequired("${this.id} createTrailingPercentOrder() requires a trailingPercent argument")
            }
            let query = Dict(params)
            query.add("trailingPercent", trailingPercent.getOrThrow())
            if (let Some(ttp) <- trailingTriggerPrice) {
                query.add("trailingTriggerPrice", ttp)
            }
            if (!this.hasMethodEnabled("createTrailingPercentOrder")) {
                throw NotSupported("${this.id} createTrailingPercentOrder() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, query).get()
        }
    }

    public open func createReduceOnlyOrder(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            if (!this.hasMethodEnabled("createReduceOnlyOrder")) {
                throw NotSupported("${this.id} createReduceOnlyOrder() is not supported yet")
            }
            let query = this.`extend`(params, Dict([("reduceOnly", true)]))
            this.createOrder(symbol, `type`, side, amount, price, query).get()
        }
    }

    public open func setTakeProfitAndStopLossParams(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, takeProfit: ?Float64, stopLoss: ?Float64, params: Dict): Dict {
        if (takeProfit.isNone() && stopLoss.isNone()) {
            throw ArgumentsRequired("${this.id} createOrderWithTakeProfitAndStopLoss() requires either a takeProfit or stopLoss argument")
        }
        let takeProfitType = this.safeString(params, "takeProfitType", None)
        let takeProfitPriceType = this.safeString(params, "takeProfitPriceType", None)
        let takeProfitLimitPrice = this.safeString(params, "takeProfitLimitPrice", None)
        let takeProfitAmount = this.safeString(params, "takeProfitAmount", None)
        let stopLossType = this.safeString(params, "stopLossType", None)
        let stopLossPriceType = this.safeString(params, "stopLossPriceType", None)
        let stopLossLimitPrice = this.safeString(params, "stopLossLimitPrice", None)
        let stopLossAmount = this.safeString(params, "stopLossAmount", None)
        let paramsCopy = Dict(params)
        if (let Some(tp) <- takeProfit) {
            let request = Dict([("triggerPrice", tp)])
            if (let Some(v) <- takeProfitType) { request.add("type", v) }
            if (let Some(v) <- takeProfitPriceType) { request.add("priceType", v) }
            if (let Some(v) <- takeProfitLimitPrice) { request.add("price", this.parseToNumeric(v)) }
            if (let Some(v) <- takeProfitAmount) { request.add("amount", this.parseToNumeric(v)) }
            paramsCopy.add("takeProfit", request)
        }
        if (let Some(sl) <- stopLoss) {
            let request = Dict([("triggerPrice", sl)])
            if (let Some(v) <- stopLossType) { request.add("type", v) }
            if (let Some(v) <- stopLossPriceType) { request.add("priceType", v) }
            if (let Some(v) <- stopLossLimitPrice) { request.add("price", this.parseToNumeric(v)) }
            if (let Some(v) <- stopLossAmount) { request.add("amount", this.parseToNumeric(v)) }
            paramsCopy.add("stopLoss", request)
        }
        let keys = ArrayList<String>()
        keys.add("takeProfitType")
        keys.add("takeProfitPriceType")
        keys.add("takeProfitLimitPrice")
        keys.add("takeProfitAmount")
        keys.add("stopLossType")
        keys.add("stopLossPriceType")
        keys.add("stopLossLimitPrice")
        keys.add("stopLossAmount")
        this.omit(paramsCopy, keys)
    }

    public open func createOrderWithTakeProfitAndStopLoss(symbol: String, `type`: String, side: String, amount: Float64, price: ?Float64, takeProfit: ?Float64, stopLoss: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            let paramsValue = this.setTakeProfitAndStopLossParams(symbol, `type`, side, amount, price, takeProfit, stopLoss, params)
            if (!this.hasMethodEnabled("createOrderWithTakeProfitAndStopLoss")) {
                throw NotSupported("${this.id} createOrderWithTakeProfitAndStopLoss() is not supported yet")
            }
            this.createOrder(symbol, `type`, side, amount, price, paramsValue).get()
        }
    }

    public open func cancelOrderWithClientOrderId(clientOrderId: String, symbol: ?String, params: Dict): Future<Dict> {
        return spawn {
            let extendedParams = this.`extend`(params, Dict([("clientOrderId", clientOrderId)]))
            this.cancelOrder("", symbol, extendedParams).get()
        }
    }

    public open func editOrderWithClientOrderId(clientOrderId: String, symbol: String, `type`: String, side: String, amount: ?Float64, price: ?Float64, params: Dict): Future<Dict> {
        return spawn {
            let extendedParams = this.`extend`(params, Dict([("clientOrderId", clientOrderId)]))
            this.editOrder("", symbol, `type`, side, amount, price, extendedParams).get()
        }
    }

    public open func fetchOrderWithClientOrderId(clientOrderId: String, symbol: ?String, params: Dict): Future<Dict> {
        return spawn {
            let extendedParams = this.`extend`(params, Dict([("clientOrderId", clientOrderId)]))
            this.fetchOrder("", symbol, extendedParams).get()
        }
    }

    /**
     * setMarkets: index the fetched rows into the `markets` / `markets_by_id` tables and fold
     * the base/quote rows into `currencies` / `currencies_by_id` / `baseCurrencies` /
     * `quoteCurrencies` / `codes` (the TS base `setMarkets`).
     */
    public open func setMarkets(markets: ArrayList<?Dict>, currencies: Any): Dict {
        let values = ArrayList<Any>()
        let marketsById = Dict()
        let anyMarkets = ArrayList<Any>()
        for (m in markets) {
            if (let Some(d) <- m) {
                anyMarkets.add(d)
            }
        }
        // spot markets first: TS sortBy (markets, 'spot', true, true) → descending
        let marketValues = this.sortBy(anyMarkets, "spot", true, true, -1.0)
        let tradingFees = this.safeDict(this.fees, "trading", Dict())
        let defaultPrecision: Float64 = if ((this.precisionMode ?? DECIMAL_PLACES) == DECIMAL_PLACES) { 8.0 } else { 1e-8 }
        for (i in 0..marketValues.size) {
            let value = this.safeDict(marketValues, i, Dict())
            let valueDefined = Dict()
            for (k in value.keys()) {
                let v = value.jsGet(k)
                if (!IsNull(v)) {
                    valueDefined.add(k, v)
                }
            }
            // Shallow defaults: deep-copying every nested info payload would double the
            // market graph for large venues (binance ~4.8k markets) and blow a small heap.
            let market = Dict(valueDefined)
            if ((!market.contains("precision") || IsNull(market.jsGet("precision"))) && !IsNull(this.precision)) {
                market.add("precision", this.precision)
            }
            if (!market.contains("limits") || IsNull(market.jsGet("limits"))) {
                market.add("limits", this.limits)
            }
            for (feeKey in ["taker", "maker", "tierBased", "percentage"]) {
                if (tradingFees.contains(feeKey) && !IsNull(tradingFees.jsGet(feeKey))) {
                    if (!market.contains(feeKey) || IsNull(market.jsGet(feeKey))) {
                        market.add(feeKey, tradingFees.jsGet(feeKey))
                    }
                }
            }
            if (this.safeBool(market, "linear", false)) {
                market.add("subType", "linear")
            } else if (this.safeBool(market, "inverse", false)) {
                market.add("subType", "inverse")
            } else {
                market.add("subType", NULL)
            }
            let id = this.safeString(market, "id", "")
            if (!marketsById.contains(id)) {
                marketsById.add(id, ArrayList<Any>())
            }
            if (let Some(bucket) <- (marketsById.jsGet(id) as ArrayList<Any>)) {
                bucket.add(market)
            }
            values.add(market)
        }
        let bySymbolRows = ArrayList<Any>()
        for (v in values) {
            let m = AsDict(v)
            if (this.safeString(m, "symbol", None).isSome()) {
                bySymbolRows.add(v)
            }
        }
        this.markets = Some(AsDict(this.mapToSafeMap(this.indexBy(bySymbolRows, "symbol", Dict()))))
        this.markets_by_id = Some(AsDict(this.mapToSafeMap(marketsById)))
        let marketsSortedBySymbol = this.keysort(this.markets.getOrThrow())
        let marketsSortedById = this.keysort(this.markets_by_id.getOrThrow())
        this.symbols = marketsSortedBySymbol.keys()
        this.ids = marketsSortedById.keys()
        var numCurrencies: Int64 = 0
        if (let Some(currInput) <- (currencies as Dict)) {
            numCurrencies = currInput.keys().size
        }
        if (numCurrencies > 0) {
            this.currencies = AsDict(this.mapToSafeMap(this.deepExtend(this.currencies, currencies)))
        } else {
            let baseCurrencies = ArrayList<Any>()
            let quoteCurrencies = ArrayList<Any>()
            for (i in 0..values.size) {
                let market = AsDict(values[i])
                let marketPrecision = this.safeDict(market, "precision", Dict())
                if (market.contains("base")) {
                    let baseId = this.safeString2(market, "baseId", "base", None)
                    let baseNumericId = this.safeInteger(market, "baseNumericId", None)
                    let baseCode = this.safeString(market, "base", None)
                    let currency = this.safeCurrencyStructure(Dict([
                        ("id", OptToAny(baseId)),
                        ("numericId", OptToAny(baseNumericId)),
                        ("code", OptToAny(baseCode)),
                        ("precision", OptToAny(this.safeNumber2(marketPrecision, "base", "amount", defaultPrecision)))]))
                    baseCurrencies.add(currency)
                }
                if (market.contains("quote")) {
                    let quoteId = this.safeString2(market, "quoteId", "quote", None)
                    let quoteNumericId = this.safeInteger(market, "quoteNumericId", None)
                    let quoteCode = this.safeString(market, "quote", None)
                    let currency = this.safeCurrencyStructure(Dict([
                        ("id", OptToAny(quoteId)),
                        ("numericId", OptToAny(quoteNumericId)),
                        ("code", OptToAny(quoteCode)),
                        ("precision", OptToAny(this.safeNumber2(marketPrecision, "quote", "price", defaultPrecision)))]))
                    quoteCurrencies.add(currency)
                }
            }
            let basesSorted = this.sortBy(baseCurrencies, "code", false, "", 1.0)
            let quotesSorted = this.sortBy(quoteCurrencies, "code", false, "", 1.0)
            this.baseCurrencies = Some(AsDict(this.mapToSafeMap(this.indexBy(basesSorted, "code", Dict()))))
            this.quoteCurrencies = Some(AsDict(this.mapToSafeMap(this.indexBy(quotesSorted, "code", Dict()))))
            let grouped = this.groupBy(this.arrayConcat(basesSorted, quotesSorted), "code", Dict())
            let resulting = ArrayList<Any>()
            for (code in grouped.keys()) {
                let group = this.safeList(grouped, code, ArrayList<Any>())
                var highest = AsDict(group[0])
                for (j in 1..group.size) {
                    let cur = AsDict(group[j])
                    let cp = this.safeNumber(cur, "precision", None)
                    let hp = this.safeNumber(highest, "precision", None)
                    if (cp.isNone() || hp.isNone()) {
                        continue
                    }
                    if (this.precisionMode == Option<Int64>.Some(TICK_SIZE)) {
                        if (hp.getOrThrow() > cp.getOrThrow()) {
                            highest = cur
                        }
                    } else if (cp.getOrThrow() > hp.getOrThrow()) {
                        highest = cur
                    }
                }
                resulting.add(highest)
            }
            let indexed = this.indexBy(this.sortBy(resulting, "code", false, "", 1.0), "code", Dict())
            this.currencies = AsDict(this.mapToSafeMap(this.deepExtend(this.currencies, indexed)))
        }
        this.currencies_by_id = this.indexBy(this.currencies, "id", Dict())
        let currenciesSortedByCode = this.keysort(this.currencies)
        this.codes = currenciesSortedByCode.keys()
        if (this.markets.isNone()) {
            throw ExchangeError("${this.id} setMarkets() markets not set")
        }
        this.markets.getOrThrow()
    }

    /** loadMarkets: fetch once (or on reload), optionally fold fetchCurrencies, then index. */
    public open func loadMarkets(reload: Bool, params: Dict): Future<Dict> {
        return spawn {
            this.ensureDescribed()
            if (!reload) {
                if (let Some(existing) <- this.markets) {
                    if (this.markets_by_id.isNone()) {
                        let rows = ArrayList<?Dict>()
                        for (k in existing.keys()) {
                            if (let Some(d) <- (existing.jsGet(k) as Dict)) {
                                rows.add(Some(d))
                            }
                        }
                        return this.setMarkets(rows, NULL)
                    }
                    return existing
                }
            }
            var currencies: Any = NULL
            let fetchesCurrencies = (this.has.jsGet("fetchCurrencies") as Bool) == Option<Bool>.Some(true)
            if (fetchesCurrencies) {
                let fetched = this.fetchCurrencies(Dict()).get()
                currencies = fetched
                this.options.add("cachedCurrencies", fetched)
            }
            let markets = this.fetchMarkets(params).get()
            if (this.options.contains("cachedCurrencies")) {
                this.options.remove("cachedCurrencies")
            }
            this.setMarkets(markets, currencies)
        }
    }

    /**
     * Default signing: `urls.api[api[0]] + version + '/' + path`, GET folds params into the
     * query string, other methods JSON-encode the body. Every exchange with bespoke auth
     * overrides this (the generated `sign` wins).
     */
    public open func sign(path: String, api: ArrayList<String>, method: String, params: Dict): Dict {
        let apiUrls = AsDict(this.urls.jsGet("api"))
        let section = api[0]
        let base = this.safeString(apiUrls, section, None)
        if (base.isNone()) {
            throw NotSupported("${this.id} has no API URL for '${section}'")
        }
        let version = this.version ?? ""
        let url = "${base.getOrThrow()}${version}/${path}"
        var finalUrl = url
        var body: ?String = None
        let headers = Dict()
        if (method == "GET" || method == "HEAD") {
            let query = this.urlencode(params, false)
            if (query.size > 0) {
                finalUrl = "${url}?${query}"
            }
        } else {
            headers.add("Content-Type", "application/json")
            body = this.json(params, NULL)
        }
        let signed = Dict()
        signed.add("url", finalUrl)
        signed.add("method", method)
        signed.add("headers", headers)
        if (let Some(b) <- body) {
            signed.add("body", b)
        } else {
            signed.add("body", NULL)
        }
        signed
    }

    /** json: TS JSON.stringify — NULL (undefined) object properties are omitted. */
    public open func json(o: Any, params: Any): String {
        JsonStringify(o, params)
    }

    /** jsonStringifyWithNull: TS JSON.stringify with undefined mapped to explicit null. */
    public open func jsonStringifyWithNull(o: Any): String {
        JsonStringifyWithNull(o)
    }

    /** handleErrors default: undefined (unhandled) — the HTTP status map decides next. */
    public open func handleErrors(code: Int64, reason: String, url: String, method: String, headers: Dict, body: String, response: Any, requestHeaders: ?Dict, requestBody: ?String): ?Bool {
        return None
    }

    /** handleHttpStatusCode: maps a status code onto the typed error in `httpExceptions`. */
    public open func handleHttpStatusCode(code: Int64, reason: String, url: String, method: String, body: String): Unit {
        this.ensureDescribed()
        let codeAsString = code.toString()
        if (this.httpExceptions.contains(codeAsString)) {
            let errorClass = AnyToStr(this.httpExceptions.jsGet(codeAsString))
            throw ErrorFactoryOf(errorClass, "${this.id} ${method} ${url} ${codeAsString} ${reason} ${body}")
        }
    }

    /** TS calculateRateLimiterCost default: `config['cost'] ?? 1`. */
    public open func calculateRateLimiterCost(api: ArrayList<String>, method: String, path: String, params: Dict, config: Dict): ?Float64 {
        this.safeNumber(config, "cost", Some(1.0))
    }

    private let throttlerLock = Mutex()
    private var throttlerRateLimit: Float64 = -1.0
    private var throttlerWindowSize: Float64 = -1.0
    private var throttlerAlgorithm: String = ""

    private func resolveThrottler(): Throttler {
        let currentRateLimit = this.rateLimit ?? 2000.0
        var resolved: ?Throttler = None
        synchronized(this.throttlerLock) {
            var sameConfig = this.throttlerRateLimit == currentRateLimit
            sameConfig = sameConfig && (this.throttlerWindowSize == this.rollingWindowSize)
            sameConfig = sameConfig && (this.throttlerAlgorithm == this.rateLimiterAlgorithm)
            if (let Some(existing) <- this.throttler) {
                if (sameConfig) {
                    resolved = Some(existing)
                }
            }
            if (resolved.isNone()) {
                let created = Throttler(currentRateLimit, this.rollingWindowSize, this.rateLimiterAlgorithm)
                this.throttler = Some(created)
                this.throttlerRateLimit = currentRateLimit
                this.throttlerWindowSize = this.rollingWindowSize
                this.throttlerAlgorithm = this.rateLimiterAlgorithm
                resolved = Some(created)
            }
        }
        resolved.getOrThrow()
    }

    /** TS initRestRateLimiter: rebuilds the tokenBucket config and throttler. */
    public open func initRestRateLimiter(): Unit {
        let rl = this.rateLimit ?? 2000.0
        let refillRate: Float64 = if (rl > 0.0) { 1.0 / rl } else { 9223372036854775807.0 }
        let useLeaky = (this.rollingWindowSize == 0.0) || (this.rateLimiterAlgorithm == "leakyBucket")
        let algorithm = if (useLeaky) { "leakyBucket" } else { "rollingWindow" }
        let defaultBucket = Dict([
            ("delay", 0.001), ("capacity", 1.0), ("cost", 1.0), ("refillRate", refillRate),
            ("algorithm", algorithm), ("windowSize", this.rollingWindowSize), ("rateLimit", rl)])
        let existing = this.tokenBucket ?? Dict()
        this.tokenBucket = this.`extend`(defaultBucket, existing)
        synchronized(this.throttlerLock) {
            this.throttler = None
        }
    }

    /** TS throttle(cost): blocks until the exchange rate limiter admits `cost`. */
    public open func throttle(cost: Float64): Unit {
        this.resolveThrottler().throttle(cost)
    }

    public open func throttle(): Unit {
        this.throttle(1.0)
    }

    /** TS fetch: merge base headers + User-Agent (default chrome) ahead of request headers. */
    func selectFetchMockResponse(url: String): Any {
        if (let Some(byUrl) <- this.fetchMockByUrl) {
            let fragments = byUrl.keys()
            for (fragment in fragments) {
                if (url.jsIndexOf(fragment) >= 0) {
                    return byUrl.jsGet(fragment)
                }
            }
            if (fragments.size > 0) {
                return byUrl.jsGet(fragments[0])
            }
            return NULL
        }
        this.fetchMockResponse
    }

    /** TS checkProxySettings/checkConflictingProxies: only one proxy family may be configured. */
    func checkProxyConflicts(): Unit {
        let used = ArrayList<String>()
        if (this.proxyUrl.isSome() && this.proxyUrl.getOrThrow().size > 0) { used.add("proxyUrl") }
        if (this.httpProxy.isSome() && this.httpProxy.getOrThrow().size > 0) { used.add("httpProxy") }
        if (this.httpsProxy.isSome() && this.httpsProxy.getOrThrow().size > 0) { used.add("httpsProxy") }
        if (this.socksProxy.isSome() && this.socksProxy.getOrThrow().size > 0) { used.add("socksProxy") }
        if (used.size > 1) {
            throw InvalidProxySettings("${this.id} you have multiple conflicting proxy settings (${joinStrings(used, ", ")}), please use only one")
        }
    }

    func prepareRequestHeaders(headers: Dict): Dict {
        let requestHeaders = this.`extend`(this.headers, headers)
        var agentValue: Any = this.userAgent
        if (IsNull(agentValue)) {
            let defaultUa = this.safeString(this.userAgents, "chrome", None)
            if (let Some(ua) <- defaultUa) {
                agentValue = ua
            }
        }
        if (let Some(uaStr) <- (agentValue as String)) {
            if (uaStr.size > 0 && !requestHeaders.contains("User-Agent")) {
                requestHeaders.add("User-Agent", uaStr)
            }
        } else if (let Some(uaDict) <- (agentValue as Dict)) {
            if (uaDict.contains("User-Agent")) {
                for (key in uaDict.keys()) {
                    if (!requestHeaders.contains(key)) {
                        requestHeaders.add(key, uaDict.jsGet(key))
                    }
                }
            }
        }
        requestHeaders
    }

    func resolveProxyForUrl(url: String): ?String {
        if (url.startsWith("https://")) {
            if (let Some(proxy) <- this.httpsProxy) {
                if (proxy.size > 0) { return Some(proxy) }
            }
            if (let Some(httpProxy) <- this.httpProxy) {
                if (httpProxy.size > 0) { return Some(httpProxy) }
            }
        } else {
            if (let Some(httpProxy) <- this.httpProxy) {
                if (httpProxy.size > 0) { return Some(httpProxy) }
            }
        }
        if (let Some(socksProxy) <- this.socksProxy) {
            if (socksProxy.size > 0) { return Some(socksProxy) }
        }
        None
    }

    /**
     * fetch2: TS pipeline — throttle -> sign -> fetch -> trim body -> parseJson (never throws) ->
     * last_* bookkeeping -> handleErrors for every status -> handleHttpStatusCode -> return
     * parsedBody or raw bodyText. Retries OperationFailed up to maxRetriesOnFailure.
     */
    public open func fetch2(path: String, api: ArrayList<String>, method: String, params: Dict, config: Dict): Future<Any> {
        return spawn {
            this.ensureDescribed()
            if (this.enableRateLimit) {
                let costOpt = this.calculateRateLimiterCost(api, method, path, params, config)
                let costValue: Float64 = if (let Some(c) <- costOpt) { c } else { 1.0 }
                this.throttle(costValue)
            }
            let retriesResult = this.handleOptionIntegerAndParams(params, path, "maxRetriesOnFailure", 0.0)
            var maxRetries = retriesResult[0]
            if (maxRetries < 0) { maxRetries = 0 }
            let paramsAfterRetries = retriesResult[1]
            let delayResult = this.handleOptionIntegerAndParams(paramsAfterRetries, path, "maxRetriesOnFailureDelay", 0.0)
            let retryDelay = delayResult[0]
            let fetchParams = delayResult[1]
            var attempt: Int64 = 0
            while (true) {
                var fetchData: Dict = Dict()
                let cacheEnabled = this.fetchHistoryCacheSize > 0
                if (cacheEnabled) {
                    fetchData = Dict([("request", NULL), ("response", Dict([("body", NULL)])), ("error", NULL)])
                }
                var failed: ?Exception = None
                let outcome: Any = try {
                    this.fetch2Once(path, api, method, fetchParams)
                } catch (e: Exception) {
                    failed = Some(e)
                    NULL
                }
                if (let Some(err) <- failed) {
                    if (cacheEnabled) {
                        fetchData.add("error", err)
                        this.addFetchCache(fetchData)
                    }
                    if (err is OperationFailed && attempt < maxRetries) {
                        if (this.verbose) {
                            let nextAttempt = attempt + 1
                            this.log(ArrayList<Any>(["Request failed with the error: ", err.message, ", retrying ", nextAttempt.toString(), " of ", maxRetries.toString(), "..."]))
                        }
                        if (retryDelay != 0) {
                            TimeSleepMs(retryDelay)
                        }
                        attempt += 1
                        continue
                    }
                    throw err
                }
                if (cacheEnabled) {
                    fetchData.add("response", Dict([("body", outcome)]))
                    this.addFetchCache(fetchData)
                }
                return outcome
            }
            NULL
        }
    }

    private func fetch2Once(path: String, api: ArrayList<String>, method: String, params: Dict): Any {
        this.lastRestRequestTimestamp = this.milliseconds()
        let signed = this.sign(path, api, method, params)
        let urlOpt = this.safeString(signed, "url", None)
        if (urlOpt.isNone()) {
            throw ExchangeError("${this.id} sign() returned no URL")
        }
        let url = urlOpt.getOrThrow()
        let signedHeaders = this.safeDict(signed, "headers", Dict())
        let bodyText = this.safeString(signed, "body", None)
        this.last_request_headers = signedHeaders
        this.last_request_body = bodyText
        this.last_request_url = url
        this.last_request_path = path
        if (this.enableFetchMock) {
            this.fetchMockCount += 1
            if (this.stopAfterFirstRequest) {
                throw InvalidProxySettings("${this.id} request fixture stops after the first request")
            }
            return this.selectFetchMockResponse(url)
        }
        this.checkProxyConflicts()
        let requestHeaders = this.prepareRequestHeaders(signedHeaders)
        let timeoutMs = (this.timeout ?? Int64(10000))
        if (this.verbose) {
            this.log(ArrayList<Any>(["fetch Request:\n", this.id, " ", method, " ", url, "\nRequestHeaders:\n", requestHeaders, "\nRequestBody:\n", (bodyText ?? ""), "\n"]))
        }
        let result = HttpFetchOptions(url, method, requestHeaders, bodyText, timeoutMs, this.resolveProxyForUrl(url), this.validateServerSsl)
        if (result.status >= 300 && result.status < 400) {
            throw NetworkError("${this.id} ${method} ${url} HTTP ${result.status.toString()} redirect is not followed")
        }
        let statusText = HttpStatusText(result.status)
        let responseHeaders = result.headers
        let bodyRaw = result.body.trim()
        let parsedBody = this.parseJson(Option<String>.Some(bodyRaw))
        if (this.enableLastResponseHeaders) {
            this.last_response_headers = Some(responseHeaders)
        }
        if (this.enableLastHttpResponse) {
            this.last_http_response = bodyRaw
        }
        if (this.enableLastJsonResponse) {
            this.last_json_response = parsedBody
        }
        if (this.verbose) {
            this.log(ArrayList<Any>(["handleRestResponse:\n", this.id, " ", method, " ", url, " ", result.status.toString(), " ", statusText, "\nResponseHeaders:\n", responseHeaders, "\nResponseBody:\n", bodyRaw, "\n"]))
        }
        let skipFurther = this.handleErrors(result.status, statusText, url, method, responseHeaders, bodyRaw, parsedBody, signedHeaders, bodyText)
        if (skipFurther.isNone()) {
            this.handleHttpStatusCode(result.status, statusText, url, method, bodyRaw)
            if (result.status >= 400) {
                throw ExchangeError("${this.id} ${method} ${url} HTTP ${result.status.toString()} ${bodyRaw}")
            }
        } else if (let Some(handled) <- skipFurther) {
            if (!handled && result.status >= 400) {
                throw ExchangeError("${this.id} ${method} ${url} HTTP ${result.status.toString()} ${bodyRaw}")
            }
        }
        let parsedBodyDefined = this.isParsedBodyDefined(parsedBody)
        if (parsedBodyDefined && !(parsedBody is ArrayList<Any>) && this.returnResponseHeaders) {
            if (let Some(responseObject) <- (parsedBody as Dict)) {
                responseObject.add("responseHeaders", responseHeaders)
            }
        }
        if (parsedBodyDefined) {
            return parsedBody
        }
        bodyRaw
    }

    func isParsedBodyDefined(value: Any): Bool {
        if (IsNull(value)) { return false }
        if (let Some(b) <- (value as Bool)) { return b }
        if (let Some(i) <- (value as Int64)) { return i != 0 }
        if (let Some(f) <- (value as Float64)) { return f != 0.0 && !f.isNaN() }
        if (let Some(s) <- (value as String)) { return s.size > 0 }
        true
    }

    public open func request(path: String, api: ArrayList<String>, method: String, params: Dict, config: Any): Future<Any> {
        var configDict = Dict()
        if (let Some(d) <- (config as Dict)) {
            configDict = d
        } else if (config is Int64 || config is Float64) {
            configDict.add("cost", config)
        }
        this.fetch2(path, api, method, params, configDict)
    }

    // -----------------------------------------------------------------------
    // pending integrations (fail loud, never silently)
    // -----------------------------------------------------------------------

    /** hmac: hex by default, base64 or raw bytes with digest="base64"/"binary" (TS `Digest`). */
    public open func hmac(data: Any, secret: Any, alg: Any, digest: ?String): Any {
        let algo = this.cryptoAlgoName(alg)
        let mac = HmacBytes(CryptoBytes(data), CryptoBytes(secret), algo)
        let dg = digest ?? "hex"
        if (dg == "base64") { return Base64Encode(mac) }
        if (dg == "binary") { return mac }
        BytesToHex(mac)
    }

    /** hash: hex by default, base64 or raw bytes with digest="base64"/"binary" (TS `Digest`). */
    public open func hash(data: Any, alg: Any, digest: ?String): Any {
        let algo = this.cryptoAlgoName(alg)
        let result = DigestBytes(algo, CryptoBytes(data))
        let dg = digest ?? "hex"
        if (dg == "base64") { return Base64Encode(result) }
        if (dg == "binary") { return result }
        BytesToHex(result)
    }

    // -----------------------------------------------------------------------
    // second wave: TS base helpers (functions/* + Exchange.ts) for the 106 sweep
    // -----------------------------------------------------------------------

    public open func isEmpty(value: Any): Bool {
        if (IsNull(value)) { return true }
        if (let Some(listParams) <- (value as ListParams)) { return listParams.items().size < 1 }
        if (let Some(list) <- (value as ArrayList<Any>)) { return list.size < 1 }
        if (let Some(d) <- (value as Dict)) { return d.size < 1 }
        false
    }

    public open func isEmptyString(value: Any): Bool {
        if (IsNull(value)) { return true }
        if (let Some(s) <- (value as String)) { return s.size == 0 }
        false
    }

    public open func strip(s: String): String {
        let bytes = s.toArray()
        var start = 0
        var end = bytes.size
        while (start < end && IsSpaceByte(bytes[start])) { start += 1 }
        while (end > start && IsSpaceByte(bytes[end - 1])) { end -= 1 }
        String.fromUtf8(bytes[start..end])
    }

    public open func isDictionary(value: Any): Bool {
        value is Dict
    }

    public open func isJsonEncodedObject(value: Any): Bool {
        if (let Some(s) <- (value as String)) {
            if (s.size > 0) {
                let first = s.toArray()[0]
                return first == b'{' || first == b'['
            }
        }
        false
    }

    /** TS `keysort (x)` — a Dict copy with the keys sorted ascending. */
    public open func keysort(x: Any): Dict {
        this.keysort(x, Dict())
    }

    public open func keysort(x: Any, out: Dict): Dict {
        if (let Some(d) <- (x as Dict)) {
            let sorted = this.sort(d.keys())
            for (key in sorted) {
                out.add(key, d.jsGet(key))
            }
        }
        out
    }

    /** sortBy2: stable two-key sort (TS `sortBy2 (array, key1, key2, descending, direction)`). */
    public open func sortBy2(array: Any, key1: Any, key2: Any, descending: Bool, direction: Float64): ArrayList<Any> {
        let rows = AsArr(array)
        let out = ArrayList<Any>()
        for (i in 0..rows.size) { out.add(rows[i]) }
        let dir = if (direction < 0.0) { Int64(-1) } else { Int64(1) }
        var i = 1
        while (i < out.size) {
            let cur = out[i]
            var j = i - 1
            while (j >= 0) {
                let cmp = this.sortCompare(out[j], cur, key1, key2, descending)
                if (cmp * dir > 0) {
                    out[j + 1] = out[j]
                    j -= 1
                } else {
                    break
                }
            }
            out[j + 1] = cur
            i += 1
        }
        out
    }

    func sortCompare(a: Any, b: Any, key1: Any, key2: Any, descending: Bool): Int64 {
        let c1 = this.compareSortValues(SafeValue(a, key1), SafeValue(b, key1))
        if (c1 != 0) { return c1 }
        this.compareSortValues(SafeValue(a, key2), SafeValue(b, key2))
    }

    func compareSortValues(a: Any, b: Any): Int64 {
        if (let Some(sa) <- (a as String)) {
            if (let Some(sb) <- (b as String)) {
                if (sa < sb) { return -1 }
                if (sa > sb) { return 1 }
                return 0
            }
        }
        let na = Num(a)
        let nb = Num(b)
        if (na < nb) { return -1 }
        if (na > nb) { return 1 }
        0
    }

    public open func arraysConcat(arraysOfArrays: Any): ArrayList<Any> {
        var result = ArrayList<Any>()
        let rows = AsArr(arraysOfArrays)
        for (i in 0..rows.size) {
            result = this.arrayConcat(result, AsArr(rows[i]))
        }
        result
    }

    public open func arraySlice(array: ArrayList<String>, first: Float64, second: ?Int64): ArrayList<String> {
        let out = ArrayList<String>()
        let (from, to) = arraySliceRange(array.size, first, second)
        var i = from
        while (i < to) {
            out.add(array[i])
            i += 1
        }
        out
    }

    public open func arraySlice(array: Any, first: Float64, second: ?Int64): ArrayList<Any> {
        let out = ArrayList<Any>()
        if (let Some(like) <- (array as WsArrayLike)) {
            let rows = like.items()
            let (from, to) = arraySliceRange(rows.size, first, second)
            var i = from
            while (i < to) {
                out.add(rows[i])
                i += 1
            }
            return out
        }
        if (let Some(list) <- (array as ArrayList<Any>)) {
            let (from, to) = arraySliceRange(list.size, first, second)
            var i = from
            while (i < to) {
                out.add(list[i])
                i += 1
            }
            return out
        }
        if (let Some(bytes) <- (array as Array<Byte>)) {
            let (from, to) = arraySliceRange(bytes.size, first, second)
            var i = from
            while (i < to) {
                out.add(bytes[i])
                i += 1
            }
            return out
        }
        if (let Some(s) <- (array as String)) {
            let bytes = s.toArray()
            let (from, to) = arraySliceRange(bytes.size, first, second)
            var i = from
            while (i < to) {
                out.add(bytes[i])
                i += 1
            }
            return out
        }
        out
    }

    public open func binaryLength(binary: Any): Int64 {
        if (let Some(b) <- (binary as Array<Byte>)) { return b.size }
        if (let Some(s) <- (binary as String)) { return s.toArray().size }
        if (let Some(l) <- (binary as ArrayList<Any>)) { return l.size }
        0
    }

    public open func intToBase16(elem: Any): String {
        if (let Some(i) <- (elem as Int64)) { return IntToHexString(i) }
        if (let Some(f) <- (elem as Float64)) { return IntToHexString(ToInt(f)) }
        if (let Some(b) <- (elem as BigInt)) { return b.toString(radix: 16).toAsciiLower() }
        if (let Some(s) <- (elem as String)) { return BigIntFromStringValue(s).toString(radix: 16).toAsciiLower() }
        IntToHexString(ToInt(Num(elem)))
    }

    public open func stringToBase64(s: Any): String {
        Base64Encode(CryptoBytes(s))
    }

    public open func base64ToBinary(s: Any): Array<Byte> {
        Base64Decode(CryptoToString(s))
    }

    public open func base16ToBinary(s: Any): Array<Byte> {
        HexToBytes(CryptoToString(s))
    }

    public open func binaryToBase16(b: Any): String {
        BytesToHex(CryptoBytes(b))
    }

    public open func binaryToBase64(b: Any): String {
        Base64Encode(CryptoBytes(b))
    }

    public open func ymd(timestamp: Any, infix: ?String, fullYear: Bool): String {
        let ms = ToInt(Num(timestamp))
        let iso = Iso8601(ms)
        let sep = infix ?? ""
        let yearText = if (fullYear) { iso[0..4] } else { iso[2..4] }
        yearText + sep + iso[5..7] + sep + iso[8..10]
    }

    public open func yyyymmdd(timestamp: Any, infix: ?String): String {
        this.ymd(timestamp, infix, true)
    }

    public open func ymdhms(timestamp: Any, infix: ?String): String {
        let ms = ToInt(Num(timestamp))
        let iso = Iso8601(ms)
        let sep = infix ?? " "
        iso[0..4] + "-" + iso[5..7] + "-" + iso[8..10] + sep + iso[11..13] + ":" + iso[14..16] + ":" + iso[17..19]
    }

    public open func nonce(): Int64 {
        this.seconds()
    }

    public open func microseconds(): Int64 {
        Now() * 1000
    }

    public open func randNumber(size: Int64): Int64 {
        var seed = Now() % 2147483648
        var number: Int64 = 0
        var i = 0
        while (i < size) {
            seed = (seed * 1103515245 + 12345) % 2147483648
            let digit = (seed / 65536) % 10
            number = number * 10 + digit
            i += 1
        }
        number
    }

    public open func uuid16(): String {
        uuidCounter += 1
        let v1 = Now() ^ (uuidCounter * 0x9E3779B1)
        let hex = HexOf(v1, 16)
        hex[0..16]
    }

    public open func uuid16(a: Any): String {
        this.uuid16()
    }

    public open func getCcxtVersion(): String {
        "4.6.0"
    }

    public open func exceptionMessage(exc: Any, includeStack: Bool): String {
        if (let Some(e) <- (exc as Exception)) {
            return "[Exception] ${e.message}"
        }
        "[Exception] ${AnyToStr(exc)}"
    }

    public open func removeKeysFromDict(dict: Dict, removeKeys: ArrayList<String>): Dict {
        let out = Dict()
        for (key in dict.keys()) {
            var skip = false
            for (i in 0..removeKeys.size) {
                if (removeKeys[i] == key) {
                    skip = true
                    break
                }
            }
            if (!skip) {
                out.add(key, dict.jsGet(key))
            }
        }
        out
    }

    public open func addKeyInArrayItems(obj: Any, keyName: String): ArrayList<Dict> {
        let result = ArrayList<Dict>()
        if (let Some(d) <- (obj as Dict)) {
            for (key in d.keys()) {
                let item = d.jsGet(key)
                if (IsNull(item)) { continue }
                if (let Some(itemDict) <- (item as Dict)) {
                    let copy = Dict(itemDict)
                    copy.add(keyName, key)
                    result.add(copy)
                }
            }
        }
        result
    }

    public open func findNearestCeiling(arr: ArrayList<Float64>, providedValue: Float64): Float64 {
        let n = arr.size
        var i = 0
        while (i < n) {
            if (providedValue <= arr[i]) { return arr[i] }
            i += 1
        }
        arr[n - 1]
    }

    public open func isLeveragedCurrency(currencyCode: String, checkBaseCoin: Bool, existingCurrencies: ?Dict): Bool {
        let suffixes = ArrayList<String>(["2L", "2S", "3L", "3S", "4L", "4S", "5L", "5S", "UP", "DOWN", "BULL", "BEAR"])
        for (i in 0..suffixes.size) {
            let suffix = suffixes[i]
            if (currencyCode.size >= suffix.size && currencyCode[(currencyCode.size - suffix.size)..currencyCode.size] == suffix) {
                if (!checkBaseCoin) { return true }
                let baseCode = currencyCode[0..(currencyCode.size - suffix.size)]
                if (let Some(existing) <- existingCurrencies) {
                    if (existing.contains(baseCode)) { return true }
                }
            }
        }
        false
    }

    public open func filterByLimit(array: Any, limit: ?Int64, key: Any, fromStart: Bool): ArrayList<Any> {
        let rows = AsArr(array)
        if (let Some(lim) <- limit) {
            let n = rows.size
            if (n > 0) {
                var ascending = true
                let first = this.safeFloat(rows[0], key, None)
                let last = this.safeFloat(rows[n - 1], key, None)
                if (first.isSome() && last.isSome()) {
                    ascending = last.getOrThrow() >= first.getOrThrow()
                }
                if (fromStart) {
                    if (ascending) {
                        let resolved = if (lim > n) { n } else { lim }
                        return this.arraySlice(rows, 0.0, resolved)
                    }
                } else if (!ascending) {
                    return this.arraySlice(rows, 0.0, lim)
                }
                return this.arraySlice(rows, Float64(-lim), None)
            }
        }
        rows
    }

    public open func filterOutByArray(objects: Any, key: String, values: Any, indexed: Bool): Any {
        let rows = this.toArray(objects)
        var emptyValues = IsNull(values)
        if (let Some(s) <- (values as String)) { emptyValues = s.size == 0 }
        if (let Some(b) <- (values as Bool)) { emptyValues = !b }
        if (emptyValues) {
            if (indexed) { return this.indexBy(rows, key, Dict()) }
            return rows
        }
        let unwanted = AsArr(values)
        let results = ArrayList<Any>()
        for (i in 0..rows.size) {
            let item = rows[i]
            if (!this.inArray(RawValue(item, key), unwanted)) {
                results.add(item)
            }
        }
        if (indexed) { return this.indexBy(results, key, Dict()) }
        results
    }

    public open func currencyId(code: ?String): ?String {
        if (let Some(c) <- code) {
            if (let Some(entry) <- this.currencies.get(c)) {
                let id = this.safeString(AsDict(entry), "id", None)
                if (id.isSome()) { return id }
            }
            let currencyValue = this.safeCurrency(c, None)
            let id2 = this.safeString(currencyValue, "id", None)
            if (id2.isSome()) { return id2 }
            return Some(c)
        }
        None
    }

    public open func commonCurrencyCode(code: String): String {
        if (!this.substituteCommonCurrencyCodes) { return code }
        this.safeString(this.commonCurrencies, code, code)
    }

    public open func feeToPrecision(symbol: ?String, fee: Any): ?String {
        if (IsNull(fee)) { return None }
        let market = this.market(symbol)
        let precision = this.safeDict(market, "precision", Dict())
        this.decimalToPrecision(fee, ROUND, precision.jsGet("price"), this.precisionMode, this.paddingMode)
    }

    public open func integerPrecisionToAmount(precision: ?String): ?String {
        if (let Some(prec) <- precision) {
            if (Precise.stringGe(prec, "0")) {
                return this.parsePrecision(prec)
            }
            let positive = Precise.stringAbs(prec) ?? ""
            let n = ToInt(Num(positive))
            var out = "1"
            var i = 0
            while (i < n - 1) {
                out = out + "0"
                i += 1
            }
            return Some(out + "0")
        }
        None
    }

    public open func convertMarketIdExpireDate(date: ?String): ?String {
        if (let Some(d) <- date) {
            let monthMapping = Dict([("JAN", "01"), ("FEB", "02"), ("MAR", "03"), ("APR", "04"), ("MAY", "05"), ("JUN", "06"), ("JUL", "07"), ("AUG", "08"), ("SEP", "09"), ("OCT", "10"), ("NOV", "11"), ("DEC", "12")])
            var datePadded = d
            if (d.size == 6) { datePadded = "0" + d }
            let year = datePadded[0..2]
            let monthName = datePadded[2..5]
            let month = this.safeString(monthMapping, monthName, None)
            let day = datePadded[5..7]
            if (let Some(m) <- month) {
                return Some(day + m + year)
            }
            throw BadSymbol("${this.id} invalid expiry date ${d}")
        }
        None
    }

    public open func convertExpireDateToMarketIdDate(date: ?String): ?String {
        if (let Some(d) <- date) {
            let year = d[0..2]
            let monthRaw = d[2..4]
            var month: ?String = None
            let day = d[4..6]
            if (monthRaw == "01") { month = Some("JAN") }
            else if (monthRaw == "02") { month = Some("FEB") }
            else if (monthRaw == "03") { month = Some("MAR") }
            else if (monthRaw == "04") { month = Some("APR") }
            else if (monthRaw == "05") { month = Some("MAY") }
            else if (monthRaw == "06") { month = Some("JUN") }
            else if (monthRaw == "07") { month = Some("JUL") }
            else if (monthRaw == "08") { month = Some("AUG") }
            else if (monthRaw == "09") { month = Some("SEP") }
            else if (monthRaw == "10") { month = Some("OCT") }
            else if (monthRaw == "11") { month = Some("NOV") }
            else if (monthRaw == "12") { month = Some("DEC") }
            if (let Some(m) <- month) {
                return Some(day + m + year)
            }
            throw BadSymbol("${this.id} invalid expiry date ${d}")
        }
        None
    }

    public open func marketCodes(codes: ?ArrayList<String>): ?ArrayList<String> {
        if (let Some(list) <- codes) {
            let result = ArrayList<String>()
            for (i in 0..list.size) {
                result.add(this.commonCurrencyCode(list[i]))
            }
            return Some(result)
        }
        None
    }

    public open func safeNumberN(obj: Any, arr: ArrayList<Any>, defaultNumber: ?Float64): ?Float64 {
        let value = this.safeStringN(obj, arr, None)
        if (let Some(text) <- value) {
            let n = Num(text)
            if (!n.isNaN()) { return Some(n) }
        }
        defaultNumber
    }

    public open func safeFloat(o: Any, k: Any, _default: ?Float64): ?Float64 {
        let v = SafeValue(o, k)
        if (IsNull(v)) { return _default }
        let n = Num(v)
        if (n.isNaN()) { return _default }
        Some(n)
    }

    public open func safeTimestamp2(o: Any, k1: Any, k2: Any, _default: ?Int64): ?Int64 {
        let first = SafeValue(o, k1)
        let second = SafeValue(o, k2)
        let chosen = if (!IsNull(first)) { first } else { second }
        if (IsNull(chosen)) { return _default }
        let n = Num(chosen)
        if (n.isNaN()) { return _default }
        Some(ToInt(n * 1000.0))
    }

    public open func safeStringUpper2(o: Any, k1: Any, k2: Any, _default: ?String): ?String {
        let first = this.safeString(o, k1, None)
        if (let Some(s) <- first) { return Some(s.toAsciiUpper()) }
        let second = this.safeString(o, k2, None)
        if (let Some(s2) <- second) { return Some(s2.toAsciiUpper()) }
        _default
    }

    public open func safeStringLowerN(o: Any, keys: ArrayList<Any>, _default: ?String): ?String {
        let v = this.safeStringN(o, keys, None)
        if (let Some(s) <- v) { return Some(s.toAsciiLower()) }
        _default
    }

    public open func safeTimestampN(o: Any, keys: ArrayList<Any>, _default: ?Int64): ?Int64 {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (IsNull(v)) { continue }
            let n = Num(v)
            if (n.isNaN()) { continue }
            return Some(ToInt(n * 1000.0))
        }
        _default
    }

    public open func safeFloatN(o: Any, keys: ArrayList<Any>, _default: ?Float64): ?Float64 {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (IsNull(v)) { continue }
            let n = Num(v)
            if (n.isNaN()) { continue }
            return Some(n)
        }
        _default
    }

    public open func safeIntegerProduct2(o: Any, k1: Any, k2: Any, factor: Float64, _default: ?Int64): ?Int64 {
        let first = SafeValue(o, k1)
        let second = SafeValue(o, k2)
        let chosen = if (!IsNull(first)) { first } else { second }
        if (IsNull(chosen)) { return _default }
        let n = Num(chosen)
        if (n.isNaN()) { return _default }
        Some(ToInt(n * factor))
    }

    public open func safeListN(o: Any, keys: ArrayList<Any>, _default: ?ArrayList<Any>): ?ArrayList<Any> {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (let Some(list) <- (v as ArrayList<Any>)) { return Some(list) }
        }
        _default
    }

    public open func safeListN(o: Any, keys: ArrayList<Any>, _default: ArrayList<Any>): ArrayList<Any> {
        let found = this.safeListN(o, keys, None)
        if (let Some(list) <- found) { return list }
        _default
    }

    public open func safeDictN(o: Any, keys: ArrayList<Any>, _default: ?Dict): ?Dict {
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (let Some(d) <- (v as Dict)) { return Some(d) }
        }
        _default
    }

    public open func safeDictN(o: Any, keys: ArrayList<Any>, _default: Dict): Dict {
        let found = this.safeDictN(o, keys, None)
        if (let Some(d) <- found) { return d }
        _default
    }

    public open func safeNetwork(network: Dict): Dict {
        let withdrawEnabled = this.safeBool(network, "withdraw", None)
        let depositEnabled = this.safeBool(network, "deposit", None)
        let limits = this.safeDict(network, "limits", Dict())
        let withdraw = this.safeDict(limits, "withdraw", Dict())
        let deposit = this.safeDict(limits, "deposit", Dict())
        var isEnabled: ?Bool = withdrawEnabled
        if (withdrawEnabled == Some(true)) {
            isEnabled = depositEnabled
        }
        let out = Dict()
        out.add("info", network.jsGet("info"))
        out.add("id", (this.safeString(network, "id", None) ?? NULL))
        out.add("name", (this.safeString(network, "name", None) ?? NULL))
        out.add("network", (this.safeString(network, "network", None) ?? NULL))
        var activeValue: Any = NULL
        if (let Some(en) <- isEnabled) { activeValue = en }
        out.add("active", activeValue)
        out.add("deposit", (depositEnabled ?? NULL))
        out.add("withdraw", (withdrawEnabled ?? NULL))
        out.add("fee", (this.safeNumber(network, "fee", None) ?? NULL))
        out.add("precision", (this.safeNumber(network, "precision", None) ?? NULL))
        let withdrawLimits = Dict()
        withdrawLimits.add("min", (this.safeNumber(withdraw, "min", None) ?? NULL))
        withdrawLimits.add("max", (this.safeNumber(withdraw, "max", None) ?? NULL))
        let depositLimits = Dict()
        depositLimits.add("min", (this.safeNumber(deposit, "min", None) ?? NULL))
        depositLimits.add("max", (this.safeNumber(deposit, "max", None) ?? NULL))
        let limitsOut = Dict()
        limitsOut.add("withdraw", withdrawLimits)
        limitsOut.add("deposit", depositLimits)
        out.add("limits", limitsOut)
        out
    }

    public open func selectNetworkKeyFromNetworks(currencyCode: String, networkCode: ?String, indexedNetworkEntries: Dict, isIndexedByUnifiedNetworkCode: Bool): ?String {
        let availableNetworkIds = indexedNetworkEntries.keys()
        let responseNetworksLength = availableNetworkIds.size
        if (let Some(nc) <- networkCode) {
            if (responseNetworksLength == 0) {
                throw NotSupported("${this.id} - ${nc} network did not return any result for ${currencyCode}")
            }
            let networkIdOrCode: ?String = if (isIndexedByUnifiedNetworkCode) { Some(nc) } else { this.networkCodeToId(nc, currencyCode) }
            if (let Some(nid) <- networkIdOrCode) {
                if (indexedNetworkEntries.contains(nid)) {
                    return Some(nid)
                }
                throw NotSupported("${this.id} - ${nid} network was not found for ${currencyCode}, use one of ${joinStrings(availableNetworkIds, ", ")}")
            }
            throw NotSupported("${this.id} - ${nc} network was not found for ${currencyCode}")
        }
        if (responseNetworksLength == 0) {
            throw NotSupported("${this.id} - no networks were returned for ${currencyCode}")
        }
        let defaultNetworks = this.safeDict(this.options, "defaultNetworks", Dict())
        let defaultNetworkCode = this.safeString(defaultNetworks, currencyCode, this.safeString(this.options, "defaultNetwork", None))
        let defaultNetworkId: ?String = if (isIndexedByUnifiedNetworkCode) { defaultNetworkCode } else { this.networkCodeToId(defaultNetworkCode, currencyCode) }
        if (let Some(dnid) <- defaultNetworkId) {
            if (indexedNetworkEntries.contains(dnid)) {
                return Some(dnid)
            }
        }
        throw NotSupported("${this.id} - can not determine the default network, please pass param[\"network\"] one from : ${joinStrings(availableNetworkIds, ", ")}")
    }

    public open func parseOrderBookBidAsk(bidask: Any, priceKey: Any, amountKey: Any, countOrIdKey: Any): ArrayList<?Float64> {
        let price = this.safeFloat(bidask, priceKey, None)
        let amount = this.safeFloat(bidask, amountKey, None)
        let countOrId = this.safeInteger(bidask, countOrIdKey, None)
        let out = ArrayList<?Float64>()
        out.add(price)
        out.add(amount)
        if (let Some(c) <- countOrId) {
            out.add(Some(Float64(c)))
        }
        out
    }

    public open func parseOrderBookBidsAsks(bidasks: Any, priceKey: Any, amountKey: Any, countOrIdKey: Any): ArrayList<Any> {
        let rows = this.toArray(bidasks)
        let result = ArrayList<Any>()
        for (i in 0..rows.size) {
            result.add(this.parseOrderBookBidAsk(rows[i], priceKey, amountKey, countOrIdKey))
        }
        result
    }

    public open func parseOrderBookBidAskL3(bidask: Any, priceKey: Any, amountKey: Any, countOrIdKey: Any): ArrayList<Any> {
        let price = this.safeFloat(bidask, priceKey, None)
        let amount = this.safeFloat(bidask, amountKey, None)
        let countOrId = this.safeString(bidask, countOrIdKey, None)
        let out = ArrayList<Any>()
        out.add(if (let Some(p) <- price) { p } else { NULL })
        out.add(if (let Some(a) <- amount) { a } else { NULL })
        if (let Some(c) <- countOrId) {
            out.add(c)
        }
        out
    }

    public open func parseOrderBookBidsAsksL3(bidasks: Any, priceKey: Any, amountKey: Any, countOrIdKey: Any): ArrayList<Any> {
        let rows = this.toArray(bidasks)
        let result = ArrayList<Any>()
        for (i in 0..rows.size) {
            result.add(this.parseOrderBookBidAskL3(rows[i], priceKey, amountKey, countOrIdKey))
        }
        result
    }

    public open func parseOrderBookL3(orderbook: Any, symbol: ?String, timestamp: ?Int64, bidsKey: String, asksKey: String, priceKey: Any, amountKey: Any, countOrIdKey: Any): Dict {
        let bids = this.parseOrderBookBidsAsksL3(this.safeList(orderbook, bidsKey, ArrayList<Any>()), priceKey, amountKey, countOrIdKey)
        let asks = this.parseOrderBookBidsAsksL3(this.safeList(orderbook, asksKey, ArrayList<Any>()), priceKey, amountKey, countOrIdKey)
        let out = Dict()
        out.add("symbol", (symbol ?? NULL))
        out.add("bids", this.sortBy(bids, 0, true, 0, Float64(-1)))
        out.add("asks", this.sortBy(asks, 0, false, 0, Float64(1)))
        out.add("timestamp", (timestamp ?? NULL))
        out.add("datetime", (this.iso8601(timestamp) ?? NULL))
        out.add("nonce", NULL)
        out
    }

    public open func parseCurrencies(rawCurrencies: Any): Dict {
        let result = Dict()
        let rows = this.toArray(rawCurrencies)
        for (i in 0..rows.size) {
            let parsed = this.parseCurrency(AsDict(rows[i]))
            if (let Some(d) <- (parsed as Dict)) {
                let code = this.safeString(d, "code", None)
                if (let Some(c) <- code) {
                    result.add(c, d)
                }
            }
        }
        result
    }

    /** parseCurrency stub: every exchange that loads currencies overrides this. */
    public open func parseCurrency(rawCurrency: Dict): Any {
        throw NotSupported("${this.id} parseCurrency() is not supported yet")
    }

    public open func parsePositions(positions: Any, symbols: ?ArrayList<String>, params: Dict): ArrayList<Dict> {
        let symbolsNormalized = this.marketSymbols(symbols, None, None, None, None)
        let rows = this.toArray(positions)
        let result = ArrayList<Dict>()
        for (i in 0..rows.size) {
            let position = this.`extend`(this.parsePosition(this.safeDict(rows, i, Dict()), None), params)
            result.add(position)
        }
        this.filterByArrayPositions(AnyList(result), "symbol", symbolsNormalized)
    }

    /** parsePosition stub: exchanges with positions override this. */
    public open func parsePosition(position: Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parsePosition() is not supported yet")
    }

    public open func parseAccounts(accounts: Any, params: Dict): ArrayList<Dict> {
        let rows = this.toArray(accounts)
        let result = ArrayList<Dict>()
        for (i in 0..rows.size) {
            let row = rows[i]
            let copy = this.`extend`(Dict(), if (let Some(d) <- (row as Dict)) { d } else { Dict() })
            let account = this.`extend`(this.parseAccount(copy), params)
            result.add(account)
        }
        result
    }

    /** parseAccount stub: exchanges with sub-accounts override this. */
    public open func parseAccount(account: Dict): Dict {
        throw NotSupported("${this.id} parseAccount() is not supported yet")
    }

    public open func loadAccounts(reload: Bool, params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            let current = this.accounts ?? ArrayList<Dict>()
            if (reload || current.size == 0) {
                this.accounts = Some(this.fetchAccounts(params).get())
            }
            let result = this.accounts ?? ArrayList<Dict>()
            this.accountsById = Some(this.indexBy(result, "id", Dict()))
            result
        }
    }

    public open func fetchAccounts(params: Dict): Future<ArrayList<Dict>> {
        return spawn {
            throw NotSupported("${this.id} fetchAccounts() is not supported yet")
        }
    }

    public open func parseOpenInterest(interest: ?Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseOpenInterest() is not supported yet")
    }

    public open func parseOpenInterests(response: Any, symbols: ?ArrayList<String>): Dict {
        let result = Dict()
        let rows = this.toArray(response)
        for (i in 0..rows.size) {
            let parsed = this.parseOpenInterest(this.safeDict(rows, i, None), None)
            let symbol = this.safeString(parsed, "symbol", None)
            if (let Some(s) <- symbol) {
                result.add(s, parsed)
            }
        }
        let filtered = this.filterByArray(result, "symbol", symbols, false)
        this.indexBy(filtered, "symbol", Dict())
    }

    public open func handlePostOnly(isMarketOrder: Bool, exchangeSpecificPostOnlyOption: Bool, params: Dict): (Bool, Dict) {
        let timeInForce = this.safeStringUpper(params, "timeInForce", None)
        let tif = timeInForce ?? ""
        let ioc = tif == "IOC"
        let fok = tif == "FOK"
        let po = tif == "PO"
        let postOnly = this.safeBool(params, "postOnly", false) || po || exchangeSpecificPostOnlyOption
        if (postOnly) {
            if (ioc || fok) {
                throw InvalidOrder("${this.id} postOnly orders cannot have timeInForce equal to ${tif}")
            } else if (isMarketOrder) {
                throw InvalidOrder("${this.id} market orders cannot be postOnly")
            } else {
                var keysToOmit: ArrayList<String> = ArrayList<String>()
                if (po) {
                    keysToOmit = ArrayList<String>(["timeInForce", "postOnly"])
                } else {
                    keysToOmit = ArrayList<String>(["postOnly"])
                }
                let paramsOmitted = this.omit(params, keysToOmit)
                return (true, paramsOmitted)
            }
        }
        (false, params)
    }

    public open func handleParamInteger(params: Dict, paramName: String, defaultValue: ?Int64): (?Int64, Dict) {
        var value: ?Int64 = None
        if (let Some(d) <- defaultValue) {
            value = Some(this.safeInteger(params, paramName, Float64(d)))
        } else {
            value = this.safeInteger(params, paramName, None)
        }
        var paramsOmitted = params
        if (value.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>([paramName]))
        }
        (value, paramsOmitted)
    }

    public open func handleParamInteger2(params: Dict, paramName1: String, paramName2: String, defaultValue: ?Int64): (?Int64, Dict) {
        var value: ?Int64 = None
        if (let Some(d) <- defaultValue) {
            value = Some(this.safeInteger2(params, paramName1, paramName2, d))
        } else {
            value = this.safeInteger2(params, paramName1, paramName2, None)
        }
        var paramsOmitted = params
        if (value.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>([paramName1, paramName2]))
        }
        (value, paramsOmitted)
    }

    public open func handleTimeInForce(params: Dict): ?String {
        let timeInForce = this.safeStringUpper(params, "timeInForce", None)
        if (let Some(tif) <- timeInForce) {
            let timeInForceOptions = this.safeDict(this.options, "timeInForce", Dict())
            let exchangeValue = this.safeString(timeInForceOptions, tif, None)
            if (exchangeValue.isNone()) {
                throw ExchangeError("${this.id} does not support timeInForce \"${tif}\"")
            }
            return exchangeValue
        }
        None
    }

    public open func handleOptionAndParams(params: Dict, methodName: String, optionName: String, defaultValue: Any): (Any, Dict) {
        this.ensureDescribed()
        let defaultOptionName = "default" + this.capitalize(optionName)
        var value: Any = NULL
        if (params.contains(optionName)) {
            value = params.jsGet(optionName)
        } else if (params.contains(defaultOptionName)) {
            value = params.jsGet(defaultOptionName)
        }
        if (!IsNull(value)) {
            let paramsOmitted = this.omit(params, ArrayList<String>([optionName, defaultOptionName]))
            return (value, paramsOmitted)
        }
        let caller = this.handleParamString(params, "callerMethodName", Some(methodName))
        let callerMethodName = caller[0]
        let paramsCaller = caller[1]
        var found: Any = NULL
        if (let Some(cmn) <- callerMethodName) {
            if (let Some(exchangeWide) <- this.safeDict(this.options, cmn, None)) {
                if (exchangeWide.contains(optionName)) {
                    found = exchangeWide.jsGet(optionName)
                } else if (exchangeWide.contains(defaultOptionName)) {
                    found = exchangeWide.jsGet(defaultOptionName)
                }
            }
        }
        if (IsNull(found)) {
            if (this.options.contains(optionName)) {
                found = this.options.jsGet(optionName)
            } else if (this.options.contains(defaultOptionName)) {
                found = this.options.jsGet(defaultOptionName)
            }
        }
        if (IsNull(found)) {
            found = defaultValue
        }
        (found, paramsCaller)
    }

    public open func handleOptionAndParams2(params: Dict, methodName1: String, optionName1: String, optionName2: String, defaultValue: Any): (Any, Dict) {
        let first = this.handleOptionAndParams(params, methodName1, optionName1, NULL)
        let value = first[0]
        let paramsOption1 = first[1]
        if (!IsNull(value)) {
            let paramsOmitted = this.omit(paramsOption1, ArrayList<String>([optionName2]))
            return (value, paramsOmitted)
        }
        this.handleOptionAndParams(paramsOption1, methodName1, optionName2, defaultValue)
    }

    public open func handleTriggerPricesAndParams(symbol: ?String, params: Dict, omitParams: Bool): (?String, ?String, ?String, Dict) {
        var triggerPrice: ?Float64 = this.safeNumber(params, "triggerPrice", None)
        if (triggerPrice.isNone()) {
            triggerPrice = this.safeNumber(params, "stopPrice", None)
        }
        var triggerPriceStr: ?String = None
        let stopLossPrice = this.safeNumber(params, "stopLossPrice", None)
        var stopLossPriceStr: ?String = None
        let takeProfitPrice = this.safeNumber(params, "takeProfitPrice", None)
        var takeProfitPriceStr: ?String = None
        let keysToOmit = ArrayList<String>()
        if (let Some(tp) <- triggerPrice) {
            if (omitParams) {
                keysToOmit.add("triggerPrice")
                keysToOmit.add("stopPrice")
            }
            triggerPriceStr = this.priceToPrecision(symbol, tp)
        }
        if (let Some(sl) <- stopLossPrice) {
            if (omitParams) {
                keysToOmit.add("stopLossPrice")
            }
            stopLossPriceStr = this.priceToPrecision(symbol, sl)
        }
        if (let Some(tk) <- takeProfitPrice) {
            if (omitParams) {
                keysToOmit.add("takeProfitPrice")
            }
            takeProfitPriceStr = this.priceToPrecision(symbol, tk)
        }
        let paramsOmitted = if (keysToOmit.size > 0) { this.omit(params, keysToOmit) } else { params }
        (triggerPriceStr, stopLossPriceStr, takeProfitPriceStr, paramsOmitted)
    }

    public open func convertTradingViewToOHLCV(ohlcvs: Any, timestamp: String, open: String, high: String, low: String, close: String, volume: String, ms: Bool): ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)> {
        let result = ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)>()
        let timestamps = this.safeList(ohlcvs, timestamp, ArrayList<Any>())
        let opens = this.safeList(ohlcvs, open, ArrayList<Any>())
        let highs = this.safeList(ohlcvs, high, ArrayList<Any>())
        let lows = this.safeList(ohlcvs, low, ArrayList<Any>())
        let closes = this.safeList(ohlcvs, close, ArrayList<Any>())
        let volumes = this.safeList(ohlcvs, volume, ArrayList<Any>())
        for (i in 0..timestamps.size) {
            var ts: ?Float64 = None
            if (ms) {
                ts = this.safeInteger(timestamps, i, None).map({ __x => Float64(__x) })
            } else {
                ts = this.safeTimestamp(timestamps, i, None).map({ __x => Float64(__x) })
            }
            let o = this.safeNumber(opens, i, None)
            let h = this.safeNumber(highs, i, None)
            let l = this.safeNumber(lows, i, None)
            let c = this.safeNumber(closes, i, None)
            let v = this.safeNumber(volumes, i, None)
            result.add((ts, o, h, l, c, v))
        }
        result
    }

    public open func parseTradingViewOHLCV(ohlcvs: Any, market: ?Dict, timeframe: ?String, since: ?Int64, limit: ?Int64): ArrayList<(?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64)> {
        let result = this.convertTradingViewToOHLCV(ohlcvs, "t", "o", "h", "l", "c", "v", false)
        this.parseOHLCVs(AnyList(result), market, timeframe ?? "1m", since, limit, false)
    }

    public open func assignDefaultDepositWithdrawFees(fee: Dict, currency: ?Dict): Dict {
        let feeDict = this.`extend`(Dict(), fee)
        let feeNetworks = this.safeDict(feeDict, "networks", Dict())
        let networkKeys = feeNetworks.keys()
        let numNetworks = networkKeys.size
        let currencyCode = this.safeString(currency, "code", None)
        for (i in 0..numNetworks) {
            let network = networkKeys[i]
            var isMatch = numNetworks == 1
            if (let Some(cc) <- currencyCode) {
                if (network == cc) { isMatch = true }
            }
            if (isMatch) {
                let networkFee = this.safeDict(feeNetworks, network, Dict())
                fee.add("withdraw", networkFee.jsGet("withdraw"))
                fee.add("deposit", networkFee.jsGet("deposit"))
            }
        }
        fee
    }

    private func fetchDepositAddressBaseCore(code: String, params: Dict): Dict {
        if (this.safeBool(this.has, "fetchDepositAddresses", false)) {
            let depositAddressesList = this.fetchDepositAddresses(ArrayList<String>([code]), params).get()
            let depositAddresses = this.indexBy(AnyList(depositAddressesList), "currency", Dict())
            let found = this.safeDict(depositAddresses, code, None)
            if (found.isNone()) {
                throw InvalidAddress("${this.id} fetchDepositAddress() could not find a deposit address for ${code}, make sure you have created a corresponding deposit address in your wallet on the exchange website")
            }
            return found.getOrThrow()
        }
        if (this.safeBool(this.has, "fetchDepositAddressesByNetwork", false)) {
            let network = this.safeString(params, "network", None)
            let paramsOmitted = this.omit(params, ArrayList<String>(["network"]))
            let addressStructures = this.fetchDepositAddressesByNetwork(code, paramsOmitted).get()
            if (let Some(net) <- network) {
                return this.safeDict(addressStructures, net, Dict())
            }
            let keys = addressStructures.keys()
            let key = if (keys.size > 0) { keys[0] } else { "" }
            return this.safeDict(addressStructures, key, Dict())
        }
        throw NotSupported("${this.id} fetchDepositAddress() is not supported yet")
    }

    public open func fetchDepositAddress(code: String, params: Dict): Future<Dict> {
        return spawn { this.fetchDepositAddressBaseCore(code, params) }
    }

    public open func fetchTickers(symbols: ?ArrayList<String>, params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} fetchTickers() is not supported yet")
        }
    }

    /** fetchPaginatedCallCursor: exchange-defined cursor pagination over a unified list method. */
    public open func fetchPaginatedCallCursor(method: String, symbol: Any, since: ?Int64, limit: ?Int64, params: Dict, cursorReceived: ?String, cursorSent: ?String, cursorIncrement: ?Int64, maxEntriesPerRequest: ?Int64): Future<ArrayList<Any>> {
        return spawn {
            let p1 = this.handleOptionIntegerAndParams(params, method, "paginationCalls", 10.0)
            let maxCallsPaginationCalls = p1[0]
            let paramsPaginationCalls = p1[1]
            let p2 = this.handleOptionIntegerAndParams(paramsPaginationCalls, method, "maxRetries", 3.0)
            let maxRetriesOption = p2[0]
            let paramsMaxRetries = p2[1]
            let p3 = this.handleMaxEntriesPerRequestAndParams(method, maxEntriesPerRequest, paramsMaxRetries)
            let maxEntriesPerRequestOption = p3[0]
            let paramsMaxEntriesPerRequest = p3[1]
            var cursorValue: Any = NULL
            var hasCursor = false
            var errors: Int64 = 0
            var result = ArrayList<Any>()
            let timeframe = this.safeString(paramsMaxEntriesPerRequest, "timeframe", None)
            let paramsOmitted = this.omit(paramsMaxEntriesPerRequest, "timeframe")
            var shouldBreak = false
            let symbolStr: ?String = if (let Some(s) <- (symbol as String)) { Some(s) } else { None }
            var i: Int64 = 0
            while (i < maxCallsPaginationCalls) {
                try {
                    if (hasCursor) {
                        if (let Some(inc) <- cursorIncrement) {
                            cursorValue = FloatToAny(Float64(this.parseToInt(cursorValue)) + Float64(inc))
                        }
                        if (let Some(cs) <- cursorSent) {
                            paramsOmitted.add(cs, cursorValue)
                        }
                    }
                    var response: ArrayList<Any>
                    if (method == "fetchAccounts") {
                        response = this.anyListOfDicts(this.fetchAccounts(paramsOmitted).get())
                    } else if (method == "getLeverageTiersPaginated") {
                        response = this.anyListOfDicts(this.getLeverageTiersPaginated(symbolStr, paramsOmitted).get())
                    } else if (method == "fetchPositions") {
                        var syms: ?ArrayList<String> = None
                        if (let Some(sl) <- (symbol as ArrayList<String>)) {
                            syms = Some(sl)
                        } else if (let Some(anySl) <- (symbol as ArrayList<Any>)) {
                            let l = ArrayList<String>()
                            for (x in anySl) {
                                l.add(AnyToStr(x))
                            }
                            syms = Some(l)
                        } else if (let Some(s) <- symbolStr) {
                            let l = ArrayList<String>()
                            l.add(s)
                            syms = Some(l)
                        }
                        response = this.anyListOfDicts(this.fetchPositions(syms, paramsOmitted).get())
                    } else if (method == "fetchOpenInterestHistory") {
                        if (symbolStr.isNone()) {
                            throw ArgumentsRequired("${this.id} fetchPaginatedCallCursor() requires a symbol argument")
                        }
                        if (timeframe.isNone()) {
                            throw ArgumentsRequired("${this.id} fetchPaginatedCallCursor() requires a timeframe argument")
                        }
                        response = this.anyListOfDicts(this.fetchOpenInterestHistory(symbolStr.getOrThrow(), timeframe.getOrThrow(), since, maxEntriesPerRequestOption, paramsOmitted).get())
                    } else {
                        response = this.callUnifiedList4(method, symbolStr, since, maxEntriesPerRequestOption, paramsOmitted)
                    }
                    errors = 0
                    let responseLength = response.size
                    if (responseLength == 0) {
                        shouldBreak = true
                        break
                    }
                    result = this.arrayConcat(result, response)
                    let last = this.safeDict(response, responseLength - 1, Dict())
                    cursorValue = NULL
                    hasCursor = false
                    if (let Some(cr) <- cursorReceived) {
                        var j = responseLength - 1
                        while (j >= 0 && !hasCursor) {
                            let entry = this.safeDict(response, j, Dict())
                            let info = this.safeDict(entry, "info", Dict())
                            let found = info.jsGet(cr)
                            if (!IsNull(found)) {
                                cursorValue = found
                                hasCursor = true
                            }
                            j -= 1
                        }
                    }
                    if (!hasCursor) {
                        shouldBreak = true
                        break
                    }
                    let lastTimestamp = this.safeInteger(last, "timestamp", None)
                    if (since.isNone()) {
                        throw ArgumentsRequired("${this.id} fetchPaginatedCallCursor() requires a since argument")
                    }
                    if (let Some(lt) <- lastTimestamp) {
                        if (lt < since.getOrThrow()) {
                            shouldBreak = true
                            break
                        }
                    }
                } catch (e: Exception) {
                    errors += 1
                    if (errors > maxRetriesOption) {
                        throw e
                    }
                }
                if (shouldBreak) {
                    break
                }
                i += 1
            }
            let sorted = this.sortCursorPaginatedResult(result)
            let key: Any = if (method == "fetchOHLCV") { Int64(0) } else { "timestamp" }
            this.filterBySinceLimit(sorted, since, limit, key, false)
        }
    }

    // Web-scraping endpoint methods used through fetchWebEndpoint's string dispatch.
    public open func webExchangeGetV3Assets(params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} webExchangeGetV3Assets() is not supported yet")
        }
    }

    public open func webApiGetAjaxCoinCoinInfo(params: Dict): Future<Dict> {
        return spawn {
            throw NotSupported("${this.id} webApiGetAjaxCoinCoinInfo() is not supported yet")
        }
    }

    public open func webExchangeGet(params: Dict): Future<String> {
        return spawn {
            throw NotSupported("${this.id} webExchangeGet() is not supported yet")
        }
    }

    public open func webGetRestApi(params: Dict): Future<String> {
        return spawn {
            throw NotSupported("${this.id} webGetRestApi() is not supported yet")
        }
    }

    public open func fetchWebEndpoint(method: String, endpointMethod: String, returnAsJson: Bool, startRegex: ?String, endRegex: ?String): Future<Any> {
        return spawn {
            let options = this.safeDict(this.options, method, Dict())
            let muteOnFailure = this.safeBool(options, "webApiMuteFailure", true)
            try {
                if (!this.safeBool(options, "webApiEnable", true)) {
                    return NULL
                }
                let maxRetries = this.safeInteger(options, "webApiRetries", 10.0)
                var response: Any = NULL
                var attempts: Int64 = 0
                while (attempts < maxRetries) {
                    try {
                        if (endpointMethod == "webExchangeGetV3Assets") {
                            response = this.webExchangeGetV3Assets(Dict()).get()
                        } else if (endpointMethod == "webApiGetAjaxCoinCoinInfo") {
                            response = this.webApiGetAjaxCoinCoinInfo(Dict()).get()
                        } else if (endpointMethod == "webExchangeGet") {
                            response = this.webExchangeGet(Dict()).get()
                        } else if (endpointMethod == "webGetRestApi") {
                            response = this.webGetRestApi(Dict()).get()
                        } else {
                            throw NotSupported("${this.id} fetchWebEndpoint() endpoint '${endpointMethod}' is not supported")
                        }
                        break
                    } catch (e: Exception) {
                        attempts += 1
                        if (attempts >= maxRetries) {
                            throw e
                        }
                    }
                }
                if (IsNull(response)) {
                    throw NullResponse("${this.id} fetchWebEndpoint() returned empty content")
                }
                if (let Some(contentText) <- (response as String)) {
                    var content = contentText
                    if (let Some(sr) <- startRegex) {
                        let parts = content.jsSplit(sr)
                        if (parts.size < 2) {
                            throw NullResponse("${this.id} fetchWebEndpoint() returned empty content")
                        }
                        content = parts[1]
                    }
                    if (let Some(er) <- endRegex) {
                        let parts = content.jsSplit(er)
                        if (parts.size < 1) {
                            throw NullResponse("${this.id} fetchWebEndpoint() returned empty content")
                        }
                        content = parts[0]
                    }
                    if (returnAsJson) {
                        let jsoned = this.parseJson(content.trim())
                        if (!IsNull(jsoned)) {
                            return jsoned
                        }
                        throw BadResponse("could not parse the response into json")
                    }
                    return content
                }
                if (startRegex.isSome() || endRegex.isSome()) {
                    throw BadResponse("${this.id} fetchWebEndpoint() returned non-string content")
                }
                return response
            } catch (e: Exception) {
                if (!muteOnFailure) {
                    throw BadResponse("${this.id} ${method}() failed to fetch correct data from website. Probably webpage markup has been changed, breaking the page custom parser.")
                }
            }
            NULL
        }
    }

    // -----------------------------------------------------------------------
    // third wave: remaining TS base helpers (functions/* + Exchange.ts)
    // -----------------------------------------------------------------------

    public open func handleParamString2(params: Dict, paramName1: String, paramName2: String, defaultValue: ?String): (?String, Dict) {
        let value = this.safeString2(params, paramName1, paramName2, defaultValue)
        var paramsOmitted = params
        if (value.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>([paramName1, paramName2]))
        }
        (value, paramsOmitted)
    }

    public open func handleParamString2(params: Dict, paramName1: String, paramName2: String, defaultValue: String): (String, Dict) {
        let value = this.safeString2(params, paramName1, paramName2, defaultValue)
        let paramsOmitted = this.omit(params, ArrayList<String>([paramName1, paramName2]))
        (value, paramsOmitted)
    }

    public open func handleParamBool2(params: Dict, paramName1: String, paramName2: String, defaultValue: Bool): (Bool, Dict) {
        let value = this.safeBool2(params, paramName1, paramName2, defaultValue)
        let paramsOmitted = this.omit(params, ArrayList<String>([paramName1, paramName2]))
        (value, paramsOmitted)
    }

    public open func handleParamBool2(params: Dict, paramName1: String, paramName2: String, defaultValue: ?Bool): (?Bool, Dict) {
        let value = this.safeBool2(params, paramName1, paramName2, defaultValue)
        var paramsOmitted = params
        if (value.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>([paramName1, paramName2]))
        }
        (value, paramsOmitted)
    }

    public open func handleOptionIntegerAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: ?Int64): (?Int64, Dict) {
        let (value, newParams) = this.handleOptionAndParams2(params, methodName, optionName1, optionName2, OptToAny(defaultValue))
        if (IsNull(value)) { return (None, newParams) }
        (Some(ToInt(Num(value))), newParams)
    }

    public open func handleOptionIntegerAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: Float64): (?Int64, Dict) {
        this.handleOptionIntegerAndParams2(params, methodName, optionName1, optionName2, Some(ToInt(defaultValue)))
    }

    public open func handleOptionIntegerAndParams2(params: Dict, methodName: String, optionName1: String, optionName2: String, defaultValue: Int64): (?Int64, Dict) {
        this.handleOptionIntegerAndParams2(params, methodName, optionName1, optionName2, Some(defaultValue))
    }

    public open func binaryConcat(chunks: ArrayList<Array<Byte>>): Array<Byte> {
        let out = ArrayList<Byte>()
        for (i in 0..chunks.size) {
            let chunk = chunks[i]
            for (j in 0..chunk.size) {
                out.add(chunk[j])
            }
        }
        out.toArray()
    }

    public open func stringToBase16(str: Any): String {
        "0x" + this.binaryToBase16(this.base64ToBinary(this.stringToBase64(str)))
    }

    public open func urlencodeNested(object: Any): String {
        this.queryStringify(object, true, true, false)
    }

    public open func urlencodeBase64(payload: Any): String {
        var encoded = ""
        if (let Some(s) <- (payload as String)) {
            encoded = Base64Encode(s.toArray())
        } else {
            encoded = Base64Encode(CryptoBytes(payload))
        }
        Base64ToBase64Url(encoded)
    }

    public open func getListFromObjectValues(objects: Any, key: String): ArrayList<String> {
        let rows = this.toArray(objects)
        let results = ArrayList<String>()
        for (i in 0..rows.size) {
            results.add(this.safeString(rows[i], key, ""))
        }
        results
    }

    public open func remove0xPrefix(value: Any): String {
        let hexData = AnyToStr(value)
        if (hexData.size >= 2 && hexData[0..2] == "0x") {
            return hexData[2..hexData.size]
        }
        hexData
    }

    public open func fixStringifiedJsonMembers(content: String): String {
        var modified = ReplaceAll(content, "\\", "")
        modified = ReplaceAll(modified, "\"{", "{")
        modified = ReplaceAll(modified, "}\"", "}")
        modified
    }

    public open func filterBySymbol(objects: Any, symbol: ?String): ArrayList<Dict> {
        let rows = this.toArray(objects)
        let result = ArrayList<Dict>()
        for (i in 0..rows.size) {
            let item = rows[i]
            var keep = true
            if (let Some(sym) <- symbol) {
                keep = this.safeString(item, "symbol", None) == Some(sym)
            }
            if (keep) {
                result.add(AsDict(item))
            }
        }
        result
    }

    public open func filterByArrayADLRanks(objects: Any, key: String, values: ?ArrayList<String>): ArrayList<Dict> {
        var rawValues: Any = NULL
        if (let Some(v) <- values) {
            rawValues = v
        }
        let filtered = this.filterByArray(objects, key, rawValues, false)
        let rows = this.toArray(filtered)
        let result = ArrayList<Dict>()
        for (i in 0..rows.size) {
            result.add(AsDict(rows[i]))
        }
        result
    }

    public open func parseOptionChain(response: Any, currencyKey: ?String, symbolKey: ?String): Dict {
        let optionStructures = Dict()
        let rows = this.toArray(response)
        for (i in 0..rows.size) {
            let row = rows[i]
            var currencyId: ?String = None
            if (let Some(ck) <- currencyKey) {
                currencyId = this.safeString(row, ck, None)
            }
            let currency = this.safeCurrency(currencyId, None)
            var marketId: ?String = None
            if (let Some(sk) <- symbolKey) {
                marketId = this.safeString(row, sk, None)
            }
            let market = this.safeMarket(marketId, None, None, "option")
            let optionSymbol = this.safeString(market, "symbol", "")
            optionStructures.add(optionSymbol, this.parseOption(this.safeDict(rows, i, Dict()), currency, market))
        }
        optionStructures
    }

    public open func parseOption(chain: Dict, currency: ?Dict, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseOption() is not supported yet")
    }

    public open func loadMarketsAndSignIn(): Future<Unit> {
        return spawn {
            // signIn has no common signature across venues (each returns its own type), so the
            // Cangjie base loads the market tables only
            this.loadMarkets(false, Dict()).get()
            NoopUnit()
        }
    }

    public open func mapToSafeMap(dict: Any): Any {
        dict
    }

    public open func bigToBytes(value: Any): Array<Byte> {
        var hex = this.intToBase16(value)
        if (hex.size % 2 == 1) {
            hex = "0" + hex
        }
        if (hex.size > 0) {
            let first = hex.toArray()[0]
            var n: Int64 = 0
            if (first >= b'0' && first <= b'9') {
                n = Int64(first - b'0')
            } else if (first >= b'a' && first <= b'f') {
                n = Int64(first - b'a') + 10
            } else if (first >= b'A' && first <= b'F') {
                n = Int64(first - b'A') + 10
            }
            if (n >= 8) {
                hex = "00" + hex
            }
        }
        HexToBytes(hex)
    }

    /** getTempDir: system temporary directory with a trailing slash (TS io.ts getTempDir). */
    public open func getTempDir(): ?String {
        if (let Some(tmp) <- getVariable("TMPDIR")) {
            if (tmp.size > 0) {
                if (tmp.endsWith("/")) { return Some(tmp) }
                return Some(tmp + "/")
            }
        }
        Some("/tmp/")
    }

    private func ensureWhitelistedFilePath(filePath: String): Unit {
        if (filePath.endsWith(".ccxtfile") || filePath.endsWith(".pem") || filePath.endsWith(".wasm")) {
            return
        }
        throw ExchangeError("invalid file path: ${filePath}, allowed extensions are: ccxtfile | pem | wasm")
    }

    /** writeFile: synchronous whitelisted-extension file write (TS io.ts writeFile). */
    public open func writeFile(path: String, data: String, encoding: ?String): Bool {
        this.ensureWhitelistedFilePath(path)
        try {
            let f = File(path, OpenMode.Write)
            f.write(data.toArray())
            f.close()
            return true
        } catch (e: Exception) {
            return false
        }
    }

    /** existsFile: synchronous whitelisted-extension file existence check (TS io.ts existsFile). */
    public open func existsFile(path: String): Bool {
        this.ensureWhitelistedFilePath(path)
        try {
            return exists(path)
        } catch (e: Exception) {
            return false
        }
    }

    public open func readFile(path: String, encoding: ?String): Any {
        let bytes = File.readFrom(path)
        if (let Some(enc) <- encoding) {
            let lower = enc.toAsciiLower()
            if (lower == "utf8" || lower == "utf-8") {
                return String.fromUtf8(bytes)
            }
        }
        bytes
    }

    public open func initFileSystem(): Future<Any> {
        return spawn {
            NULL
        }
    }

    public open func setValidateServerSsl(validate: Bool): Unit {
        this.validateServerSsl = validate
    }

    public open func safeStringUpperN(o: Any, keys: ArrayList<Any>, _default: ?String): ?String {
        let v = this.safeStringN(o, keys, None)
        if (let Some(s) <- v) { return Some(s.toAsciiUpper()) }
        _default
    }

    public open func randomBytes(length: Float64): String {
        BytesToHex(SecureRandomBytes(Int64(length)))
    }

    public open func sleep(ms: Any): Future<Any> {
        return spawn {
            let n = ToInt(Num(ms))
            if (n > 0) {
                TimeSleepMs(n)
            }
            NULL
        }
    }

    public open func delay(timeout: Int64, method: Any, args: ArrayList<Any>): Unit {
        spawn {
            TimeSleepMs(timeout)
            DynInvoke(method, args)
        }
        return
    }

    public open func log(args: Any): Unit {
        if (let Some(list) <- (args as ArrayList<Any>)) {
            let out = StringBuilder()
            for (i in 0..list.size) {
                out.append(AnyToStr(list[i]))
            }
            println(out.toString())
        } else {
            println(AnyToStr(args))
        }
    }

    public open func totp(secret: String): String {
        let clean = ReplaceAll(secret, " ", "")
        let epoch = Now() / 1000
        let time = epoch / 30
        let msg = Array<Byte>(8, repeat: 0)
        putBE64(msg, 0, UInt64(time))
        let key = Base32Decode(clean)
        let mac = HmacBytes(msg, key, "sha1")
        let offset = Int64(mac[mac.size - 1]) & 15
        let binaryCode = ((Int64(mac[offset]) & 0x7f) << 24) | (Int64(mac[offset + 1]) << 16) | (Int64(mac[offset + 2]) << 8) | Int64(mac[offset + 3])
        var otp = (binaryCode % 1000000).toString()
        while (otp.size < 6) {
            otp = "0" + otp
        }
        otp
    }

    public open func jwt(request: Dict, secret: Any, hash: Any, isRSA: Bool, opts: Dict): String {
        let hashAlgo = this.cryptoAlgoName(hash)
        var bits = "256"
        if (hashAlgo == "sha1") {
            bits = "160"
        } else if (hashAlgo == "sha384") {
            bits = "384"
        } else if (hashAlgo == "sha512") {
            bits = "512"
        }
        var alg = (if (isRSA) { "RS" } else { "HS" }) + bits
        let optsCopy = Dict(opts)
        if (optsCopy.contains("alg")) {
            alg = this.safeString(optsCopy, "alg", alg).toAsciiUpper()
        }
        let header = Dict()
        header.add("alg", alg)
        header.add("typ", "JWT")
        for (k in optsCopy.keys()) {
            header.add(k, optsCopy.jsGet(k))
        }
        if (header.contains("iat")) {
            request.add("iat", header.jsGet("iat"))
            header.remove("iat")
        }
        let encodedHeader = this.urlencodeBase64(JsonStringify(header, NULL))
        let encodedData = this.urlencodeBase64(JsonStringify(request, NULL))
        let token = encodedHeader + "." + encodedData
        let algoType = alg[0..2]
        var signature = ""
        if (algoType == "HS") {
            let mac = HmacBytes(token.toArray(), CryptoBytes(secret), hashAlgo)
            signature = this.urlencodeBase64(mac)
        } else if (algoType == "ED") {
            let hexToken = BytesToHex(token.toArray())
            let b64 = this.eddsa(hexToken, secret, ed25519)
            signature = Base64ToBase64Url(b64)
        } else if (algoType == "ES") {
            let pem = CryptoToString(secret)
            let signedHash = this.ecdsa(token, pem, "p256", hash, false)
            let rHex = this.safeString(signedHash, "r", "").padStartWith(64, "0")
            let sHex = this.safeString(signedHash, "s", "").padStartWith(64, "0")
            signature = this.urlencodeBase64(HexToBytes(rHex + sHex))
        } else if (isRSA || algoType == "RS") {
            let pem = CryptoToString(secret)
            let b64 = this.rsa(token, pem, hash, None)
            signature = this.urlencodeBase64(Base64Decode(b64))
        } else {
            throw NotSupported("${this.id} jwt() ${algoType} signing is not supported yet")
        }
        token + "." + signature
    }

    public open func convertToBigInt(value: Any): String {
        // TS returns `bigint`; arbitrary-precision decimal text is the Cangjie representation
        // (accepted by ethAbiEncode, StarknetBigNum, BigIntFromStringValue helpers).
        BigIntFromStringValue(value).toString(radix: 10)
    }

    public open func modPow(base: Any, exponent: Any, modulus: Any): String {
        let b0 = BigIntFromStringValue(base)
        let e0 = BigIntFromStringValue(exponent)
        let m = BigIntFromStringValue(modulus)
        if (m == SECP_ZERO) { return "0" }
        var result = SECP_ONE % m
        var b = b0 % m
        var e = e0
        while (e > SECP_ZERO) {
            if ((e & SECP_ONE) == SECP_ONE) {
                result = (result * b) % m
            }
            b = (b * b) % m
            e = e >> 1
        }
        result.toString(radix: 10)
    }

    public open func base58ToBinary(s: String): Array<Byte> {
        Base58Decode(s)
    }

    public open func packb(req: Any): Array<Byte> {
        MsgpackSerialize(req)
    }

    public open func ethAbiEncode(types: ArrayList<Any>, args: ArrayList<Any>): Array<Byte> {
        EthAbiEncode(types, args)
    }

    public open func ethEncodeStructuredData(domain: Dict, messageTypes: Dict, messageData: Any): Array<Byte> {
        if (IsNull(messageData)) {
            throw ArgumentsRequired("${this.id} ethEncodeStructuredData() requires message data")
        }
        let digest = EthTypedDataEncode(domain, messageTypes, messageData)
        this.base16ToBinary(digest[(digest.size - 132)..digest.size])
    }

    public open func ethGetAddressFromPrivateKey(privateKey: String): String {
        let clean = this.remove0xPrefix(privateKey)
        EthAddressFromPrivateKey(this.base16ToBinary(clean))
    }

    public open func ecdsa(request: Any, secret: Any, curve: Any, prehash: Any, fixedLength: Bool): Dict {
        let curveName = AnyToStr(curve)
        var message = request
        if (!IsNull(prehash)) {
            let algo = this.cryptoAlgoName(prehash)
            message = BytesToHex(DigestBytes(algo, CryptoBytes(request)))
        }
        var effectiveCurve = curveName
        var secretValue = secret
        // a PEM EC key names its own curve (TS ecdsa() prefers the PEM OID when present)
        let pemInfo = PemEcPrivateKeyInfo(secret)
        if (pemInfo[0].size > 0) {
            effectiveCurve = pemInfo[0]
            secretValue = BytesToHex(pemInfo[1])
        }
        if (effectiveCurve == "secp256k1") {
            return Secp256k1Sign(message, secretValue, fixedLength)
        }
        if (effectiveCurve == "p256" || effectiveCurve == "P-256" || effectiveCurve == "secp256r1" || effectiveCurve == "prime256v1") {
            return P256Sign(message, secretValue, fixedLength)
        }
        throw NotSupported("${this.id} ecdsa() curve '${effectiveCurve}' is not supported yet")
    }

    public open func decryptPrivateKey(encryptionPrivKey: String, encryptionSecret: String): Array<Byte> {
        RsaDecryptPkcs1(encryptionPrivKey, encryptionSecret)
    }

    public open func retrieveStarkAccount(signature: String, accountClassHash: ?String, accountProxyClassHash: ?String): Dict {
        if (accountClassHash.isNone() || accountProxyClassHash.isNone()) {
            throw ArgumentsRequired("${this.id} retrieveStarkAccount() requires the account and proxy class hashes")
        }
        let privateKey = StarkEthSigToPrivate(signature)
        let publicKey = StarkGetStarkKey(privateKey)
        let inner = Dict([("signer", publicKey), ("guardian", "0")])
        let callDataMap = Dict([
            ("implementation", accountClassHash.getOrThrow()),
            ("selector", StarknetGetSelectorFromName("initialize")),
            ("calldata", StarknetCompileCalldata(inner))])
        let callData = StarknetCompileCalldata(callDataMap)
        let address = StarknetCalculateContractAddressFromHash(publicKey, accountProxyClassHash.getOrThrow(), callData, "0")
        Dict([("privateKey", privateKey), ("publicKey", publicKey), ("address", address)])
    }

    public open func starknetEncodeStructuredData(domain: Dict, messageTypes: Dict, messageData: Dict, address: ?String): String {
        if (address.isNone()) {
            throw ArgumentsRequired("${this.id} starknetEncodeStructuredData() requires an address")
        }
        let typesKeys = messageTypes.keys()
        if (typesKeys.size > 1) {
            throw NotSupported("${this.id} starknetEncodeStructuredData only support single type")
        }
        let primaryType = typesKeys[0]
        let domainFields = ArrayList<Any>()
        domainFields.add(Dict([("name", "name"), ("type", "felt")]))
        domainFields.add(Dict([("name", "chainId"), ("type", "felt")]))
        domainFields.add(Dict([("name", "version"), ("type", "felt")]))
        let extendedTypes = Dict()
        extendedTypes.add("StarkNetDomain", domainFields)
        for (k in typesKeys) {
            extendedTypes.add(k, messageTypes.jsGet(k))
        }
        let request = Dict([
            ("domain", domain),
            ("primaryType", primaryType),
            ("types", extendedTypes),
            ("message", messageData)])
        StarknetGetMessageHash(request, address.getOrThrow())
    }

    public open func starknetSign(msgHash: String, pri: String): String {
        let sig = StarkCurveSign(msgHash, pri)
        this.json(ArrayList<Any>([sig[0].toString(radix: 10), sig[1].toString(radix: 10)]), NULL)
    }

    public open func extendedStarknetSign(msgHash: String, pri: String): String {
        let sig = StarkCurveSign(msgHash, pri)
        this.json(ArrayList<Any>([sig[0].toString(radix: 10), sig[1].toString(radix: 10)]), NULL)
    }

    public open func extendedStarknetGetSelectorFromName(name: String): String {
        StarknetGetSelectorFromName(name)
    }

    public open func extendedStarknetComputePoseidonHashOnElements(data: ArrayList<Any>): String {
        let values = ArrayList<BigInt>()
        for (x in data) {
            values.add(StarknetBigNum(x))
        }
        starkHex0x(StarkPoseidonHashMany(values))
    }

    // -----------------------------------------------------------------------
    // Platform-limited venues: Lighter and zkLink "ZK" signing rely on an upstream WASM module
    // (zklighter / zkLink contract signer). The Cangjie backend has no WASM runtime, so these
    // signing hooks fail fast with an explicit NotSupported instead of pretending to sign.
    // Public REST/WebSocket endpoints remain available; signed operations must run from a
    // CCXT language binding that can execute the upstream WASM blob.
    // -----------------------------------------------------------------------

    public open func getZKContractSignatureObj(seed: String, params: Dict): Future<Any> {
        return spawn {
            throw WasmPlatformUnsupported(this.id, "getZKContractSignatureObj")
        }
    }

    public open func getZKTransferSignatureObj(seed: String, params: Dict): Future<Any> {
        return spawn {
            throw WasmPlatformUnsupported(this.id, "getZKTransferSignatureObj")
        }
    }

    public open func loadLighterLibrary(libraryPath: String, chainId: ?Int64, privateKey: ?String, apiKeyIndex: Int64, accountIndex: Int64, createClient: Bool): Future<Any> {
        return spawn {
            throw WasmPlatformUnsupported(this.id, "loadLighterLibrary")
        }
    }

    public open func lighterCreateClient(signer: Any, chainId: ?Int64, privateKey: ?String, apiKeyIndex: Int64, accountIndex: Int64): Any {
        throw WasmPlatformUnsupported(this.id, "lighterCreateClient")
    }

    public open func lighterGenerateApiKey(signer: Any): (String, String) {
        throw WasmPlatformUnsupported(this.id, "lighterGenerateApiKey")
    }

    public open func lighterCreateAuthToken(signer: Any, request: Dict): String {
        throw WasmPlatformUnsupported(this.id, "lighterCreateAuthToken")
    }

    public open func lighterSignCreateOrder(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignCreateOrder")
    }

    public open func lighterSignCreateGroupedOrders(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignCreateGroupedOrders")
    }

    public open func lighterSignCancelOrder(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignCancelOrder")
    }

    public open func lighterSignCancelAllOrders(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignCancelAllOrders")
    }

    public open func lighterSignModifyOrder(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignModifyOrder")
    }

    public open func lighterSignWithdraw(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignWithdraw")
    }

    public open func lighterSignCreateSubAccount(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignCreateSubAccount")
    }

    public open func lighterSignTransfer(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignTransfer")
    }

    public open func lighterSignUpdateLeverage(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignUpdateLeverage")
    }

    public open func lighterSignUpdateMargin(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignUpdateMargin")
    }

    public open func lighterSignApproveIntegrator(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignApproveIntegrator")
    }

    public open func lighterSignChangePubkey(signer: Any, request: Dict): ArrayList<Any> {
        throw WasmPlatformUnsupported(this.id, "lighterSignChangePubkey")
    }

    public open func extendExchangeOptions(newOptions: Dict): Unit {
        this.options = this.`extend`(this.options, newOptions)
    }

    public open func currencyIds(codes: ?ArrayList<String>): ArrayList<String> {
        let result = ArrayList<String>()
        if (let Some(list) <- codes) {
            for (i in 0..list.size) {
                let code = list[i]
                let currency = this.safeCurrency(code, None)
                let id = this.safeString(currency, "id", None)
                if (let Some(currencyIdValue) <- id) {
                    result.add(currencyIdValue)
                }
            }
        }
        result
    }

    public open func setProperty(obj: Any, property: Any, value: Any): Unit {
        if (let Some(d) <- (obj as Dict)) {
            d.add(AnyToStr(property), value)
        } else if (obj is Exchange) {
            // `this.setProperty (this, 'rateLimit', n)`: the exchange object's typed fields
            let key = AnyToStr(property)
            if (key == "rateLimit") {
                this.rateLimit = Some(Num(value))
            } else if (key == "apiKey") {
                this.apiKey = AnyToStr(value)
            } else if (key == "secret") {
                this.secret = AnyToStr(value)
            }
        }
    }

    public open func uuid5(namespace: String, name: String): String {
        let cleaned = ReplaceAll(namespace, "-", "")
        let nsBytes = HexToBytes(cleaned)
        let nameBytes = name.toArray()
        let data = ArrayList<Byte>()
        for (b in nsBytes) {
            data.add(b)
        }
        for (b in nameBytes) {
            data.add(b)
        }
        let digest = sha1Core(data.toArray())
        let out = Array<Byte>(16, repeat: 0)
        for (i in 0..16) {
            out[i] = digest[i]
        }
        out[6] = UInt8((Int64(out[6]) & 0x0f) | 0x50)
        out[8] = UInt8((Int64(out[8]) & 0x3f) | 0x80)
        let hex = BytesToHex(out)
        hex[0..8] + "-" + hex[8..12] + "-" + hex[12..16] + "-" + hex[16..20] + "-" + hex[20..32]
    }

    public open func stringToCharsArray(value: String): ArrayList<String> {
        let out = ArrayList<String>()
        for (b in value.toArray()) {
            out.add(Rune(UInt32(b)).toString())
        }
        out
    }

    public open func readDhParam(path: String): String {
        let rawPem = AnyToStr(this.readFile(path, None))
        let chars = ArrayList<Byte>()
        for (ch in rawPem.toArray()) {
            if (ch == b'-' || ch == b' ' || ch == b'\n' || ch == b'\r' || ch == b'\t') {
                continue
            }
            chars.add(ch)
        }
        let der = Base64Decode(String.fromUtf8(chars.toArray()))
        if (der.size == 0 || Int64(der[0]) != 0x30) {
            throw Exception("expected SEQUENCE")
        }
        let (_, afterLen) = ReadDerLength(der, 1)
        let (prime, _) = ReadDerInt(der, afterLen)
        prime
    }

    public open func createCcxtTradeId(timestamp: ?Int64, side: ?String, amount: ?String, price: ?String, takerOrMaker: ?String): ?String {
        if (let Some(ts) <- timestamp) {
            var id = this.numberToString(ts) ?? ""
            if (let Some(v) <- side) {
                id = id + "-" + v
            }
            if (let Some(v2) <- amount) {
                id = id + "-" + v2
            }
            if (let Some(v3) <- price) {
                id = id + "-" + v3
            }
            if (let Some(v4) <- takerOrMaker) {
                id = id + "-" + v4
            }
            return Some(id)
        }
        None
    }

    public open func handleTriggerDirectionAndParams(params: Dict, exchangeSpecificKey: ?String, allowEmpty: Bool): (?String, Dict) {
        var triggerDirection = this.safeString(params, "triggerDirection", None)
        var exchangeSpecificDefined = false
        if (let Some(key) <- exchangeSpecificKey) {
            exchangeSpecificDefined = params.contains(key)
        }
        var paramsOmitted = params
        if (triggerDirection.isSome()) {
            paramsOmitted = this.omit(params, ArrayList<String>(["triggerDirection"]))
        }
        let allowed = ArrayList<Any>(["ascending", "descending", "up", "down", "above", "below"])
        let inList = this.inArray(OptToAny(triggerDirection), allowed)
        if (!inList && !exchangeSpecificDefined && !allowEmpty) {
            throw ArgumentsRequired("${this.id} createOrder() : trigger orders require params[\"triggerDirection\"] to be either \"ascending\" or \"descending\"")
        }
        let td = triggerDirection ?? ""
        if (td == "up" || td == "above") {
            triggerDirection = Some("ascending")
        } else if (td == "down" || td == "below") {
            triggerDirection = Some("descending")
        }
        (triggerDirection, paramsOmitted)
    }

    public open func binaryToBase58(binary: Any): String {
        Base58Encode(CryptoBytes(binary))
    }

    // DydxExchange mixin surface (abstract/dydx extends it in TS; the Cangjie base carries the stubs)

    public open func loadDydxProtos(): Future<Any> {
        return spawn {
            NULL
        }
    }

    public open func toDydxLong(numStr: Any): String {
        toDydxUint64(numStr).toString()
    }

    public open func retrieveDydxCredentials(privateKey: Any): Dict {
        let cleanKey = this.remove0xPrefix(AnyToStr(privateKey))
        let privateKeyBytes = this.base16ToBinary(cleanKey)
        let publicKeyBytes = Secp256k1PublicKeyCompressed(privateKeyBytes)
        Dict([("privateKey", privateKeyBytes), ("publicKey", publicKeyBytes)])
    }

    public open func encodeDydxTxForSimulation(message: Dict, memo: Any, sequence: Any, publicKey: Any): String {
        if (IsNull(publicKey)) {
            throw Exception("Public key cannot be undefined")
        }
        let msgs = ArrayList<Any>()
        msgs.add(EncodeDydxAny(message))
        let body = Dict([("messages", msgs), ("memo", memo)])
        let pubAny = EncodeDydxAny(Dict([("typeUrl", "/cosmos.crypto.secp256k1.PubKey"), ("value", publicKey)]))
        let signerInfos = ArrayList<Any>()
        signerInfos.add(Dict([
            ("publicKey", pubAny),
            ("sequence", sequence),
            ("modeInfo", Dict([("single", Dict([("mode", Int64(DYDX_SIGN_MODE_UNSPECIFIED))]))]))]))
        let authInfo = Dict([("fee", Dict()), ("signerInfos", signerInfos)])
        let signatures = ArrayList<Any>()
        signatures.add(Array<Byte>(0, repeat: 0))
        let txBytes = EncodeDydxTx(Dict([("body", body), ("authInfo", authInfo), ("signatures", signatures)]))
        this.binaryToBase64(txBytes)
    }

    public open func encodeDydxTxForSigning(message: Dict, memo: Any, chainId: Any, account: Any, authenticators: Any, fee: Any): (String, Dict) {
        let acc = if (let Some(d) <- (account as Dict)) { d } else { Dict() }
        let pubKey = acc.jsGet("pub_key")
        if (IsNull(pubKey)) {
            throw Exception("Public key cannot be undefined")
        }
        let sequence = this.milliseconds()
        var resolvedFee = fee
        if (IsNull(resolvedFee)) {
            resolvedFee = Dict([("amount", ArrayList<Any>()), ("gasLimit", Int64(1000000))])
        }
        var authList = ArrayList<Any>()
        if (let Some(list) <- (authenticators as ArrayList<Any>)) {
            authList = list
        }
        let nonCritical = ArrayList<Any>()
        nonCritical.add(EncodeDydxAny(Dict([
            ("typeUrl", "/dydxprotocol.accountplus.TxExtension"),
            ("value", Dict([("selectedAuthenticators", authList)]))])))
        let msgs = ArrayList<Any>()
        msgs.add(EncodeDydxAny(message))
        let txBodyBytes = EncodeDydxTxBody(Dict([
            ("messages", msgs),
            ("memo", memo),
            ("extensionOptions", ArrayList<Any>()),
            ("nonCriticalExtensionOptions", nonCritical)]))
        let pubAny = EncodeDydxAny(Dict([("typeUrl", "/cosmos.crypto.secp256k1.PubKey"), ("value", pubKey)]))
        let signerInfos = ArrayList<Any>()
        signerInfos.add(Dict([
            ("publicKey", pubAny),
            ("sequence", sequence),
            ("modeInfo", Dict([("single", Dict([("mode", Int64(DYDX_SIGN_MODE_DIRECT))]))]))]))
        let authInfoBytes = EncodeDydxAuthInfo(Dict([
            ("fee", resolvedFee),
            ("signerInfos", signerInfos)]))
        var chainIdStr = ""
        if (let Some(cid) <- (chainId as String)) {
            chainIdStr = cid
        }
        let signDoc = Dict([
            ("accountNumber", toDydxUint64(acc.jsGet("account_number")).toString()),
            ("authInfoBytes", authInfoBytes),
            ("bodyBytes", txBodyBytes),
            ("chainId", chainIdStr)])
        let signingHash = AsStr(this.hash(EncodeDydxSignDoc(signDoc), sha256Algo, Option<String>.Some("hex")))
        (signingHash, signDoc)
    }

    public open func encodeDydxTxRaw(signDoc: Dict, signature: Any): String {
        let sigBytes = this.base16ToBinary(AnyToStr(signature))
        let signatures = ArrayList<Any>()
        signatures.add(sigBytes)
        let raw = EncodeDydxTxRaw(Dict([
            ("bodyBytes", signDoc.jsGet("bodyBytes")),
            ("authInfoBytes", signDoc.jsGet("authInfoBytes")),
            ("signatures", signatures)]))
        "0x" + this.binaryToBase16(raw)
    }

    /** The algorithm travels as one of the `*Algo` constants (Any-wrapped String). */
    func cryptoAlgoName(alg: Any): String {
        if (let Some(s) <- (alg as String)) {
            return s
        }
        "sha256"
    }

    // -----------------------------------------------------------------------
    // WS/PRO base (ts/src/base/Exchange.ts WS section)
    // -----------------------------------------------------------------------

    public open func orderBook(): WsOrderBook {
        WsMakeOrderBook(Dict(), 9007199254740991)
    }

    public open func orderBook(snapshot: Dict): WsOrderBook {
        WsMakeOrderBook(snapshot, 9007199254740991)
    }

    public open func orderBook(snapshot: Dict, depth: Int64): WsOrderBook {
        WsMakeOrderBook(snapshot, depth)
    }

    public open func orderBook(snapshot: Dict, depth: ?Int64): WsOrderBook {
        if (let Some(d) <- depth) {
            return WsMakeOrderBook(snapshot, d)
        }
        WsMakeOrderBook(snapshot, 9007199254740991)
    }

    public open func indexedOrderBook(): IndexedOrderBook {
        WsMakeIndexedOrderBook(Dict(), 9007199254740991)
    }

    public open func indexedOrderBook(snapshot: Dict): IndexedOrderBook {
        WsMakeIndexedOrderBook(snapshot, 9007199254740991)
    }

    public open func indexedOrderBook(snapshot: Dict, depth: Int64): IndexedOrderBook {
        WsMakeIndexedOrderBook(snapshot, depth)
    }

    public open func indexedOrderBook(snapshot: Dict, depth: ?Int64): IndexedOrderBook {
        if (let Some(d) <- depth) {
            return WsMakeIndexedOrderBook(snapshot, d)
        }
        WsMakeIndexedOrderBook(snapshot, 9007199254740991)
    }

    public open func countedOrderBook(): CountedOrderBook {
        WsMakeCountedOrderBook(Dict(), 9007199254740991)
    }

    public open func countedOrderBook(snapshot: Dict): CountedOrderBook {
        WsMakeCountedOrderBook(snapshot, 9007199254740991)
    }

    public open func countedOrderBook(snapshot: Dict, depth: Int64): CountedOrderBook {
        WsMakeCountedOrderBook(snapshot, depth)
    }

    public open func countedOrderBook(snapshot: Dict, depth: ?Int64): CountedOrderBook {
        if (let Some(d) <- depth) {
            return WsMakeCountedOrderBook(snapshot, d)
        }
        WsMakeCountedOrderBook(snapshot, 9007199254740991)
    }

    public open func handleMessage(client: Client, message: Dict): Unit {}

    public open func handleTextMessage(client: Client, message: String): Unit {}

    public open func handleListMessage(client: Client, message: ArrayList<Any>): Unit {}

    public open func handleBinaryMessage(client: Client, message: Any): Unit {}

    public open func routeMessage(client: Client, message: Any): Unit {
        if (let Some(text) <- (message as String)) {
            this.handleTextMessage(client, text)
        } else if (let Some(list) <- (message as ArrayList<Any>)) {
            this.handleListMessage(client, list)
        } else if (let Some(d) <- (message as Dict)) {
            this.handleMessage(client, d)
        } else {
            this.handleBinaryMessage(client, message)
        }
    }

    public open func ping(client: Client): Any {
        NULL
    }

    public open func client(url: String): WsClient {
        if (this.clients.contains(url)) {
            if (let Some(existing) <- (this.clients.jsGet(url) as WsClient)) {
                return existing
            }
        }
        let wsOptions = this.safeDict(this.options, "ws", Dict())
        let inner = this.safeDict(wsOptions, "options", Dict())
        let streamOptions = this.safeDict(this.streaming, "options", Dict())
        let headers = Dict()
        if (let Some(h1) <- (streamOptions.jsGet("headers") as Dict)) {
            headers.merge(h1)
        }
        if (let Some(h2) <- (inner.jsGet("headers") as Dict)) {
            headers.merge(h2)
        }
        let timeout = this.safeInteger(wsOptions, "timeout", 10000.0)
        let keepAlive = this.safeInteger(this.streaming, "keepAlive", 30000.0)
        let created = WsClient(url, this, headers, timeout, keepAlive)
        this.clients.add(url, created)
        created
    }

    public open func watch(url: String, messageHash: String, message: Any, subscribeHash: Any, subscription: Any): Any {
        let clientExisted = this.clients.contains(url)
        let client = this.client(url)
        let subscriptionKey = WsSubscriptionKey(subscribeHash)
        let future = client.future(messageHash)
        let existed = client.subscriptions.contains(subscriptionKey)
        if (!existed) {
            client.subscriptions.add(subscriptionKey, if (IsNull(subscription)) { true } else { subscription })
        }
        let backoffDelay: Int64 = if (clientExisted) { 0 } else { this.calculateWsBackoffDelay(url) }
        try {
            client.connect(backoffDelay)
        } catch (e: Exception) {
            if (!existed) {
                client.subscriptions.remove(subscriptionKey)
            }
            client.reject(e, messageHash)
            throw e
        }
        if (!existed && !IsNull(message)) {
            try {
                this.throttleWsMessage()
                client.sendSync(message)
            } catch (e: Exception) {
                client.subscriptions.remove(subscriptionKey)
                client.reject(e, messageHash)
                throw e
            }
        }
        future.waitResult()
    }

    public open func watchMultiple(url: String, messageHashes: ArrayList<String>, message: Any, subscribeHashes: ?ArrayList<String>, subscription: Any): Any {
        let clientExisted = this.clients.contains(url)
        let client = this.client(url)
        let futures = ArrayList<FutureInterface>()
        for (i in 0..messageHashes.size) {
            futures.add(client.future(messageHashes[i]))
        }
        let missing = ArrayList<String>()
        if (let Some(hashes) <- subscribeHashes) {
            for (i in 0..hashes.size) {
                let hash = hashes[i]
                if (!client.subscriptions.contains(hash)) {
                    missing.add(hash)
                    client.subscriptions.add(hash, if (IsNull(subscription)) { true } else { subscription })
                }
            }
        }
        let backoffDelay: Int64 = if (clientExisted) { 0 } else { this.calculateWsBackoffDelay(url) }
        try {
            client.connect(backoffDelay)
        } catch (e: Exception) {
            for (hash in missing) {
                client.subscriptions.remove(hash)
            }
            for (i in 0..messageHashes.size) {
                client.reject(e, messageHashes[i])
            }
            throw e
        }
        if (subscribeHashes.isNone() || missing.size > 0) {
            if (!IsNull(message)) {
                try {
                    this.throttleWsMessage()
                    client.sendSync(message)
                } catch (e: Exception) {
                    for (hash in missing) {
                        client.subscriptions.remove(hash)
                    }
                    for (i in 0..messageHashes.size) {
                        client.reject(e, messageHashes[i])
                    }
                    throw e
                }
            }
        }
        while (true) {
            for (f in futures) {
                let settled = f.peek()
                if (settled[0]) {
                    if (settled[1]) {
                        throw wsErrorOf(settled[2])
                    }
                    return settled[2]
                }
            }
            TimeSleepMs(1)
        }
        NULL
    }

    func throttleWsMessage(): Unit {
        if (!this.enableRateLimit) { return }
        let wsOptions = this.safeDict(this.options, "ws", Dict())
        let cost = this.safeNumber(wsOptions, "cost", 1.0)
        this.throttle(cost)
    }

    public open func sendWsMessage(url: String, message: Any): Unit {
        let client = this.client(url)
        let backoffDelay: Int64 = if (client.startedConnecting) { 0 } else { this.calculateWsBackoffDelay(url) }
        client.connect(backoffDelay)
        this.throttleWsMessage()
        client.sendSync(message)
    }

    public open func onConnected(client: Client): Unit {}

    public open func onError(client: Client, error: Any): Unit {
        if (this.clients.contains(client.url) && !IsNull(client.error)) {
            this.clients.remove(client.url)
        }
    }

    public open func onClose(client: Client, error: Any): Unit {
        if (!IsNull(client.error)) {
            return
        }
        if (this.clients.contains(client.url) && Eq(this.clients.jsGet(client.url), client)) {
            this.clients.remove(client.url)
        }
    }

    public open func cleanWsData(): Unit {
        this.balance = this.createSafeDictionary(true)
        this.orderbooks = this.createSafeDictionary(true)
        this.tickers = this.createSafeDictionary(true)
        this.liquidations = None
        this.myLiquidations = None
        this.orders = None
        this.trades = this.createSafeDictionary(true)
        this.transactions = SyncDict()
        this.ohlcvs = this.createSafeDictionary(true)
        this.myTrades = None
        this.positions = None
        this.positionsByType = SyncDict()
    }

    public open func beforeClose(): Any {
        NULL
    }

    public open func close(cleanInstanceCache: Bool): Unit {
        this.beforeClose()
        let urls = ArrayList<String>()
        for (url in this.clients.keys()) {
            urls.add(url)
        }
        for (url in urls) {
            if (let Some(c) <- (this.clients.jsGet(url) as WsClient)) {
                c.close()
            }
        }
        for (url in urls) {
            this.clients.remove(url)
        }
        if (cleanInstanceCache) {
            this.cleanWsData()
        }
    }

    public open func close(): Unit {
        this.close(false)
    }

    /** TS calculateWsBackoffDelay: exponential reconnect backoff with rng-free jitter. */
    public open func calculateWsBackoffDelay(url: String): Int64 {
        let wsOptionsRaw = this.safeDict(this.options, "ws", Dict())
        let wsOptions = Dict(wsOptionsRaw)
        let backoff = this.safeDict(wsOptions, "backoff", Dict())
        let base = this.safeInteger(backoff, "base", 1000.0)
        let factor = this.safeInteger(backoff, "factor", 2.0)
        let maxDelay = this.safeInteger(backoff, "max", 60000.0)
        let stableAfter = this.safeInteger(backoff, "stableAfter", 30000.0)
        var state: Dict
        if (let Some(existingState) <- this.safeDict(wsOptions, "backoffState", None)) {
            state = Dict(existingState)
        } else {
            state = Dict()
        }
        let nowMillis = this.milliseconds()
        let urlStateRaw = this.safeDict(state, url, Dict())
        let urlState = Dict(urlStateRaw)
        let lastAttempt = this.safeInteger(urlState, "lastAttempt", 0.0)
        var attempts = this.safeInteger(urlState, "attempts", 0.0)
        if (lastAttempt > 0 && (nowMillis - lastAttempt) > stableAfter) {
            attempts = 0
        }
        urlState.add("attempts", attempts + 1)
        urlState.add("lastAttempt", nowMillis)
        state.add(url, urlState)
        wsOptions.add("backoffState", state)
        this.options.add("ws", wsOptions)
        if (attempts == 0) {
            return 0
        }
        var delay = base
        let capped: Int64 = if (attempts > 20) { 20 } else { attempts }
        var i: Int64 = 1
        while (i < capped) {
            delay = delay * factor
            i += 1
        }
        let jitterMillis = nowMillis % 1000
        let jittered = ToInt(Float64(delay) * (0.8 + Float64(jitterMillis) / 2500.0))
        if (jittered > maxDelay) { maxDelay } else { jittered }
    }

    public open func handleDeltas(bookside: OrderBookSide, deltas: Any): Unit {
        let list = AsArr(deltas)
        for (i in 0..list.size) {
            this.handleDelta(bookside, list[i])
        }
    }

    public open func handleDelta(bookside: OrderBookSide, delta: Any): Unit {
        throw NotSupported("${this.id} handleDelta not supported yet")
    }

    public open func handleBookDeltas(orderbook: WsOrderBook, deltas: Any): Unit {
        let list = AsArr(deltas)
        for (i in 0..list.size) {
            this.handleBookDelta(orderbook, list[i])
        }
    }

    public open func handleBookDelta(orderbook: WsOrderBook, delta: Any): Unit {
        throw NotSupported("${this.id} handleBookDelta not supported yet")
    }

    public open func handleDeltasWithKeys(bookSide: OrderBookSide, deltas: Any, priceKey: Any, amountKey: Any, countOrIdKey: Any): Unit {
        let list = AsArr(deltas)
        for (i in 0..list.size) {
            let bidAsk = this.parseOrderBookBidAsk(list[i], priceKey, amountKey, countOrIdKey)
            let row = ArrayList<Any>()
            for (v in bidAsk) {
                row.add(OptToAny(v))
            }
            bookSide.storeArray(row)
        }
    }

    public open func findTimeframe(timeframe: String, timeframes: ?Dict): ?String {
        var resolved: ?Dict = this.timeframes
        if (let Some(tfs) <- timeframes) {
            resolved = Some(tfs)
        }
        if (let Some(tfs) <- resolved) {
            for (key in tfs.keys()) {
                let value = this.safeString(tfs, key, None)
                if (value.isSome() && value.getOrThrow() == timeframe) {
                    return Some(key)
                }
            }
        }
        None
    }

    public open func orderbookChecksumMessage(symbol: String): String {
        "${symbol} : orderbook data checksum validation failed. You can reconnect by calling watchOrderBook again or you can mute the error by setting exchange.options[\"watchOrderBook\"][\"checksum\"] = false"
    }

    public open func crc32(data: String, signed: Bool): Float64 {
        let bytes = data.toArray()
        var crc: UInt32 = 0xFFFFFFFFu32
        for (b in bytes) {
            crc = crc ^ UInt32(b)
            var j = 0
            while (j < 8) {
                if ((crc & 1u32) != 0u32) {
                    crc = (crc >> 1) ^ 0xEDB88320u32
                } else {
                    crc = crc >> 1
                }
                j += 1
            }
        }
        let value = crc ^ 0xFFFFFFFFu32
        if (signed && value >= 0x80000000u32) {
            return Float64(Int64(value) - 4294967296)
        }
        Float64(Int64(value))
    }

    public open func crc32(data: String): Float64 {
        this.crc32(data, false)
    }

    public open func cleanUnsubscription(client: Client, subHash: Any, unsubHash: Any, subHashIsPrefix: Bool): Unit {
        if (let Some(unsub) <- (unsubHash as String)) {
            if (client.subscriptions.contains(unsub)) {
                client.subscriptions.remove(unsub)
            }
        }
        if (let Some(sub) <- (subHash as String)) {
            if (!subHashIsPrefix) {
                if (client.subscriptions.contains(sub)) {
                    client.subscriptions.remove(sub)
                }
                if (client.futures.contains(sub)) {
                    let error = UnsubscribeError("${this.id} ${sub}")
                    client.reject(error, sub)
                }
            } else {
                let subKeys = ArrayList<String>()
                for (k in client.subscriptions.keys()) { subKeys.add(k) }
                for (k in subKeys) {
                    if (k.startsWith(sub)) {
                        client.subscriptions.remove(k)
                    }
                }
                let futureKeys = ArrayList<String>()
                for (k in client.futures.keys()) { futureKeys.add(k) }
                for (k in futureKeys) {
                    if (k.startsWith(sub)) {
                        let error = UnsubscribeError("${this.id} ${k}")
                        client.reject(error, k)
                    }
                }
            }
        }
        client.resolve(true, unsubHash)
    }

    public open func cleanCache(subscription: ?Dict): Unit {
        var sub = Dict()
        if (let Some(s) <- subscription) { sub = s }
        let topic = this.safeString(sub, "topic", "")
        let symbols = this.safeList(sub, "symbols", ArrayList<Any>())
        if (topic == "ohlcv") {
            let symbolsAndTimeframes = this.safeList(sub, "symbolsAndTimeframes", ArrayList<Any>())
            for (i in 0..symbolsAndTimeframes.size) {
                let pair = AsArr(symbolsAndTimeframes[i])
                let symbol = this.safeString(AnyList(pair), 0, "")
                let timeframe = this.safeString(AnyList(pair), 1, "")
                if (symbol.size == 0) {
                    throw ArgumentsRequired("${this.id} cleanCache() requires a symbol argument")
                }
                if (timeframe.size == 0) {
                    throw ArgumentsRequired("${this.id} cleanCache() requires a timeframe argument")
                }
                if (this.ohlcvs.contains(symbol)) {
                    if (let Some(symbolOhlcvs) <- (this.ohlcvs.jsGet(symbol) as Dict)) {
                        symbolOhlcvs.remove(timeframe)
                    }
                }
            }
        } else if (symbols.size > 0) {
            for (i in 0..symbols.size) {
                let symbol = this.safeString(symbols, i, "")
                if (topic == "trades") {
                    if (this.trades.contains(symbol)) { this.trades.remove(symbol) }
                } else if (topic == "orderbook") {
                    if (this.orderbooks.contains(symbol)) { this.orderbooks.remove(symbol) }
                } else if (topic == "ticker") {
                    if (this.tickers.contains(symbol)) { this.tickers.remove(symbol) }
                } else if (topic == "bidsasks") {
                    if (this.bidsasks.contains(symbol)) { this.bidsasks.remove(symbol) }
                }
            }
        } else {
            if (topic == "myTrades") {
                this.myTrades = None
            } else if (topic == "orders") {
                this.orders = None
            } else if (topic == "positions") {
                if (this.positions.isSome()) {
                    this.positions = None
                    for (url in this.clients.keys()) {
                        if (let Some(c) <- (this.clients.jsGet(url) as Client)) {
                            if (c.futures.contains("fetchPositionsSnapshot")) {
                                c.futures.remove("fetchPositionsSnapshot")
                            }
                        }
                    }
                }
            } else if (topic == "ticker" || topic == "markPrice") {
                let keys = ArrayList<String>()
                for (k in this.tickers.keys()) { keys.add(k) }
                for (k in keys) { this.tickers.remove(k) }
            } else if (topic == "bidsasks") {
                let keys = ArrayList<String>()
                for (k in this.bidsasks.keys()) { keys.add(k) }
                for (k in keys) { this.bidsasks.remove(k) }
            }
        }
    }

    public open func timeframeFromMilliseconds(ms: Any): String {
        let msInt = ToInt(Num(ms))
        if (msInt <= 0) { return "" }
        let second: Int64 = 1000
        let minute = 60 * second
        let hour = 60 * minute
        let day = 24 * hour
        let week = 7 * day
        if (msInt % week == 0) { return (msInt / week).toString() + "w" }
        if (msInt % day == 0) { return (msInt / day).toString() + "d" }
        if (msInt % hour == 0) { return (msInt / hour).toString() + "h" }
        if (msInt % minute == 0) { return (msInt / minute).toString() + "m" }
        if (msInt % 1000 == 0) { return (msInt / 1000).toString() + "s" }
        ""
    }

    public open func lockId(): Unit {}

    public open func unlockId(): Unit {}

    public open func lockLastNonce(): Unit {}

    public open func unlockLastNonce(): Unit {}

    public open func createOHLCVObject(symbol: String, timeframe: String, data: Any): Dict {
        let inner = Dict()
        inner.add(timeframe, data)
        let res = Dict()
        res.add(symbol, inner)
        res
    }

    public open func filterBySymbolsSinceLimit(array: Any, symbols: Any, since: ?Int64, limit: ?Int64, tail: Bool): ArrayList<Any> {
        let result = this.filterByArray(array, "symbol", symbols, false)
        this.filterBySinceLimit(result, since, limit, "timestamp", tail)
    }

    public open func getListFromArrayIndex(rows: Any, index: Any): ArrayList<String> {
        let list = this.toArray(rows)
        let results = ArrayList<String>()
        for (i in 0..list.size) {
            results.add(this.safeString(list[i], index, ""))
        }
        results
    }

    public open func `spawn`(method: Any, args: ArrayList<Any>): Future<Any> {
        spawn {
            DynInvoke(method, args)
            NULL
        }
    }

    public open func delay(timeout: Float64, method: Any, args: ArrayList<Any>): Unit {
        spawn {
            TimeSleepMs(ToInt(timeout))
            DynInvoke(method, args)
        }
        return
    }

    public open func findMessageHashes(client: Client, element: String): ArrayList<String> {
        let result = ArrayList<String>()
        for (messageHash in client.futures.keys()) {
            if (messageHash.contains(element)) {
                result.add(messageHash)
            }
        }
        result
    }

    public open func getSupportedMapping(key: Any, mapping: Dict): String {
        if (IsNull(key)) {
            throw ArgumentsRequired("${this.id} getSupportedMapping() requires a key argument")
        }
        let keyStr = AnyToStr(key)
        if (mapping.contains(keyStr)) {
            return this.safeString(mapping, keyStr, keyStr)
        }
        let keys = ArrayList<String>()
        for (k in mapping.keys()) { keys.add(k) }
        throw NotSupported("${this.id} ${keyStr} does not have a value in mapping, must be one of ${keys.jsJoin(",")}")
    }

    public open func fetchOrderBook(symbol: String, limit: ?Int64, params: Dict): Future<OrderBook> {
        spawn {
            throw NotSupported("${this.id} fetchOrderBook() is not supported yet")
        }
    }

    public open func fetchRestOrderBookSafe(symbol: String, limit: ?Int64, params: Dict): Future<?OrderBook> {
        spawn { this.fetchRestOrderBookSafeSync(symbol, limit, params) }
    }

    private func fetchRestOrderBookSafeSync(symbol: String, limit: ?Int64, params: Dict): ?OrderBook {
        let (maxRetries, fetchParams) = this.handleOptionIntegerAndParams(params, "watchOrderBook", "maxRetries", 3.0)
        var i: Int64 = 0
        while (i < maxRetries) {
            try {
                let ob = this.fetchOrderBook(symbol, limit, fetchParams).get()
                return Some(ob)
            } catch (e: Exception) {
                if (i + 1 == maxRetries) {
                    throw e
                }
            }
            i += 1
        }
        None
    }

    public open func getCacheIndex(orderbook: ?Dict, deltas: ArrayList<Any>): Int64 {
        -1
    }

    public open func loadOrderBook(client: Any, messageHash: String, symbol: String, limit: ?Int64, params: Dict): Future<Unit> {
        spawn { this.loadOrderBookSync(client, messageHash, symbol, limit, params) }
    }

    private func loadOrderBookSync(client: Any, messageHash: String, symbol: String, limit: ?Int64, params: Dict): Unit {
        var cl: ?Client = None
        if (let Some(c) <- (client as Client)) { cl = Some(c) }
        if (cl.isNone()) { return }
        let clientObj = cl.getOrThrow()
        // Serialize snapshot reset + cache replay with the WS dispatch loop (`cache.add/clear`
        // in handleMessage runs under client.dispatchLock).
        synchronized(clientObj.dispatchLock) {
            this.loadOrderBookSyncLocked(clientObj, messageHash, symbol, limit, params)
        }
    }

    private func loadOrderBookSyncLocked(clientObj: Client, messageHash: String, symbol: String, limit: ?Int64, params: Dict): Unit {
        if (!this.orderbooks.contains(symbol)) {
            clientObj.reject(ExchangeError("${this.id} loadOrderBook() orderbook is not initiated"), messageHash)
            return
        }
        let maxRetries = ToInt(Num(this.handleOption("watchOrderBook", "snapshotMaxRetries", 3)))
        var tries: Int64 = 0
        var error: Any = NULL
        try {
            let stored = AsOrderBook(this.orderbooks.jsGet(symbol))
            while (tries < maxRetries) {
                let cache = stored.cache
                let fetched = this.fetchRestOrderBookSafe(symbol, limit, params).get()
                var obAsDict: ?Dict = None
                if (let Some(ob) <- fetched) { obAsDict = ob }
                let index = this.getCacheIndex(obAsDict, cache)
                if (index >= 0) {
                    if (let Some(ob) <- fetched) {
                        stored.reset(ob)
                    }
                    let tail = ArrayList<Any>()
                    var k = index
                    while (k < cache.size) {
                        tail.add(cache[k])
                        k += 1
                    }
                    this.handleBookDeltas(stored, tail)
                    stored.cache.clear()
                    clientObj.resolve(stored, messageHash)
                    return
                }
                tries += 1
            }
            error = ExchangeError("${this.id} nonce is behind the cache after ${maxRetries} tries.")
        } catch (e: Exception) {
            error = e
        }
        clientObj.reject(error, messageHash)
        if (IsNull(clientObj.error)) {
            clientObj.error = error
        }
        clientObj.close()
        if (this.clients.contains(clientObj.url) && Eq(this.clients.jsGet(clientObj.url), clientObj)) {
            this.clients.remove(clientObj.url)
        }
        this.orderbooks.add(symbol, this.orderBook())
        return
    }

    public open func aggregate(bidasks: ArrayList<Any>): ArrayList<Any> {
        let result = Dict()
        for (item in bidasks) {
            let row = wsDynamicList(item)
            if (row.size < 2) { continue }
            let price = row[0]
            let volume = Num(row[1])
            if (volume > 0.0) {
                let key = AnyToStr(price)
                var prev = 0.0
                if (result.contains(key)) {
                    prev = Num(result.jsGet(key))
                }
                result.add(key, prev + volume)
            }
        }
        let out = ArrayList<Any>()
        for (key in result.keys()) {
            let pair = ArrayList<Any>()
            pair.add(ParseFloat(key))
            pair.add(ParseFloat(AnyToStr(result.jsGet(key))))
            out.add(pair)
        }
        out
    }

    public open func clone(x: Any): Any {
        WsDeepClone(x)
    }

    public open func safeFloat2(o: Any, k1: Any, k2: Any, _default: ?Float64): ?Float64 {
        let first = this.safeFloat(o, k1, None)
        if (first.isSome()) { return first }
        let second = this.safeFloat(o, k2, None)
        if (second.isSome()) { return second }
        _default
    }

    public open func safeFloat2(o: Any, k1: Any, k2: Any, _default: Float64): Float64 {
        let first = this.safeFloat(o, k1, None)
        if (first.isSome()) { return first.getOrThrow() }
        let second = this.safeFloat(o, k2, None)
        if (second.isSome()) { return second.getOrThrow() }
        _default
    }

    public open func safeFloat2(o: Any, k1: Any, k2: Any): ?Float64 {
        this.safeFloat2(o, k1, k2, None)
    }

    public open func removeRepeatedTradesFromArray(input: Any): ArrayList<Any> {
        let entries = this.toArray(input)
        let uniqueResult = Dict()
        for (i in 0..entries.size) {
            let entry = entries[i]
            var entryId = this.safeString(entry, "id", "")
            if (entryId.size == 0) {
                let price = this.safeString(entry, "price", "")
                let amount = this.safeString(entry, "amount", "")
                let timestamp = this.safeString(entry, "timestamp", None)
                let side = this.safeString(entry, "side", "")
                if (timestamp.isNone()) {
                    throw ExchangeError("${this.id} removeRepeatedTradesFromArray() missing timestamp")
                }
                entryId = "t_${timestamp.getOrThrow()}_${side}_${price}_${amount}"
            }
            if (!uniqueResult.contains(entryId)) {
                uniqueResult.add(entryId, entry)
            }
        }
        uniqueResult.values()
    }

    public open func parseWsTrade(trade: Any, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseWsTrade() is not supported yet")
    }

    public open func parseWsOrder(order: Any, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseWsOrder() is not supported yet")
    }

    public open func parseWsOrderTrade(trade: Any, market: ?Dict): Dict {
        throw NotSupported("${this.id} parseWsOrderTrade() is not supported yet")
    }

    public open func parseWsTrades(trades: Any, market: ?Dict, since: ?Int64, limit: ?Int64, params: Dict): ArrayList<Dict> {
        let rows = this.toArray(trades)
        let result = ArrayList<Dict>()
        for (i in 0..rows.size) {
            let parsed = this.parseWsTrade(rows[i], market)
            result.add(this.`extend`(parsed, params))
        }
        let sorted = this.sortBy2(AnyList(result), "timestamp", "id", false, Float64(1.0))
        let symbol = this.safeString(market, "symbol", None)
        let filtered = this.filterBySymbolSinceLimit(sorted, symbol, since, limit, false)
        let out = ArrayList<Dict>()
        for (item in filtered) {
            out.add(AsDict(item))
        }
        out
    }

    public open func marketOrNull(symbol: ?String): ?Dict {
        if (symbol.isNone()) {
            return None
        }
        Some(this.market(symbol))
    }

    public open func handleTriggerAndParams(params: Dict): (Bool, Dict) {
        let isTrigger = this.safeBool(params, "trigger", false) || this.safeBool(params, "stop", false)
        let paramsOmitted = if (isTrigger) { this.omit(params, ArrayList<Any>(["trigger", "stop"])) } else { params }
        (isTrigger, paramsOmitted)
    }

    public open func isTriggerOrder(params: Dict): (Bool, Dict) {
        this.handleTriggerAndParams(params)
    }

    public open func decodeProtoMsg(data: Any): Dict {
        if (let Some(d) <- (data as Dict)) {
            return d
        }
        if (let Some(bytes) <- (data as Array<Byte>)) {
            return DecodeMexcProto(bytes)
        }
        throw NotSupported("${this.id} decodeProtoMsg() requires a Dict or binary frame")
    }

    public open func binaryToString(binary: Any): String {
        if (let Some(bytes) <- (binary as Array<Byte>)) {
            return String.fromUtf8(bytes)
        }
        if (let Some(s) <- (binary as String)) {
            return s
        }
        AnyToStr(binary)
    }

    /** safeValue: raw prop read with a fallback (TS functions/type.ts safeValue). */
    public open func safeValue(o: Any, k: Any, _default: Any): Any {
        let v = SafeValue(o, k)
        if (IsNull(v)) { return _default }
        v
    }

    /** safeValue2: first defined value among two keys, else fallback (TS prop2). */
    public open func safeValue2(o: Any, k1: Any, k2: Any, _default: Any): Any {
        let first = SafeValue(o, k1)
        if (!IsNull(first)) { return first }
        let second = SafeValue(o, k2)
        if (!IsNull(second)) { return second }
        _default
    }

    /** safeValueN: first defined value among a key list, else fallback. */
    public open func safeValueN(o: Any, keys: ArrayList<Any>, _default: Any): Any {
        if (IsNull(o)) { return _default }
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (!IsNull(v)) { return v }
        }
        _default
    }

    /** safeIntegerProductN: first present key, truncated to an integer after multiplying by factor. */
    public open func safeIntegerProductN(o: Any, keys: ArrayList<Any>, factor: Float64, _default: ?Int64): ?Int64 {
        if (IsNull(o)) { return _default }
        for (i in 0..keys.size) {
            let v = SafeValue(o, keys[i])
            if (IsNull(v) || v is Option<Any>) { continue }
            let n = Num(v)
            if (n.isNaN()) { return _default }
            return Some(ToInt(n * factor))
        }
        _default
    }

    /** unique: order-preserving deduplication (TS functions/generic.ts unique). */
    public open func unique(x: Any): ArrayList<Any> {
        let out = ArrayList<Any>()
        if (let Some(list) <- (x as ArrayList<Any>)) {
            for (item in list) {
                if (!this.inArray(item, out)) { out.add(item) }
            }
        } else if (let Some(list) <- (x as ArrayList<String>)) {
            for (item in list) {
                if (!this.inArray(item, out)) { out.add(item) }
            }
        } else if (let Some(list) <- (x as ArrayList<Int64>)) {
            for (item in list) {
                if (!this.inArray(item, out)) { out.add(item) }
            }
        } else if (let Some(list) <- (x as ArrayList<Float64>)) {
            for (item in list) {
                if (!this.inArray(item, out)) { out.add(item) }
            }
        }
        out
    }

    /** getFetchCache: the requests recorded when options.fetchHistoryCacheSize > 0. */
    public open func getFetchCache(): ArrayList<Dict> {
        this.fetchHistoryCache
    }

    /** addFetchCache: bounded push of a {request,response,error} record (TS addFetchCache). */
    public open func addFetchCache(data: Dict): Unit {
        if (this.fetchHistoryCacheSize <= 0) { return }
        if (Int64(this.fetchHistoryCache.size) >= this.fetchHistoryCacheSize) {
            this.fetchHistoryCache.remove(at: 0)
        }
        this.fetchHistoryCache.add(data)
    }

    /** setMarketsFromExchange: share loaded market tables between equal-id exchanges (TS base). */
    public open func setMarketsFromExchange(sourceExchange: Exchange): Exchange {
        if (this.id != sourceExchange.id) {
            throw ArgumentsRequired("${this.id} shareMarkets() can only share markets with exchanges of the same type (got ${sourceExchange.id})")
        }
        if (sourceExchange.markets.isNone()) {
            throw ExchangeError("setMarketsFromExchange() source exchange must have loaded markets first. Can call by using loadMarkets function")
        }
        this.markets = sourceExchange.markets
        this.markets_by_id = sourceExchange.markets_by_id
        this.symbols = sourceExchange.symbols
        this.ids = sourceExchange.ids
        this.currencies = sourceExchange.currencies
        this.currencies_by_id = sourceExchange.currencies_by_id
        this.baseCurrencies = sourceExchange.baseCurrencies
        this.quoteCurrencies = sourceExchange.quoteCurrencies
        this.codes = sourceExchange.codes
        let sourceOptions = sourceExchange.options
        let sourceExchangeHelpers = this.safeList(sourceOptions, "marketHelperProps", ArrayList<Any>())
        for (i in 0..sourceExchangeHelpers.size) {
            let helper = this.safeString(sourceExchangeHelpers, i, "")
            if (!IsNull(RawValue(sourceOptions, helper))) {
                this.options.add(helper, sourceOptions.jsGet(helper))
            }
        }
        this
    }

    /** roundTimeframe: round a timestamp down/up to the given timeframe boundary (TS misc.ts). */
    public open func roundTimeframe(timeframe: String, timestamp: Float64, direction: Float64): Float64 {
        let ts = ToInt(timestamp)
        let dir = ToInt(direction)
        let amount = ParseFloat(timeframe[0..timeframe.size - 1])
        let unit = timeframe.charAt(timeframe.size - 1)
        if (((unit == "w") || (unit == "M") || (unit == "y")) && (amount >= 1.0) && (Float64(ToInt(amount)) == amount)) {
            let amt = ToInt(amount)
            let days = FloorDiv(ts, 86400000)
            let civil = CivilFromDays(days)
            let year = civil[0]
            let month0 = civil[1]
            var rounded: Int64 = 0
            if (unit == "w") {
                let dayOfWeek = FloorMod(days + 4, 7) // JS getUTCDay(): 0=Sunday
                let daysSinceMonday = FloorMod(dayOfWeek + 6, 7)
                let monday = days - daysSinceMonday
                let epochMonday = Int64(4) // 1970-01-05 = day 4
                let weeksSinceEpochMonday = FloorDiv(monday - epochMonday, 7)
                let roundedWeeks = FloorDiv(weeksSinceEpochMonday, amt) * amt
                rounded = (epochMonday + roundedWeeks * 7) * 86400000
                if (dir == ROUND_UP) {
                    rounded += amt * 7 * 86400000
                }
            } else if (unit == "M") {
                let monthsSinceYearZero = year * 12 + month0
                let roundedMonths = FloorDiv(monthsSinceYearZero, amt) * amt
                let year2 = FloorDiv(roundedMonths, 12)
                let month2 = FloorMod(roundedMonths, 12)
                rounded = DaysFromCivil(year2, month2, 1) * 86400000
                if (dir == ROUND_UP) {
                    let normalized = NormalizeYearMonth(year2, month2 + amt)
                    rounded = DaysFromCivil(normalized[0], normalized[1], 1) * 86400000
                }
            } else {
                let year2 = FloorDiv(year, amt) * amt
                rounded = DaysFromCivil(year2, 0, 1) * 86400000
                if (dir == ROUND_UP) {
                    rounded = DaysFromCivil(year2 + amt, 0, 1) * 86400000
                }
            }
            return Float64(rounded)
        }
        let ms = this.parseTimeframe(timeframe) * 1000
        let offset = ts % ms
        var result = ts - offset
        if (dir == ROUND_UP) { result += ms }
        Float64(result)
    }
}

/** floor division for positive divisor (JS Math.floor(a / b)). */
func FloorDiv(a: Int64, b: Int64): Int64 {
    if (a >= 0) { return a / b }
    -((-a + b - 1) / b)
}

/** floor modulo for positive divisor (JS ((a % b) + b) % b). */
func FloorMod(a: Int64, b: Int64): Int64 {
    a - FloorDiv(a, b) * b
}

/** Days since 1970-01-01 -> (year, 0-based month, day-of-month) (Tokyo/Howard Hinnant civil). */
func CivilFromDays(days: Int64): (Int64, Int64, Int64) {
    let z = days + 719468
    let era = FloorDiv(z, 146097)
    let doe = z - era * 146097
    let yoe = FloorDiv(doe - FloorDiv(doe, 1460) + FloorDiv(doe, 36524) - FloorDiv(doe, 146096), 365)
    let doy = doe - (365 * yoe + FloorDiv(yoe, 4) - FloorDiv(yoe, 100))
    let mp = FloorDiv(5 * doy + 2, 153)
    let day = doy - FloorDiv(153 * mp + 2, 5) + 1
    let month1 = if (mp < 10) { mp + 3 } else { mp - 9 }
    let yearExact = yoe + era * 400
    let year = if (month1 <= 2) { yearExact + 1 } else { yearExact }
    (year, month1 - 1, day)
}

/** (year, 0-based month, day) -> days since 1970-01-01 (Howard Hinnant days_from_civil). */
func DaysFromCivil(year: Int64, month0: Int64, day: Int64): Int64 {
    let normalized = NormalizeYearMonth(year, month0)
    let y = normalized[0]
    let m = normalized[1] + 1 // 1..12
    let yAdjusted = if (m <= 2) { y - 1 } else { y }
    let era = FloorDiv(yAdjusted, 400)
    let yoe = yAdjusted - era * 400
    let mAdjusted = if (m > 2) { m - 3 } else { m + 9 }
    let doy = FloorDiv(153 * mAdjusted + 2, 5) + day - 1
    let doe = yoe * 365 + FloorDiv(yoe, 4) - FloorDiv(yoe, 100) + doy
    era * 146097 + doe - 719468
}

func NormalizeYearMonth(year: Int64, month0: Int64): (Int64, Int64) {
    (year + FloorDiv(month0, 12), FloorMod(month0, 12))
}

func WsDeepClone(x: Any): Any {
    if (let Some(d) <- (x as Dict)) {
        let out = Dict()
        for (k in d.keys()) {
            out.add(k, WsDeepClone(d.jsGet(k)))
        }
        return out
    }
    if (let Some(l) <- (x as ArrayList<Any>)) {
        let out = ArrayList<Any>()
        for (item in l) {
            out.add(WsDeepClone(item))
        }
        return out
    }
    x
}

func WsSubscriptionKey(subscribeHash: Any): String {
    if (let Some(s) <- (subscribeHash as String)) {
        return s
    }
    if (IsNull(subscribeHash)) {
        return "undefined"
    }
    AnyToStr(subscribeHash)
}

/** Explicit platform-limited error for hooks whose upstream implementation is a WASM module. */
func WasmPlatformUnsupported(exchangeId: String, method: String): NotSupported {
    NotSupported("${exchangeId} ${method}() requires an upstream WASM signer (zklighter / zkLink contract signer); the Cangjie target has no WASM execution platform. This is a platform limitation: public REST/WebSocket endpoints remain usable, while signed calls must run from another CCXT language binding.")
}

func WsMakeOrderBook(snapshot: Dict, depth: Int64): WsOrderBook {
    let book = WsOrderBook()
    book.setup(snapshot, Some(depth))
    book
}

func WsMakeIndexedOrderBook(snapshot: Dict, depth: Int64): IndexedOrderBook {
    let book = IndexedOrderBook()
    book.setup(snapshot, Some(depth))
    book
}

func WsMakeCountedOrderBook(snapshot: Dict, depth: Int64): CountedOrderBook {
    let book = CountedOrderBook()
    book.setup(snapshot, Some(depth))
    book
}

/** Short reason phrases for the statuses the venues actually answer with. */
func HttpStatusText(status: Int64): String {
    match (status) {
        case 400 => "Bad Request"
        case 401 => "Unauthorized"
        case 403 => "Forbidden"
        case 404 => "Not Found"
        case 405 => "Method Not Allowed"
        case 408 => "Request Timeout"
        case 418 => "I'm a teapot"
        case 429 => "Too Many Requests"
        case 500 => "Internal Server Error"
        case 502 => "Bad Gateway"
        case 503 => "Service Unavailable"
        case 504 => "Gateway Timeout"
        case _ => "HTTP Error"
    }
}

/** Numeric index of `k` into a row of length `n` (JS `k in array` for indexes). */
func arrayIndexKey(k: Any, n: Int64): ?Int64 {
    var idx: ?Int64 = None
    if (let Some(i) <- (k as Int64)) {
        idx = Some(i)
    } else if (let Some(f) <- (k as Float64)) {
        if (!f.isNaN() && f == Float64(ToInt(f))) { idx = Some(ToInt(f)) }
    } else if (let Some(s) <- (k as String)) {
        let parsed = ParseFloat(s)
        if (!parsed.isNaN() && parsed == Float64(ToInt(parsed))) { idx = Some(ToInt(parsed)) }
    }
    if (let Some(i) <- idx) {
        if (i >= 0 && i < n) { return Some(i) }
    }
    None
}

func RawIndex<T>(list: ArrayList<T>, k: Any): Any {
    if (let Some(index) <- arrayIndexKey(k, list.size)) {
        return list[index]
    }
    NULL
}

/** `d[k]` on an Any-typed container: missing key or non-container reads as undefined (raw). */
func RawValue(o: Any, k: Any): Any {
    if (let Some(d) <- (o as Dict)) {
        return d.jsGet(AnyToStr(k))
    }
    // TS functions returning tuples ([value, params] destructured as arrays) are sometimes
    // passed whole to safeString/safeDict/safeValue( tuple, index ) — index the tuple here.
    if (let Some(tuple) <- (o as (Any, Dict))) {
        if (let Some(index) <- arrayIndexKey(k, Int64(2))) {
            if (index == 0) { return tuple[0] }
            if (index == 1) { return tuple[1] }
        }
        return NULL
    }
    // OHLCV rows are represented as 6-tuples; dynamic helpers (safeInteger/safeNumber/sortBy)
    // read their slots by index.
    if (let Some(tuple) <- (o as (?Float64, ?Float64, ?Float64, ?Float64, ?Float64, ?Float64))) {
        if (let Some(index) <- arrayIndexKey(k, Int64(6))) {
            if (index == 0) { return OptToAny(tuple[0]) }
            if (index == 1) { return OptToAny(tuple[1]) }
            if (index == 2) { return OptToAny(tuple[2]) }
            if (index == 3) { return OptToAny(tuple[3]) }
            if (index == 4) { return OptToAny(tuple[4]) }
            if (index == 5) { return OptToAny(tuple[5]) }
        }
        return NULL
    }
    if (let Some(tuple) <- (o as (Float64, Float64, Float64, Float64, Float64, Float64))) {
        if (let Some(index) <- arrayIndexKey(k, Int64(6))) {
            if (index == 0) { return tuple[0] }
            if (index == 1) { return tuple[1] }
            if (index == 2) { return tuple[2] }
            if (index == 3) { return tuple[3] }
            if (index == 4) { return tuple[4] }
            if (index == 5) { return tuple[5] }
        }
        return NULL
    }
    // Other common helper tuple shapes returned by exchange methods and read dynamically.
    if (let Some(t) <- (o as (Bool, Bool))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (Dict, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (Bool, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (String, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (?String, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return OptToAny(t[0]) }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (?Bool, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return OptToAny(t[0]) }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (?Int64, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return OptToAny(t[0]) }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (Float64, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (Int64, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (String, String))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (Int64, Int64))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] } }
        return NULL
    }
    if (let Some(t) <- (o as (String, ?String))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return t[0] }; if (i == 1) { return OptToAny(t[1]) } }
        return NULL
    }
    if (let Some(t) <- (o as (?String, ?String))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(2))) { if (i == 0) { return OptToAny(t[0]) }; if (i == 1) { return OptToAny(t[1]) } }
        return NULL
    }
    if (let Some(t) <- (o as (String, String, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(3))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] }; if (i == 2) { return t[2] } }
        return NULL
    }
    if (let Some(t) <- (o as (String, ?String, Dict))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(3))) { if (i == 0) { return t[0] }; if (i == 1) { return OptToAny(t[1]) }; if (i == 2) { return t[2] } }
        return NULL
    }
    if (let Some(t) <- (o as (Bool, Bool, Any))) {
        if (let Some(i) <- arrayIndexKey(k, Int64(3))) { if (i == 0) { return t[0] }; if (i == 1) { return t[1] }; if (i == 2) { return t[2] } }
        return NULL
    }
    // Optional receivers are common: `safeString(market, 'symbol')` where market: ?Dict and
    // generated calls pass `Option<Dict>.Some(market)`.
    if (let Some(optDict) <- (o as Option<Dict>)) {
        if (let Some(d) <- optDict) {
            return d.jsGet(AnyToStr(k))
        }
        return NULL
    }
    if (let Some(list) <- (o as ArrayList<Any>)) {
        return RawIndex(list, k)
    }
    if (let Some(optList) <- (o as Option<ArrayList<Any>>)) {
        if (let Some(list) <- optList) {
            return RawIndex(list, k)
        }
        return NULL
    }
    // Typed generic lists are invariant, so each concrete ArrayList<T> boxed into Any needs its
    // own branch before indexing (`symbolsAndTimeframes` rows are ArrayList<String>).
    if (let Some(list) <- (o as ArrayList<String>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Int64>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Float64>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Bool>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Dict>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<ArrayList<String>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<ArrayList<Any>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<?Float64>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Option<String>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Option<Int64>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Option<Float64>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Option<Bool>>)) { return RawIndex(list, k) }
    if (let Some(list) <- (o as ArrayList<Option<Dict>>)) { return RawIndex(list, k) }
    // Typed runtime containers (orderbook sides, ArrayCache, WsArrayLike wrappers): index their rows.
    if (let Some(like) <- (o as WsArrayLike)) {
        let items = like.items()
        if (let Some(index) <- arrayIndexKey(k, items.size)) {
            return items.jsGet(index)
        }
        return NULL
    }
    NULL
}

/**
 * TS `prop (o, k)` / `prop2`: missing keys, null and the empty string all read as undefined
 * (ccxt's `safe*` accessors treat `''` as absent; `RawValue` is the bare `o[k]`).
 */
func SafeValue(o: Any, k: Any): Any {
    let v = RawValue(o, k)
    if (IsNull(v)) { return NULL }
    if (let Some(s) <- (v as String)) {
        if (s.size == 0) { return NULL }
        return s
    }
    v
}

/** Percent-encode everything but `[A-Za-z0-9-_.~]`. */
func PercentEncode(s: String): String {
    let unreserved = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~"
    let out = StringBuilder()
    for (b in s.toArray()) {
        let c = Rune(UInt32(b))
        let ch = c.toString()
        if (unreserved.jsIndexOf(ch) >= 0) {
            out.append(ch)
        } else {
            let hex = "0123456789ABCDEF"
            out.append("%")
            out.append(hex.charAt(Int64(b) / 16))
            out.append(hex.charAt(Int64(b) % 16))
        }
    }
    out.toString()
}

func IsSpaceByte(b: Byte): Bool {
    b == b' ' || b == b'\t' || b == b'\n' || b == b'\r' || b == 11 || b == 12
}

/** JS `array.slice (first, second)` index math (negative indices count from the end). */
func arraySliceRange(n: Int64, first: Float64, second: ?Int64): (Int64, Int64) {
    var from = Int64(first)
    if (from < 0) { from = n + from }
    if (from < 0) { from = 0 }
    if (from > n) { from = n }
    var to = n
    if (let Some(s) <- second) {
        to = s
        if (to < 0) { to = n + to }
        if (to < 0) { to = 0 }
        if (to > n) { to = n }
    }
    if (to < from) { to = from }
    (from, to)
}

/** Lowercase hex of an integer (JS `Number#toString (16)`; negatives keep the `-`). */
func IntToHexString(value: Int64): String {
    if (value == 0) { return "0" }
    let digits = "0123456789abcdef".toArray()
    let out = ArrayList<Byte>()
    var n = value
    var negative = false
    if (n < 0) {
        negative = true
        n = -n
    }
    while (n > 0) {
        out.add(digits[n % 16])
        n = n / 16
    }
    if (negative) { out.add(b'-') }
    let result = ArrayList<Byte>()
    var i = out.size - 1
    while (i >= 0) {
        result.add(out[i])
        i -= 1
    }
    String.fromUtf8(result.toArray())
}

/** String view of a text-like value (String passthrough, bytes decoded). */
func CryptoToString(x: Any): String {
    if (let Some(s) <- (x as String)) { return s }
    if (let Some(b) <- (x as Array<Byte>)) { return String.fromUtf8(b) }
    AnyToStr(x)
}

/** Literal replace-all (JS `s.replaceAll (from, to)`); empty `from` returns the input. */
func ReplaceAll(s: String, from: String, to: String): String {
    if (from.size == 0) { return s }
    let out = StringBuilder()
    var i = 0
    let n = s.size
    while (i < n) {
        if (i + from.size <= n && s[i..(i + from.size)] == from) {
            out.append(to)
            i += from.size
        } else {
            out.append(s[i..(i + 1)])
            i += 1
        }
    }
    out.toString()
}

/** Standard base64 → url-safe base64 without padding (JS `base64ToBase64Url`). */
func Base64ToBase64Url(base64: String): String {
    let out = ArrayList<Byte>()
    for (b in base64.toArray()) {
        if (b == b'+') {
            out.add(b'-')
        } else if (b == b'/') {
            out.add(b'_')
        } else if (b == b'=') {
            continue
        } else {
            out.add(b)
        }
    }
    String.fromUtf8(out.toArray())
}

/** Milliseconds sleep (free function so the Exchange.sleep method does not shadow std.time.sleep). */
func TimeSleepMs(ms: Int64): Unit {
    if (ms > 0) {
        sleep(Duration.millisecond * ms)
    }
}

/**
 * BigInt-ish string parse: `0x`-prefixed hex or decimal digits, wrapping on overflow (the
 * hand-written base stores TS `bigint` call-throughs in Int64).
 */
@OverflowWrapping
func ParseBigIntString(text: String): Int64 {
    var s = text.trim()
    var negative = false
    var base: Int64 = 10
    if (s.size > 0 && s.toArray()[0] == b'-') {
        negative = true
        s = s[1..s.size]
    } else if (s.size > 0 && s.toArray()[0] == b'+') {
        s = s[1..s.size]
    }
    if (s.size >= 2 && (s[0..2] == "0x" || s[0..2] == "0X")) {
        base = 16
        s = s[2..s.size]
    }
    var out: Int64 = 0
    for (b in s.toArray()) {
        var d: Int64 = 0
        if (b >= b'0' && b <= b'9') {
            d = Int64(b - b'0')
        } else if (b >= b'a' && b <= b'f') {
            d = Int64(b - b'a') + 10
        } else if (b >= b'A' && b <= b'F') {
            d = Int64(b - b'A') + 10
        } else {
            continue
        }
        out = out * base + d
    }
    if (negative) { return -out }
    out
}

/** Arbitrary-precision BigInt from the JS-style values accepted by TS `BigInt(...)`. */
func BigIntFromStringValue(value: Any): BigInt {
    if (let Some(b) <- (value as BigInt)) { return b }
    if (let Some(i) <- (value as Int64)) { return BigInt.parse(i.toString(), radix: 10) }
    if (let Some(f) <- (value as Float64)) {
        if (f.isNaN() || f.isInf()) {
            throw Exception("cannot convert NaN or Infinity to BigInt")
        }
        return BigInt.parse(ToInt(f).toString(), radix: 10)
    }
    if (let Some(bv) <- (value as Bool)) {
        if (bv) { return SECP_ONE }
        return SECP_ZERO
    }
    if (let Some(s0) <- (value as String)) {
        var s = s0.trim()
        if (s.size == 0) {
            throw Exception("invalid BigInt string")
        }
        var negative = false
        if (s.startsWith("-")) {
            negative = true
            s = s[1..s.size]
        } else if (s.startsWith("+")) {
            s = s[1..s.size]
        }
        var radixValue: Int64 = 10
        if (s.size >= 2 && (s[0..2] == "0x" || s[0..2] == "0X")) {
            radixValue = 16
            s = s[2..s.size]
        }
        if (s.size == 0) { return SECP_ZERO }
        var b = BigInt.parse(s, radix: radixValue)
        if (negative) { b = SECP_ZERO - b }
        return b
    }
    throw Exception("invalid BigInt value of type ${TypeOf(value)}")
}

/** Modular exponentiation on Int64 with wrapping arithmetic (TS `modPow`). */
@OverflowWrapping
func ModPowInt(base: Int64, exponent: Int64, modulus: Int64): Int64 {
    if (modulus == 0) { return 0 }
    var result: Int64 = 1 % modulus
    var b = base % modulus
    var e = exponent
    while (e > 0) {
        if ((e & 1) == 1) {
            result = (result * b) % modulus
        }
        b = (b * b) % modulus
        e = e >> 1
    }
    result
}

/** Base58 (bitcoin alphabet) decode. */
func Base58Decode(s: String): Array<Byte> {
    let alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
    let digits = ArrayList<Int64>()
    let symbols = s.toArray()
    for (i in 0..symbols.size) {
        let ch = Rune(UInt32(symbols[i])).toString()
        let idx = alphabet.jsIndexOf(ch)
        if (idx < 0) {
            throw Exception("base58: invalid character")
        }
        digits.add(idx)
    }
    let bytes = ArrayList<Byte>()
    for (i in 0..digits.size) {
        var carry = digits[i]
        var j = 0
        while (j < bytes.size) {
            let cur = Int64(bytes[j]) * 58 + carry
            bytes[j] = UInt8(cur % 256)
            carry = cur / 256
            j += 1
        }
        while (carry > 0) {
            bytes.add(UInt8(carry % 256))
            carry = carry / 256
        }
    }
    let out = ArrayList<Byte>()
    var leading = 0
    while (leading < symbols.size && symbols[leading] == b'1') {
        out.add(0)
        leading += 1
    }
    var i = bytes.size - 1
    while (i >= 0) {
        out.add(bytes[i])
        i -= 1
    }
    out.toArray()
}

/** Base58 (bitcoin alphabet) encode. */
func Base58Encode(data: Array<Byte>): String {
    let alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz".toArray()
    let digits = ArrayList<Int64>()
    for (i in 0..data.size) {
        var carry = Int64(data[i])
        var j = 0
        while (j < digits.size) {
            let cur = digits[j] * 256 + carry
            digits[j] = cur % 58
            carry = cur / 58
            j += 1
        }
        while (carry > 0) {
            digits.add(carry % 58)
            carry = carry / 58
        }
    }
    let out = ArrayList<Byte>()
    var z = 0
    while (z < data.size && data[z] == 0) {
        out.add(alphabet[0])
        z += 1
    }
    var i = digits.size - 1
    while (i >= 0) {
        out.add(alphabet[digits[i]])
        i -= 1
    }
    String.fromUtf8(out.toArray())
}

/** Base58Check encode: base58(payload || first 4 bytes of double-SHA256(payload)). */
public func Base58CheckEncode(payload: Array<Byte>): String {
    let checksum = DigestBytes("sha256", DigestBytes("sha256", payload))
    Base58Encode(secpBytesConcat(payload, checksum[0..4]))
}

/** Base58Check decode: verifies the trailing 4-byte double-SHA256 checksum. */
public func Base58CheckDecode(s: String): Array<Byte> {
    let raw = Base58Decode(s)
    if (raw.size < 4) {
        throw Exception("base58check: too short")
    }
    let payload = raw[0..(raw.size - 4)]
    let checksum = DigestBytes("sha256", DigestBytes("sha256", payload))
    for (i in 0..4) {
        if (raw[raw.size - 4 + i] != checksum[i]) {
            throw Exception("base58check: invalid checksum")
        }
    }
    payload
}

/** ASN.1 DER length field: (length, next position). */
func ReadDerLength(der: Array<Byte>, pos: Int64): (Int64, Int64) {
    var p = pos
    var len = Int64(der[p])
    p += 1
    if ((len & 0x80) != 0) {
        let n = len & 0x7f
        len = 0
        var i = 0
        while (i < n) {
            len = (len << 8) | Int64(der[p])
            p += 1
            i += 1
        }
    }
    (len, p)
}

/** ASN.1 DER INTEGER as hex without its sign byte: (hex, next position). */
func ReadDerInt(der: Array<Byte>, pos: Int64): (String, Int64) {
    var p = pos
    if (Int64(der[p]) != 0x02) {
        throw Exception("expected INTEGER while reading DH_param file")
    }
    p += 1
    let (len, afterLen) = ReadDerLength(der, p)
    p = afterLen
    var hex = BytesToHex(der[p..(p + len)])
    p += len
    if (hex.size >= 2 && hex[0..2] == "00") {
        hex = hex[2..hex.size]
    }
    (hex, p)
}

/** Explicit unit value (a spawn body needs a Unit tail for Future<Unit>). */
func NoopUnit(): Unit {}
