// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// HTTP over the system libcurl through the C FFI (probe-verified syntax): the stdx `net.http`
// client drags the stdx native TLS stack with it, while ccxt only needs one blocking request
// at a time — exchanges are awaited serially inside `spawn` cores.
//
// Concurrency note: the response accumulator is a single module-level buffer, so one request
// runs at a time per process. Awaiting spawn cores does not guarantee that (exchange cores fan
// out parallel requests), so `HttpFetch` serializes itself behind `httpMutex`; per-request
// userdata plumbing through the write callback would lift that limit.

package ccxt

import std.collection.*
import std.sync.*

foreign {
    func curl_easy_init(): CPointer<Unit>
    func curl_easy_setopt(handle: CPointer<Unit>, option: Int64, ...): Int64
    func curl_easy_perform(handle: CPointer<Unit>): Int64
    func curl_easy_getinfo(handle: CPointer<Unit>, info: Int64, ...): Int64
    func curl_easy_cleanup(handle: CPointer<Unit>): Unit
    func curl_slist_append(list: CPointer<Unit>, text: CString): CPointer<Unit>
    func curl_slist_free_all(list: CPointer<Unit>): Unit
}

// libcurl option codes verified against the SDK's curl/curl.h (CURLOPTTYPE_* offsets included).
const CURL_OPT_URL: Int64 = 10002
const CURL_OPT_POSTFIELDS: Int64 = 10015
const CURL_OPT_USERAGENT: Int64 = 10018
const CURL_OPT_HTTPHEADER: Int64 = 10023
const CURL_OPT_CUSTOMREQUEST: Int64 = 10036
const CURL_OPT_FOLLOWLOCATION: Int64 = 52
const CURL_OPT_NOSIGNAL: Int64 = 99
const CURL_OPT_PROXY: Int64 = 10004
const CURL_OPT_PROXYTYPE: Int64 = 101
const CURL_OPT_SSL_VERIFYPEER: Int64 = 64
const CURL_OPT_SSL_VERIFYHOST: Int64 = 81
const CURL_PROXYTYPE_HTTP: Int64 = 0
const CURL_PROXYTYPE_HTTPS: Int64 = 2
const CURL_PROXYTYPE_SOCKS5: Int64 = 5
const CURL_PROXYTYPE_SOCKS5_HOSTNAME: Int64 = 7
const CURL_ERR_OPERATION_TIMEDOUT: Int64 = 28
const CURL_OPT_ACCEPT_ENCODING: Int64 = 10102
const CURL_OPT_TIMEOUT_MS: Int64 = 155
const CURL_OPT_CONNECTTIMEOUT_MS: Int64 = 156
const CURL_OPT_WRITEFUNCTION: Int64 = 20011
const CURL_OPT_HEADERFUNCTION: Int64 = 20079
const CURL_OPT_POSTFIELDSIZE: Int64 = 60
const CURL_INFO_RESPONSE_CODE: Int64 = 0x200002

/** The in-flight response body. One request at a time (see the file comment). */
var curlBodyBuffer = ArrayList<Byte>()

/** The in-flight response header block (`HTTP/1.1 200 OK\r\nKey: value\r\n...`). */
var curlHeaderBuffer = ArrayList<Byte>()

/** Serializes HttpFetch so concurrent spawn cores never interleave into `curlBodyBuffer`. */
let httpMutex = Mutex()

/** libcurl write callback: `size_t cb(char *ptr, size_t size, size_t nmemb, void *userdata)`. */
@C
func curlWriteCallback(ptr: CPointer<Byte>, size: Int64, nmemb: Int64, userdata: CPointer<Unit>): Int64 {
    let total = size * nmemb
    var p = ptr
    var i: Int64 = 0
    while (i < total) {
        curlBodyBuffer.add(unsafe { p.read() })
        p = unsafe { p + 1 }
        i += 1
    }
    total
}

/** libcurl header callback: same signature, accumulates the raw header lines. */
@C
func curlHeaderCallback(ptr: CPointer<Byte>, size: Int64, nmemb: Int64, userdata: CPointer<Unit>): Int64 {
    let total = size * nmemb
    var p = ptr
    var i: Int64 = 0
    while (i < total) {
        curlHeaderBuffer.add(unsafe { p.read() })
        p = unsafe { p + 1 }
        i += 1
    }
    total
}

