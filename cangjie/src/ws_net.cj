// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// WebSocket transport over the system libcurl (8.x curl_ws_* API). libcurl owns TLS and the
// HTTP Upgrade handshake (`CURLOPT_CONNECT_ONLY = 2`), then exposes raw frame reads/writes.
// `curl_ws_recv` is non-blocking (CURLE_AGAIN) even in this mode, so `recvMessage` polls with
// a 1ms sleep; the client's receive loop runs in its own `spawn` thread.
//
// Frame assembly notes (verified against a local `ws` server):
// - libcurl flags continuation pieces with CURLWS_CONT; the final piece of a fragmented message
//   carries TEXT/BINARY and no CONT. A single large frame split across recv chunks keeps its
//   TEXT/BINARY flag and reports the remaining bytes in `bytesleft`.
// - PONG frames arrive as zero-length payload chunks with flag CURLWS_PONG (1<<6).
// - PING frames are auto-answered by libcurl unless NOAUTOPONG is set; if surfaced we echo PONG.
//
// The gzip / raw-deflate decoder below is pure Cangjie (no extra link dependency): the package
// links libcurl only, so calling zlib through FFI would need build-script changes.

package ccxt

import std.collection.*
import std.sync.*
import std.time.*

foreign {
    func curl_global_init(flags: Int64): Int64
    func curl_ws_send(handle: CPointer<Unit>, buffer: CPointer<Unit>, buflen: Int64, sent: CPointer<Int64>, fragsize: Int64, flags: Int64): Int64
    func curl_ws_recv(handle: CPointer<Unit>, buffer: CPointer<Unit>, buflen: Int64, recv: CPointer<Int64>, metap: CPointer<CPointer<Int64>>): Int64
}

const WS_OPT_URL: Int64 = 10002
const WS_OPT_PROXY: Int64 = 10004
const WS_OPT_SSL_VERIFYPEER: Int64 = 64
const WS_OPT_SSL_VERIFYHOST: Int64 = 81
const WS_OPT_HTTPHEADER: Int64 = 10023
const WS_OPT_NOSIGNAL: Int64 = 99
const WS_OPT_CONNECT_ONLY: Int64 = 141
const WS_OPT_TIMEOUT_MS: Int64 = 155
const WS_OPT_CONNECTTIMEOUT_MS: Int64 = 156

const WS_FLAG_TEXT: Int64 = 1
const WS_FLAG_BINARY: Int64 = 2
const WS_FLAG_CONT: Int64 = 4
const WS_FLAG_CLOSE: Int64 = 8
const WS_FLAG_PING: Int64 = 16
const WS_FLAG_OFFSET: Int64 = 32
const WS_FLAG_PONG: Int64 = 64

const WS_CURLE_AGAIN: Int64 = 81
const WS_CURLE_OPERATION_TIMEDOUT: Int64 = 28
const WS_RECV_CHUNK: Int64 = 65536

let wsGlobalInitMutex = Mutex()
var wsGlobalInited = false

func wsEnsureGlobalInit(): Unit {
    synchronized(wsGlobalInitMutex) {
        if (!wsGlobalInited) {
            unsafe { curl_global_init(3) }
            wsGlobalInited = true
        }
    }
}

/** Same SSRF hygiene as the HTTP path: only ws/wss and no localhost / loopback / private hosts. */
func assertWsUrl(url: String): Unit {
    if (!url.startsWith("ws://") && !url.startsWith("wss://")) {
        throw Exception("ws: only ws/wss URLs are supported, got '${url}'")
    }
    let host = urlHostOf(url)
    assertSafeHost(host, "ws", url)
}

/** One complete WebSocket message: text frames decode as UTF-8, binary frames keep raw bytes. */
public struct WsFrame {
    public let binary: Bool
    public let text: String
    public let bytes: Array<Byte>

    public init(binary: Bool, text: String, bytes: Array<Byte>) {
        this.binary = binary
        this.text = text
        this.bytes = bytes
    }
}

public class WsConnection {
    public var url: String = ""
    /** Client notified when a protocol-level PONG arrives (keep-alive liveness). */
    public var pongClient: ?Client = None

