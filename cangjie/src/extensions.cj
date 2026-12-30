// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// JS-semantics extensions on std types (`CANGJIE_RUNTIME.jsExtensions`). Visible inside the
// `ccxt` package only — which is exactly why generated exchanges share this one package.

package ccxt

import std.collection.*

extend String {
    /** JS `String.prototype.indexOf`: -1 when absent. */
    public func jsIndexOf(needle: String): Int64 {
        let hay = this.toArray()
        let nee = needle.toArray()
        if (nee.size == 0) { return 0 }
        if (nee.size > hay.size) { return -1 }
        var i = 0
        while (i <= hay.size - nee.size) {
            var j = 0
            while (j < nee.size && hay[i + j] == nee[j]) {
                j += 1
            }
            if (j == nee.size) { return i }
            i += 1
        }
        -1
    }

    /** JS `slice(start, end)`: negatives count from the end, out-of-range clamps. */
    public func jsSlice(start: Int64): String {
        this.jsSlice(start, Int64(this.size))
    }

    public func jsSlice(start: Int64, end: Int64): String {
        let n = Int64(this.size)
        var from = start
        if (from < 0) {
            from += n
            if (from < 0) { from = 0 }
        } else if (from > n) {
            from = n
        }
        var to = end
        if (to == Int64.Min) { to = n }
        if (to < 0) { to += n }
        if (to < from) { to = from }
        if (to > n) { to = n }
        if (from >= to) { return "" }
        this[from..to]
    }

    /** JS `split(sep)` with an empty separator splitting into characters. */
    public func jsSplit(sep: String): ArrayList<String> {
        let out = ArrayList<String>()
        if (sep == "") {
            for (r in this.runes()) {
                out.add(r.toString())
            }
            return out
        }
        var rest = this
        while (true) {
            let at = rest.jsIndexOf(sep)
            if (at < 0) { break }
            out.add(rest[0..at])
            rest = rest[at + sep.size..rest.size]
        }
        out.add(rest)
        out
    }

    public func charAt(i: Int64): String {
        if (i < 0 || i >= this.size) { return "" }
        this[i..i + 1]
    }

    /** JS `replace(search, replacement)` replaces the FIRST occurrence. */
    public func replaceFirst(from: String, to: String): String {
        let at = this.jsIndexOf(from)
        if (at < 0) { return this }
        this[0..at] + to + this[at + from.size..this.size]
    }

    /** JS `trim` over ASCII whitespace. */
    public func trim(): String {
        let bytes = this.toArray()
        var start = 0
        var end = bytes.size
        while (start < end && (bytes[start] == b' ' || bytes[start] == b'\t' || bytes[start] == b'\n' || bytes[start] == b'\r')) {
            start += 1
        }
        while (end > start && (bytes[end - 1] == b' ' || bytes[end - 1] == b'\t' || bytes[end - 1] == b'\n' || bytes[end - 1] == b'\r')) {
            end -= 1
        }
        if (start == 0 && end == bytes.size) { return this }
        this[start..end]
    }

    public func padStartWith(width: Int64, pad: String): String {
        var out = this
        while (out.size < width) {
            out = pad + out
        }
        out
    }

    public func padEndWith(width: Int64, pad: String): String {
        var out = this
        while (out.size < width) {
            out = out + pad
        }
        out
    }
}

extend<T> ArrayList<T> where T <: Any {
    /** JS indexOf over Eq semantics; -1 when absent. */
    public func jsIndexOf(item: T): Int64 {
        for (i in 0..this.size) {
            if (Eq(this[i], item)) { return i }
        }
        -1
    }

    /** JS slice(start, end) over a typed list. */
    public func jsSlice(start: Int64): ArrayList<T> {
        this.jsSlice(start, Int64(this.size))
    }

    public func jsSlice(start: Int64, end: Int64): ArrayList<T> {
        let n = Int64(this.size)
        var from = start
        if (from < 0) {
            from += n
            if (from < 0) { from = 0 }
        } else if (from > n) {
            from = n
        }
        var to = end
        if (to == Int64.Min) { to = n }
        if (to < 0) { to += n }
        if (to < from) { to = from }
        if (to > n) { to = n }
        let out = ArrayList<T>()
        var i = from
        while (i < to) {
            out.add(this[i])
            i += 1
        }
        out
    }

    /** JS join over a typed list: every element renders through JS String(). */
    public func jsJoin(sep: String): String {
        let parts = ArrayList<String>()
        for (e in this) {
            parts.add(AnyToStr(e))
        }
        joinStrings(parts, sep)
    }

    public func jsConcat(other: ArrayList<T>): ArrayList<T> {
        let out = ArrayList<T>(this)
        for (e in other) {
            out.add(e)
        }
        out
    }

    /** JS pop: removes and answers the last element, NULL when empty. */
    public func jsPop(): Any {
        if (this.size == 0) { return NULL }
        let last = this[this.size - 1]
        this.remove(at: this.size - 1)
        last
    }

    /** JS shift: removes and answers the first element, NULL when empty. */
    public func jsShift(): Any {
        if (this.size == 0) { return NULL }
        let first = this[0]
        this.remove(at: 0)
        first
    }
}

extend ArrayList<Any> {
    public func indexOfAny(item: Any): Int64 {
        this.jsIndexOf(item)
    }

    public func containsAny(item: Any): Bool {
        this.jsIndexOf(item) >= 0
    }

    public func joinAny(sep: String): String {
        this.jsJoin(sep)
    }

    public func jsGet(i: Int64): Any {
        if (i >= 0 && i < this.size) {
            return this[i]
        }
        NULL
    }
}

func joinStrings(parts: ArrayList<String>, sep: String): String {
    let out = StringBuilder()
    for (i in 0..parts.size) {
        if (i > 0) {
            out.append(sep)
        }
        out.append(parts[i])
    }
    out.toString()
}