/** Response headers as a Dict; keys keep their wire case and get a lowercase alias. */
func parseCurlHeaders(raw: Array<Byte>): Dict {
    let d = Dict()
    let text = String.fromUtf8(raw)
    for (line in text.jsSplit("\r\n")) {
        if (line.size == 0) { continue }
        let colon = line.jsIndexOf(":")
        if (colon <= 0) { continue }
        let key = line[0..colon].trim()
        let value = line[(colon + 1)..line.size].trim()
        if (key.size == 0) { continue }
        if (d.contains(key)) {
            d.add(key, AnyToStr(d.jsGet(key)) + ", " + value)
        } else {
            d.add(key, value)
        }
        let lower = key.toAsciiLower()
        if (lower != key && !d.contains(lower)) {
            d.add(lower, value)
        }
    }
    d
}

/** One HTTP exchange. */
public struct HttpResult {
    public let status: Int64
    public let body: String
    public let headers: Dict
    public init(status: Int64, body: String, headers: Dict) {
        this.status = status
        this.body = body
        this.headers = headers
    }
}

// ---------------------------------------------------------------------------
// URL safety (server-side request hygiene)
// ---------------------------------------------------------------------------

func stripTrailingDots(host: String): String {
    var h = host
    while (h.size > 0 && h[h.size - 1] == b'.') {
        h = h[0..h.size - 1]
    }
    h
}

/** The host part of an absolute URL, lowercase (empty when the URL has none). */
func urlHostOf(url: String): String {
    let schemeAt = url.jsIndexOf("://")
    if (schemeAt < 0) { return "" }
    var rest = url[(schemeAt + 3)..url.size]
    var cut = rest.size
    for (sep in ["/", "?", "#"]) {
        let idx = rest.jsIndexOf(sep)
        if (idx >= 0 && idx < cut) { cut = idx }
    }
    rest = rest[0..cut]
    let atAt = rest.jsIndexOf("@")
    if (atAt >= 0) { rest = rest[(atAt + 1)..rest.size] }
    // strip the port (IPv6 literals keep their colons inside the brackets below)
    if (rest.jsIndexOf("[") < 0) {
        let portAt = rest.jsIndexOf(":")
        if (portAt >= 0) { rest = rest[0..portAt] }
    }
    let bracketClose = rest.jsIndexOf("]")
    if (rest.jsIndexOf("[") >= 0 && bracketClose >= 0) {
        return stripTrailingDots(rest[0..(bracketClose + 1)]).toAsciiLower()
    }
    stripTrailingDots(rest).toAsciiLower()
}

/** One inet_aton IPv4 component: decimal, 0x-hex or leading-0 octal. */
func parseIpv4Part(part: String): ?Int64 {
    if (part.size == 0) { return None }
    let bytes = part.toArray()
    var radix: Int64 = 10
    var start: Int64 = 0
    if (part.size >= 2 && bytes[0] == b'0' && (bytes[1] == b'x' || bytes[1] == b'X')) {
        radix = 16
        start = 2
    } else if (part.size > 1 && bytes[0] == b'0') {
        radix = 8
        start = 1
    }
    if (start >= Int64(bytes.size)) { return None }
    var value: Int64 = 0
    var i = start
    while (i < Int64(bytes.size)) {
        let b = bytes[i]
        var d: Int64 = -1
        if (b >= b'0' && b <= b'9') {
            d = Int64(b - b'0')
        } else if (radix == 16 && b >= b'a' && b <= b'f') {
            d = Int64(b - b'a') + 10
        } else if (radix == 16 && b >= b'A' && b <= b'F') {
            d = Int64(b - b'A') + 10
        }
        if (d < 0 || d >= radix) { return None }
        value = value * radix + d
        if (value > 0xffffffff) { return None }
        i += 1
    }
    Some(value)
}