    private var handle: CPointer<Unit> = CPointer<Unit>()
    private var rbuf: CPointer<Byte> = CPointer<Byte>()
    private var nreadPtr: CPointer<Int64> = CPointer<Int64>()
    private var metaOut: CPointer<CPointer<Int64>> = CPointer<CPointer<Int64>>()
    private var sentPtr: CPointer<Int64> = CPointer<Int64>()
    private let sendMutex = Mutex()
    private let ioMutex = Mutex()
    private let stateMutex = Mutex()
    private var closedFlag: Bool = false
    private var cleanedFlag: Bool = false
    private var errorFlag: Bool = false
    private var errorText: String = ""
    private var closeSent: Bool = false
    private var pending: ArrayList<Byte> = ArrayList<Byte>()
    private var pendingBinary: Bool = false

    public init(url: String, headers: Dict, timeoutMs: Int64) {
        this.initConnection(url, headers, timeoutMs, None, true)
    }

    public init(url: String, headers: Dict, timeoutMs: Int64, proxy: ?String, validateServerSsl: Bool) {
        this.initConnection(url, headers, timeoutMs, proxy, validateServerSsl)
    }

    private func initConnection(url: String, headers: Dict, timeoutMs: Int64, proxy: ?String, validateServerSsl: Bool): Unit {
        assertWsUrl(url)
        wsEnsureGlobalInit()
        this.url = url
        let h = unsafe { curl_easy_init() }
        if (h.isNull()) {
            throw NetworkError("ws: curl_easy_init failed")
        }
        this.handle = h
        this.rbuf = unsafe { LibC.malloc<Byte>(count: WS_RECV_CHUNK) }
        this.nreadPtr = unsafe { LibC.malloc<Int64>(count: 1) }
        this.metaOut = unsafe { LibC.malloc<CPointer<Int64>>(count: 1) }
        this.sentPtr = unsafe { LibC.malloc<Int64>(count: 1) }
        let keep = ArrayList<CString>()
        var slist = CPointer<Unit>()
        var succeeded = false
        try {
            let urlC = unsafe { LibC.mallocCString(url) }
            keep.add(urlC)
            unsafe {
                curl_easy_setopt(h, WS_OPT_URL, urlC)
                curl_easy_setopt(h, WS_OPT_CONNECT_ONLY, Int64(2))
                curl_easy_setopt(h, WS_OPT_NOSIGNAL, Int64(1))
            }
            // Only the handshake is bounded: the connect-only socket afterwards is driven by
            // non-blocking curl_ws_recv with the client's own keep-alive timeout. A zero timeout
            // leaves libcurl's default (disabled user timeout).
            if (timeoutMs > 0) {
                unsafe {
                    curl_easy_setopt(h, WS_OPT_CONNECTTIMEOUT_MS, timeoutMs)
                }
            }
            if (let Some(proxyUrl) <- proxy) {
                if (proxyUrl.size > 0) {
                    let proxyC = unsafe { LibC.mallocCString(proxyUrl) }
                    keep.add(proxyC)
                    unsafe {
                        curl_easy_setopt(h, WS_OPT_PROXY, proxyC)
                    }
                }
            }
            if (!validateServerSsl) {
                unsafe {
                    curl_easy_setopt(h, WS_OPT_SSL_VERIFYPEER, Int64(0))
                    curl_easy_setopt(h, WS_OPT_SSL_VERIFYHOST, Int64(0))
                }
            }
            if (headers.size > 0) {
                for (name in headers.keys()) {
                    let line = "${name}: ${AnyToStr(headers.jsGet(name))}"
                    let lineC = unsafe { LibC.mallocCString(line) }
                    keep.add(lineC)
                    slist = unsafe { curl_slist_append(slist, lineC) }
                }
                unsafe { curl_easy_setopt(h, WS_OPT_HTTPHEADER, slist) }
            }
            let rc = unsafe { curl_easy_perform(h) }
            if (rc != 0) {
                this.markError("ws: handshake failed (curl code ${rc}) for ${url}")
                if (rc == WS_CURLE_OPERATION_TIMEDOUT) {
                    throw RequestTimeout("Connection to ${url} failed due to a connection timeout")
                }
                throw NetworkError("ws: handshake failed (curl code ${rc}) for ${url}")
            }
            succeeded = true
        } finally {
            for (c in keep) {
                unsafe { LibC.free(c) }
            }
            if (!slist.isNull()) {
                unsafe { curl_slist_free_all(slist) }
            }
            if (!succeeded) {
                this.cleanup()
            }
        }
    }

    public func isClosed(): Bool {
        synchronized(this.stateMutex) {
            this.closedFlag || this.cleanedFlag
        }
    }

