// PLEASE DO NOT EDIT: hand-written Cangjie support for the transpiled official base tests.
//
// The official `ts/src/test/base/test.*.ts` files call Node's `assert(condition, message)` and the
// shared helper object `testSharedMethods` (assertDeepEqual / exchangeProp). This file provides
// those two entry points for the generated base test modules, compiled only by the base-test
// runner (not into the exchange static libraries).

package ccxt

public class AssertionError <: Exception {
    public init(message: String) {
        super(message)
    }
}

/** Node assert(condition, message) equivalent: throws on a falsy condition (NULL = no message). */
public func assert(condition: Bool, message: Any): Unit {
    if (!condition) {
        let text: String = if (let Some(s) <- (message as String)) {
            s
        } else if (IsNull(message)) {
            "assertion failed"
        } else {
            "assertion failed: " + AnyToStr(message)
        }
        throw AssertionError(text)
    }
}

public func assert(condition: Bool): Unit {
    if (!condition) {
        throw AssertionError("assertion failed")
    }
}

/** The `testSharedMethods` object the base tests import from test.sharedMethods.ts. */
public class testSharedMethods {
    /** deepEqual via jsonStringifyWithNull, exactly like ts/src/test/Exchange/base/test.sharedMethods.ts. */
    public static func assertDeepEqual(exchange: Exchange, skippedProperties: Any, method: String, a: Any, b: Any): Unit {
        let left = exchange.jsonStringifyWithNull(a)
        let right = exchange.jsonStringifyWithNull(b)
        if (left != right) {
            throw AssertionError("two dicts do not match: " + left + " != " + right + " <<< " + exchange.id + " " + method + " >>> ")
        }
    }

    /** exchangeProp: reads an Exchange property by name with a fallback (TS getProperty). */
    public static func exchangeProp(exchange: Exchange, key: String, defaultValue: Any): Any {
        exchange.getProperty(exchange, key, defaultValue)
    }

    public static func exchangeProp(exchange: Exchange, key: String): Any {
        exchange.getProperty(exchange, key, NULL)
    }
}