/** IPv4 literal in canonical or inet_aton shorthand form (127.1, 2130706433, 0177.0.0.1). */
func isPrivateIPv4(host: String): Bool {
    let parts = host.jsSplit(".")
    if (parts.size < 1 || parts.size > 4) { return false }
    let parsed = ArrayList<Int64>()
    for (i in 0..parts.size) {
        if (let Some(v) <- parseIpv4Part(parts[i])) {
            parsed.add(v)
        } else {
            return false
        }
    }
    var value: Int64 = 0
    if (parsed.size == 1) {
        value = parsed[0]
    } else if (parsed.size == 2) {
        if (parsed[0] > 255 || parsed[1] > 0xffffff) { return true }
        value = parsed[0] * 16777216 + parsed[1]
    } else if (parsed.size == 3) {
        if (parsed[0] > 255 || parsed[1] > 255 || parsed[2] > 0xffff) { return true }
        value = parsed[0] * 16777216 + parsed[1] * 65536 + parsed[2]
    } else {
        for (i in 0..4) {
            if (parsed[i] > 255) { return true }
        }
        value = parsed[0] * 16777216 + parsed[1] * 65536 + parsed[2] * 256 + parsed[3]
    }
    let a = (value / 16777216) % 256
    let b = (value / 65536) % 256
    let c = (value / 256) % 256
    if (a == 0 || a == 10 || a == 127 || a >= 224) { return true }
    if (a == 100 && b >= 64 && b <= 127) { return true } // CGNAT 100.64/10
    if (a == 169 && b == 254) { return true } // link-local
    if (a == 172 && b >= 16 && b <= 31) { return true } // 172.16/12
    if (a == 192 && b == 168) { return true } // 192.168/16
    if (a == 192 && b == 0 && (c == 0 || c == 2)) { return true } // 192.0.0.0/24, TEST-NET-1
    if (a == 192 && b == 88 && c == 99) { return true } // 6to4 relay anycast
    if (a == 198 && (b == 18 || b == 19)) { return true } // benchmarking
    if (a == 198 && b == 51 && c == 100) { return true } // TEST-NET-2
    if (a == 203 && b == 0 && c == 113) { return true } // TEST-NET-3
    false
}

/**
 * Server-request guard: only http/https URLs, and never localhost, loopback, private,
 * link-local or reserved addresses. DNS-rebinding is out of scope (no resolver here).
 */
func ipv6HexGroup(text: String): Int64 {
    if (text.size == 0) { return 0 }
    var value: Int64 = 0
    for (b in text.toArray()) {
        var d: Int64 = -1
        if (b >= b'0' && b <= b'9') { d = Int64(b - b'0') }
        else if (b >= b'a' && b <= b'f') { d = Int64(b - b'a') + 10 }
        else if (b >= b'A' && b <= b'F') { d = Int64(b - b'A') + 10 }
        else { return -1 }
        value = value * 16 + d
    }
    value
}

func isPrivateIPv6(host: String): Bool {
    var text = host
    if (text.startsWith("[")) { text = text[1..text.size] }
    if (text.endsWith("]")) { text = text[0..(text.size - 1)] }
    let zone = text.jsIndexOf("%")
    if (zone >= 0) { text = text[0..zone] }
    if (text.size == 0) { return true }
    let lower = text.toAsciiLower()
    if (lower == "::" || lower == "::1" || lower == "0:0:0:0:0:0:0:1" || lower == "0:0:0:0:0:0:0:0") {
        return true
    }
    // `::ffff:...`, `::127.0.0.1` and friends: all leading-`::` forms are loopback/unassigned.
    if (lower.startsWith(":")) { return true }
    let colon = lower.jsIndexOf(":")
    if (colon <= 0) { return true }
    let firstPart = lower[0..colon]
    if (firstPart.size > 4) { return true }
    let first = ipv6HexGroup(firstPart)
    if (first < 0) { return true }
    // Only global unicast 2000::/3 is accepted; ULA fc00::/7, link-local fe80::/10,
    // multicast ff00::/8, loopback and reserved prefixes all fall outside it.
    if (first < 0x2000 || first > 0x3fff) { return true }
    if (first == 0x2001) {
        let rest = lower[(colon + 1)..lower.size]
        let colon2 = rest.jsIndexOf(":")
        let secondPart = if (colon2 >= 0) { rest[0..colon2] } else { rest }
        if (secondPart.size > 4) { return true }
        let second = ipv6HexGroup(secondPart)
        if (second == 0x0db8) { return true } // documentation 2001:db8::/32
        if (second >= 0 && second <= 0x00ff) { return true } // 2001::/23 special-use
    }
    false
}