    public func hasError(): Bool {
        synchronized(this.stateMutex) {
            this.errorFlag
        }
    }

    public func errorMessage(): String {
        synchronized(this.stateMutex) {
            this.errorText
        }
    }

    public func markError(msg: String): Unit {
        synchronized(this.stateMutex) {
            this.errorFlag = true
            this.errorText = msg
            this.closedFlag = true
        }
    }

    public func markClosed(): Unit {
        synchronized(this.stateMutex) {
            this.closedFlag = true
        }
    }

    /** User/keepalive close: stop the receive loop and send a best-effort WS CLOSE frame. */
    public func close(): Unit {
        synchronized(this.stateMutex) {
            this.closedFlag = true
        }
        this.sendCloseBestEffort()
    }

    private func sendCloseBestEffort(): Unit {
        synchronized(this.sendMutex) {
            var shouldSend = false
            synchronized(this.stateMutex) {
                if (!this.cleanedFlag && !this.closeSent && !this.handle.isNull()) {
                    this.closeSent = true
                    shouldSend = true
                }
            }
            if (shouldSend) {
                synchronized(this.ioMutex) {
                    if (!this.handle.isNull()) {
                        var rc: Int64 = 0
                        unsafe {
                            this.sentPtr.write(0)
                            rc = curl_ws_send(this.handle, CPointer<Unit>(), Int64(0), this.sentPtr, Int64(0), WS_FLAG_CLOSE)
                        }
                        let ignored = rc
                    }
                }
            }
        }
    }

    public func cleanup(): Unit {
        var doCleanup = false
        synchronized(this.stateMutex) {
            if (!this.cleanedFlag) {
                this.cleanedFlag = true
                this.closedFlag = true
                doCleanup = true
            }
        }
        if (!doCleanup) { return }
        synchronized(this.sendMutex) {
            synchronized(this.ioMutex) {
                if (!this.handle.isNull()) {
                    unsafe { curl_easy_cleanup(this.handle) }
                    this.handle = CPointer<Unit>()
                }
                if (!this.rbuf.isNull()) {
                    unsafe { LibC.free(this.rbuf) }
                    this.rbuf = CPointer<Byte>()
                }
                if (!this.nreadPtr.isNull()) {
                    unsafe { LibC.free(this.nreadPtr) }
                    this.nreadPtr = CPointer<Int64>()
                }
                if (!this.metaOut.isNull()) {
                    unsafe { LibC.free(this.metaOut) }
                    this.metaOut = CPointer<CPointer<Int64>>()
                }
                if (!this.sentPtr.isNull()) {
                    unsafe { LibC.free(this.sentPtr) }
                    this.sentPtr = CPointer<Int64>()
                }
            }
        }
    }

    public func sendText(text: String): Unit {
        this.sendRaw(text.toArray(), WS_FLAG_TEXT)
    }

    /** Send a protocol-level PING frame (used when the exchange has no application ping). */
    public func sendPing(): Unit {
        this.sendRaw(Array<Byte>(0, repeat: 0), WS_FLAG_PING)
    }

    func sendRaw(bytes: Array<Byte>, flags: Int64): Unit {
        synchronized(this.sendMutex) {
            if (this.isClosed()) {
                throw NetworkError("ws: connection is closed")
            }
            let size = bytes.size
            var buf = CPointer<Byte>()
            if (size > 0) {
                buf = unsafe { LibC.malloc<Byte>(count: size) }
                for (i in 0..size) {
                    unsafe { (buf + i).write(bytes[i]) }
                }
            }
            try {
                var total: Int64 = 0
                var guard: Int64 = 0
                while (true) {
                    guard += 1
                    if (guard > 100000) {
                        throw NetworkError("ws: send timed out")
                    }
                    var rc: Int64 = 0
                    var sent: Int64 = 0
                    synchronized(this.ioMutex) {
                        if (this.cleanedFlag || this.handle.isNull()) {
                            throw NetworkError("ws: connection is closed")
                        }
                        unsafe { this.sentPtr.write(0) }
                        let fl = if (total == 0) { flags } else { flags | WS_FLAG_OFFSET }
                        let ptr = if (size > 0) { unsafe { CPointer<Unit>(buf + total) } } else { CPointer<Unit>() }
                        rc = unsafe { curl_ws_send(this.handle, ptr, size - total, this.sentPtr, Int64(0), fl) }
                        sent = unsafe { this.sentPtr.read() }
                    }
                    if (rc == WS_CURLE_AGAIN) {
                        sleep(Duration.millisecond)
                        continue
                    }
                    if (rc != 0) {
                        this.markError("ws: send failed (curl code ${rc})")
                        throw NetworkError("ws: send failed (curl code ${rc})")
                    }
                    if (size == 0) {
                        break
                    }
                    if (sent <= 0) {
                        break
                    }
                    total += sent
                    if (total >= size) {
                        break
                    }
                }
            } finally {
                if (!buf.isNull()) {
                    unsafe { LibC.free(buf) }
                }
            }
        }
    }

    /**
     * Reads one complete message. Returns None on poll timeout, close or transport error; the
     * caller checks `isClosed()` / `hasError()` to tell them apart. Partial fragments stay in
     * member buffers across calls so a poll timeout never truncates a slow message.
     */
    public func recvFrame(timeoutMs: Int64): ?WsFrame {
        let started = Now()
        while (true) {
            if (this.isClosed()) {
                return None
            }
            var unavailable = false
            var rc: Int64 = 0
            var flags: Int64 = 0
            var bytesLeft: Int64 = 0
            var chunk = ArrayList<Byte>()
            synchronized(this.ioMutex) {
                if (this.cleanedFlag || this.handle.isNull()) {
                    unavailable = true
                } else {
                    unsafe {
                        this.nreadPtr.write(0)
                        this.metaOut.write(CPointer<Int64>())
                    }
                    rc = unsafe { curl_ws_recv(this.handle, CPointer<Unit>(this.rbuf), WS_RECV_CHUNK, this.nreadPtr, this.metaOut) }
                    if (rc == 0) {
                        let n = unsafe { this.nreadPtr.read() }
                        let fp = unsafe { this.metaOut.read() }
                        if (!fp.isNull()) {
                            let ip = CPointer<Int32>(fp)
                            flags = Int64(unsafe { (ip + 1).read() })
                            let lp = CPointer<Int64>(fp)
                            bytesLeft = unsafe { (lp + 2).read() }
                        }
                        for (i in 0..n) {
                            chunk.add(unsafe { (this.rbuf + i).read() })
                        }
                    }
                }
            }
            if (unavailable) {
                return None
            }
            if (rc == WS_CURLE_AGAIN) {
                if (Now() - started > timeoutMs) {
                    return None
                }
                sleep(Duration.millisecond)
                continue
            }
            if (rc != 0) {
                this.markError("ws: recv failed (curl code ${rc})")
                return None
            }
            if ((flags & WS_FLAG_PONG) != 0) {
                // Protocol PONG: liveness only, its payload must never reach the message handlers.
                if (let Some(cl) <- this.pongClient) {
                    cl.onPong()
                }
                continue
            }
            if ((flags & WS_FLAG_PING) != 0) {
                // Echo PONG; a control frame interleaved into a fragmented message must not
                // disturb the pending payload.
                try {
                    this.sendRaw(chunk.toArray(), WS_FLAG_PONG)
                } catch (e: Exception) {
                    this.markError("ws: pong send failed: ${e.message}")
                    return None
                }
                continue
            }
            if ((flags & WS_FLAG_CLOSE) != 0) {
                this.sendCloseBestEffort()
                this.markClosed()
                return None
            }
            if ((flags & WS_FLAG_BINARY) != 0) { this.pendingBinary = true }
            if ((flags & WS_FLAG_TEXT) != 0) { this.pendingBinary = false }
            for (b in chunk) {
                this.pending.add(b)
            }
            if (bytesLeft > 0) {
                continue
            }
            if ((flags & WS_FLAG_CONT) != 0) {
                continue
            }
            if (this.pending.size == 0) {
                continue
            }
            let bytes = this.pending.toArray()
            let binaryFrame = this.pendingBinary
            this.pending.clear()
            this.pendingBinary = false
            if (binaryFrame) {
                return Some(WsFrame(true, "", bytes))
            }
            var text = ""
            try {
                text = String.fromUtf8(bytes)
            } catch (e: Exception) {
                // A text frame carrying raw bytes: hand the payload to handleBinaryMessage.
                return Some(WsFrame(true, "", bytes))
            }
            return Some(WsFrame(false, text, Array<Byte>(0, repeat: 0)))
        }
        None
    }