func assertSafeHost(hostRaw: String, label: String, url: String): Unit {
    let host = stripTrailingDots(hostRaw)
    if (host.size == 0) {
        throw Exception("${label}: URL has no host: '${url}'")
    }
    if (host == "localhost" || host == "localhost.localdomain" || host == "ip6-localhost" || host == "ip6-loopback" || host == "localhost6") {
        throw Exception("${label}: refusing to request localhost '${url}'")
    }
    if (host.startsWith("[")) {
        if (isPrivateIPv6(host)) {
            throw Exception("${label}: refusing to request private or loopback IPv6 address '${url}'")
        }
        return
    }
    if (host == "::1" || host == "::") {
        throw Exception("${label}: refusing to request loopback address '${url}'")
    }
    if (isPrivateIPv4(host)) {
        throw Exception("${label}: refusing to request private address '${url}'")
    }
}

func assertFetchableUrl(url: String): Unit {
    if (!url.startsWith("http://") && !url.startsWith("https://")) {
        throw Exception("http: only http/https URLs are supported, got '${url}'")
    }
    let host = urlHostOf(url)
    assertSafeHost(host, "http", url)
}

/** Only http/https/socks5/socks5h proxies are accepted; other schemes are rejected before curl sees them. */
func validateProxyUrl(proxy: String): Int64 {
    if (proxy.startsWith("http://")) { return CURL_PROXYTYPE_HTTP }
    if (proxy.startsWith("https://")) { return CURL_PROXYTYPE_HTTPS }
    if (proxy.startsWith("socks5h://")) { return CURL_PROXYTYPE_SOCKS5_HOSTNAME }
    if (proxy.startsWith("socks5://")) { return CURL_PROXYTYPE_SOCKS5 }
    throw InvalidProxySettings("http: unsupported proxy scheme, only http/https/socks5/socks5h are allowed")
}

// ---------------------------------------------------------------------------
// HttpFetch
// ---------------------------------------------------------------------------

/**
 * One blocking HTTP exchange over libcurl.
 *
 * @param url absolute http(s) URL (validated: no localhost/private/loopback hosts)
 * @param method GET/POST/PUT/DELETE/... (POST is implied when a body is given)
 * @param headers plain String -> String header dict
 * @param body request body for non-GET methods
 * @param timeoutMs total timeout in milliseconds
 */
public func HttpFetch(url: String, method: String, headers: Dict, body: ?String, timeoutMs: Int64): HttpResult {
    HttpFetchOptions(url, method, headers, body, timeoutMs, None, true)
}

/** HttpFetch with proxy + server-SSL validation options. Redirects are never followed. */
public func HttpFetchOptions(url: String, method: String, headers: Dict, body: ?String, timeoutMs: Int64, proxyUrl: ?String, validateServerSsl: Bool): HttpResult {
    var out: ?HttpResult = None
    synchronized(httpMutex) {
        out = Some(HttpFetchLocked(url, method, headers, body, timeoutMs, proxyUrl, validateServerSsl))
    }
    out.getOrThrow()
}