    /** Text-only helper kept for callers that never receive binary frames. */
    public func recvMessage(timeoutMs: Int64): ?String {
        let frame = this.recvFrame(timeoutMs)
        if (let Some(f) <- frame) {
            if (f.binary) {
                return None
            }
            return Some(f.text)
        }
        None
    }
}

// ---------------------------------------------------------------------------
// UTF-8 lenient decode + gzip / raw-deflate inflation (pure Cangjie)
// ---------------------------------------------------------------------------

/** TextDecoder-compatible UTF-8 decode: invalid sequences become U+FFFD instead of throwing. */
public func WsDecodeUtf8(bytes: Array<Byte>): String {
    try {
        return String.fromUtf8(bytes)
    } catch (_: Exception) {
    }
    let out = StringBuilder()
    var i: Int64 = 0
    let n = bytes.size
    while (i < n) {
        let b0 = Int64(UInt64(bytes[i]))
        if (b0 < 0x80) {
            out.append(Rune(UInt32(b0)))
            i += 1
            continue
        }
        var need: Int64 = 0
        var cp: Int64 = 0
        var minCp: Int64 = 0
        if (b0 >= 0xC2 && b0 <= 0xDF) {
            need = 1
            cp = b0 & 0x1F
            minCp = 0x80
        } else if (b0 >= 0xE0 && b0 <= 0xEF) {
            need = 2
            cp = b0 & 0x0F
            minCp = 0x800
        } else if (b0 >= 0xF0 && b0 <= 0xF4) {
            need = 3
            cp = b0 & 0x07
            minCp = 0x10000
        } else {
            out.append(Rune(UInt32(0xFFFD)))
            i += 1
            continue
        }
        if (i + need >= n) {
            out.append(Rune(UInt32(0xFFFD)))
            i += 1
            continue
        }
        var ok = true
        for (k in 1..need + 1) {
            let b = Int64(UInt64(bytes[i + k]))
            if ((b & 0xC0) != 0x80) {
                ok = false
                break
            }
            cp = (cp << 6) | (b & 0x3F)
        }
        if (!ok || cp < minCp || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) {
            out.append(Rune(UInt32(0xFFFD)))
            i += 1
            continue
        }
        out.append(Rune(UInt32(cp)))
        i += need + 1
    }
    out.toString()
}

class WsBitReader {
    let data: Array<Byte>
    var pos: Int64 = 0
    var bitBuf: Int64 = 0
    var bitCount: Int64 = 0

    init(data: Array<Byte>) {
        this.data = data
    }

    func readBits(n: Int64): Int64 {
        if (n <= 0) { return 0 }
        while (this.bitCount < n) {
            if (this.pos >= this.data.size) {
                throw Exception("ws: truncated deflate stream")
            }
            let b = Int64(UInt64(this.data[this.pos]))
            this.pos += 1
            this.bitBuf = this.bitBuf | (b << this.bitCount)
            this.bitCount += 8
        }
        let mask = (Int64(1) << n) - 1
        let value = this.bitBuf & mask
        this.bitBuf = this.bitBuf >> n
        this.bitCount -= n
        value
    }

    /** Discard the remaining bits of the current byte (stored-block alignment). */
    func alignByte(): Unit {
        this.bitBuf = 0
        this.bitCount = 0
    }
}

class WsHuffman {
    let maxBits: Int64
    let counts: Array<Int64>
    let symbols: Array<Int64>

    init(lengths: Array<Int64>, maxBits: Int64) {
        this.maxBits = maxBits
        let counts = Array<Int64>(maxBits + 1, repeat: 0)
        var total: Int64 = 0
        for (i in 0..lengths.size) {
            let l = lengths[i]
            if (l < 0 || l > maxBits) {
                throw Exception("ws: invalid deflate code length")
            }
            if (l > 0) {
                counts[l] += 1
                total += 1
            }
        }
        let offsets = Array<Int64>(maxBits + 1, repeat: 0)
        var running: Int64 = 0
        for (len in 1..maxBits + 1) {
            offsets[len] = running
            running += counts[len]
        }
        let symbols = Array<Int64>(total, repeat: 0)
        for (sym in 0..lengths.size) {
            let l = lengths[sym]
            if (l > 0) {
                symbols[offsets[l]] = sym
                offsets[l] += 1
            }
        }
        this.counts = counts
        this.symbols = symbols
    }

    /** puff-style canonical Huffman decode (LSB-first bit stream). */
    func decode(r: WsBitReader): Int64 {
        var code: Int64 = 0
        var first: Int64 = 0
        var index: Int64 = 0
        for (len in 1..this.maxBits + 1) {
            code = code | r.readBits(1)
            let count = this.counts[len]
            if (code - count < first) {
                let pos = index + (code - first)
                if (pos < 0 || pos >= this.symbols.size) {
                    throw Exception("ws: invalid deflate huffman code")
                }
                return this.symbols[pos]
            }
            index += count
            first += count
            first = first << 1
            code = code << 1
        }
        throw Exception("ws: invalid deflate huffman code")
    }
}

func wsInflateBlock(r: WsBitReader, lit: WsHuffman, dist: WsHuffman, out: ArrayList<Byte>): Unit {
    let lenBase: Array<Int64> = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31,
        35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
    let lenExtra: Array<Int64> = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2,
        3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
    let distBase: Array<Int64> = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193,
        257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577]
    let distExtra: Array<Int64> = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6,
        7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
    while (true) {
        let sym = lit.decode(r)
        if (sym < 256) {
            out.add(UInt8(sym))
        } else if (sym == 256) {
            return
        } else if (sym <= 285) {
            let li = sym - 257
            let length = lenBase[li] + r.readBits(lenExtra[li])
            let dsym = dist.decode(r)
            if (dsym < 0 || dsym >= 30) {
                throw Exception("ws: invalid deflate distance code")
            }
            let distance = distBase[dsym] + r.readBits(distExtra[dsym])
            if (distance <= 0 || distance > out.size) {
                throw Exception("ws: invalid deflate distance")
            }
            for (i in 0..length) {
                let b = out[out.size - distance]
                out.add(b)
            }
        } else {
            throw Exception("ws: invalid deflate literal/length code")
        }
    }
}

func wsInflateBytes(data: Array<Byte>): Array<Byte> {
    let r = WsBitReader(data)
    let out = ArrayList<Byte>()
    var finalBlock = false
    while (!finalBlock) {
        finalBlock = r.readBits(1) == 1
        let blockType = r.readBits(2)
        if (blockType == 0) {
            r.alignByte()
            let len = r.readBits(16)
            let nlen = r.readBits(16)
            if (((len ^ nlen) & 0xFFFF) != 0xFFFF) {
                throw Exception("ws: invalid deflate stored block length")
            }
            for (i in 0..len) {
                out.add(UInt8(r.readBits(8)))
            }
        } else if (blockType == 1) {
            let litLens = ArrayList<Int64>()
            for (i in 0..144) { litLens.add(8) }
            for (i in 0..112) { litLens.add(9) }
            for (i in 0..24) { litLens.add(7) }
            for (i in 0..8) { litLens.add(8) }
            let distLens = ArrayList<Int64>()
            for (i in 0..30) { distLens.add(5) }
            let lit = WsHuffman(litLens.toArray(), 15)
            let dist = WsHuffman(distLens.toArray(), 15)
            wsInflateBlock(r, lit, dist, out)
        } else if (blockType == 2) {
            let hlit = r.readBits(5) + 257
            let hdist = r.readBits(5) + 1
            let hclen = r.readBits(4) + 4
            if (hlit > 286 || hdist > 30) {
                throw Exception("ws: invalid deflate dynamic header")
            }
            let clOrder: Array<Int64> = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
            let clLens = Array<Int64>(19, repeat: 0)
            for (i in 0..hclen) {
                clLens[clOrder[i]] = r.readBits(3)
            }
            let clHuff = WsHuffman(clLens, 7)
            let totalLens = hlit + hdist
            let lens = Array<Int64>(totalLens, repeat: 0)
            var idx: Int64 = 0
            while (idx < totalLens) {
                let sym = clHuff.decode(r)
                if (sym <= 15) {
                    lens[idx] = sym
                    idx += 1
                } else if (sym == 16) {
                    if (idx == 0) {
                        throw Exception("ws: invalid deflate length repeat")
                    }
                    let prev = lens[idx - 1]
                    let rep = 3 + r.readBits(2)
                    if (idx + rep > totalLens) {
                        throw Exception("ws: deflate code length overflow")
                    }
                    for (j in 0..rep) {
                        lens[idx] = prev
                        idx += 1
                    }
                } else if (sym == 17) {
                    let rep = 3 + r.readBits(3)
                    if (idx + rep > totalLens) {
                        throw Exception("ws: deflate code length overflow")
                    }
                    for (j in 0..rep) {
                        lens[idx] = 0
                        idx += 1
                    }
                } else if (sym == 18) {
                    let rep = 11 + r.readBits(7)
                    if (idx + rep > totalLens) {
                        throw Exception("ws: deflate code length overflow")
                    }
                    for (j in 0..rep) {
                        lens[idx] = 0
                        idx += 1
                    }
                } else {
                    throw Exception("ws: invalid deflate code length symbol")
                }
            }
            let litLens = lens[0..hlit]
            let distLens = lens[hlit..totalLens]
            let lit = WsHuffman(litLens, 15)
            let dist = WsHuffman(distLens, 15)
            wsInflateBlock(r, lit, dist, out)
        } else {
            throw Exception("ws: invalid deflate block type")
        }
    }
    out.toArray()
}