func HttpFetchLocked(url: String, method: String, headers: Dict, body: ?String, timeoutMs: Int64, proxyUrl: ?String, validateServerSsl: Bool): HttpResult {
    assertFetchableUrl(url)
    let handle = unsafe { curl_easy_init() }
    curlBodyBuffer = ArrayList<Byte>()
    curlHeaderBuffer = ArrayList<Byte>()
    let methodUpper = method.toAsciiUpper()
    var slist = CPointer<Unit>()
    let keepCStrings = ArrayList<CString>()
    var statusPtr = CPointer<Int64>()
    try {
        // every CString lives in keepCStrings and is freed in the finally below (no defer in 1.2.1)
        let urlC = unsafe { LibC.mallocCString(url) }
        keepCStrings.add(urlC)
        let uaC = unsafe { LibC.mallocCString("ccxt/cangjie") }
        keepCStrings.add(uaC)
        let encodingC = unsafe { LibC.mallocCString("") }
        keepCStrings.add(encodingC)
        unsafe {
            curl_easy_setopt(handle, CURL_OPT_URL, urlC)
            curl_easy_setopt(handle, CURL_OPT_WRITEFUNCTION, curlWriteCallback)
            curl_easy_setopt(handle, CURL_OPT_HEADERFUNCTION, curlHeaderCallback)
            // never follow redirects: a 3xx could otherwise bounce onto a private/loopback host
            // that assertFetchableUrl rejected on the initial URL.
            curl_easy_setopt(handle, CURL_OPT_FOLLOWLOCATION, Int64(0))
            curl_easy_setopt(handle, CURL_OPT_NOSIGNAL, Int64(1))
            curl_easy_setopt(handle, CURL_OPT_ACCEPT_ENCODING, encodingC)
            curl_easy_setopt(handle, CURL_OPT_TIMEOUT_MS, timeoutMs)
            curl_easy_setopt(handle, CURL_OPT_CONNECTTIMEOUT_MS, timeoutMs)
            curl_easy_setopt(handle, CURL_OPT_USERAGENT, uaC)
            if (validateServerSsl) {
                curl_easy_setopt(handle, CURL_OPT_SSL_VERIFYPEER, Int64(1))
                curl_easy_setopt(handle, CURL_OPT_SSL_VERIFYHOST, Int64(2))
            } else {
                curl_easy_setopt(handle, CURL_OPT_SSL_VERIFYPEER, Int64(0))
                curl_easy_setopt(handle, CURL_OPT_SSL_VERIFYHOST, Int64(0))
            }
        }
        if (let Some(proxy) <- proxyUrl) {
            if (proxy.size > 0) {
                let proxyType = validateProxyUrl(proxy)
                let proxyC = unsafe { LibC.mallocCString(proxy) }
                keepCStrings.add(proxyC)
                unsafe {
                    curl_easy_setopt(handle, CURL_OPT_PROXY, proxyC)
                    curl_easy_setopt(handle, CURL_OPT_PROXYTYPE, proxyType)
                }
            }
        }
        if (headers.size > 0) {
            for (name in headers.keys()) {
                let line = "${name}: ${AnyToStr(headers.jsGet(name))}"
                let lineC = unsafe { LibC.mallocCString(line) }
                keepCStrings.add(lineC)
                slist = unsafe { curl_slist_append(slist, lineC) }
            }
            unsafe { curl_easy_setopt(handle, CURL_OPT_HTTPHEADER, slist) }
        }
        if (methodUpper != "GET") {
            if (methodUpper != "POST") {
                let methodC = unsafe { LibC.mallocCString(methodUpper) }
                keepCStrings.add(methodC)
                unsafe { curl_easy_setopt(handle, CURL_OPT_CUSTOMREQUEST, methodC) }
            }
            if (let Some(text) <- body) {
                let bodyC = unsafe { LibC.mallocCString(text) }
                keepCStrings.add(bodyC)
                unsafe {
                    curl_easy_setopt(handle, CURL_OPT_POSTFIELDS, bodyC)
                    curl_easy_setopt(handle, CURL_OPT_POSTFIELDSIZE, Int64(text.toArray().size))
                }
            }
        }
        let code = unsafe { curl_easy_perform(handle) }
        if (code != 0) {
            if (code == CURL_ERR_OPERATION_TIMEDOUT) {
                throw RequestTimeout("${methodUpper} ${url} request timed out (${timeoutMs.toString()} ms)")
            }
            throw NetworkError("http: curl error ${code.toString()} for ${methodUpper} ${url}")
        }
        statusPtr = unsafe { LibC.malloc<Int64>(count: 1) }
        var statusCode: Int64 = 0
        unsafe {
            statusPtr.write(statusCode)
            curl_easy_getinfo(handle, CURL_INFO_RESPONSE_CODE, statusPtr)
            statusCode = statusPtr.read()
        }
        HttpResult(statusCode, String.fromUtf8(curlBodyBuffer.toArray()), parseCurlHeaders(curlHeaderBuffer.toArray()))
    } finally {
        for (c in keepCStrings) {
            unsafe { LibC.free(c) }
        }
        unsafe { curl_slist_free_all(slist) }
        unsafe { LibC.free(statusPtr) }
        unsafe { curl_easy_cleanup(handle) }
    }
}