func wsCrc32(data: Array<Byte>): Int64 {
    var crc: Int64 = 0xFFFFFFFF
    for (b in data) {
        crc = crc ^ Int64(UInt64(b))
        for (i in 0..8) {
            if ((crc & 1) != 0) {
                crc = (crc >> 1) ^ 0xEDB88320
            } else {
                crc = crc >> 1
            }
        }
    }
    crc = crc ^ 0xFFFFFFFF
    crc & 0xFFFFFFFF
}

/** Decode a gzip stream (used when options.ws.gunzip is enabled, e.g. bingx/htx). */
public func WsGunzip(data: Array<Byte>): Array<Byte> {
    if (data.size < 18) {
        throw Exception("ws: invalid gzip frame: too short")
    }
    if (Int64(UInt64(data[0])) != 0x1F || Int64(UInt64(data[1])) != 0x8B) {
        throw Exception("ws: invalid gzip magic")
    }
    if (Int64(UInt64(data[2])) != 8) {
        throw Exception("ws: unsupported gzip compression method")
    }
    let flags = Int64(UInt64(data[3]))
    if ((flags & 0xE0) != 0) {
        throw Exception("ws: invalid gzip header flags")
    }
    var pos: Int64 = 10
    let end = data.size - 8
    if (pos > end) {
        throw Exception("ws: truncated gzip header")
    }
    if ((flags & 4) != 0) {
        if (pos + 2 > end) {
            throw Exception("ws: truncated gzip extra field")
        }
        let xlen = Int64(UInt64(data[pos])) | (Int64(UInt64(data[pos + 1])) << 8)
        pos += 2 + xlen
        if (pos > end) {
            throw Exception("ws: truncated gzip extra field")
        }
    }
    if ((flags & 8) != 0) {
        while (pos < end && Int64(UInt64(data[pos])) != 0) {
            pos += 1
        }
        if (pos >= end) {
            throw Exception("ws: unterminated gzip file name")
        }
        pos += 1
    }
    if ((flags & 16) != 0) {
        while (pos < end && Int64(UInt64(data[pos])) != 0) {
            pos += 1
        }
        if (pos >= end) {
            throw Exception("ws: unterminated gzip comment")
        }
        pos += 1
    }
    if ((flags & 2) != 0) {
        if (pos + 2 > end) {
            throw Exception("ws: truncated gzip header crc")
        }
        pos += 2
    }
    if (pos > end) {
        throw Exception("ws: truncated gzip stream")
    }
    let payload = data[pos..end]
    let out = wsInflateBytes(payload)
    let storedCrc = Int64(UInt64(data[end])) | (Int64(UInt64(data[end + 1])) << 8) |
        (Int64(UInt64(data[end + 2])) << 16) | (Int64(UInt64(data[end + 3])) << 24)
    if (storedCrc != wsCrc32(out)) {
        throw Exception("ws: gzip crc mismatch")
    }
    let storedSize = Int64(UInt64(data[end + 4])) | (Int64(UInt64(data[end + 5])) << 8) |
        (Int64(UInt64(data[end + 6])) << 16) | (Int64(UInt64(data[end + 7])) << 24)
    let computedSize = Int64(UInt64(out.size) & 0xFFFFFFFFu64)
    if (storedSize != computedSize) {
        throw Exception("ws: gzip size mismatch")
    }
    out
}

/** Decode a raw DEFLATE stream (options.ws.inflate, TS inflateRawSync semantics). */
public func WsInflateRaw(data: Array<Byte>): Array<Byte> {
    wsInflateBytes(data)
}