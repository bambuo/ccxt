// PLEASE DO NOT EDIT: hand-written Cangjie runtime for ccxt (this file is NOT generated).
//
// The ccxt error hierarchy, mirroring ts/src/base/errorHierarchy.ts. Class *names* travel as
// strings inside `describe()`'s `exceptions` dictionaries (a Cangjie class name is not a value);
// `ErrorFactoryOf` resolves them back to constructors for throwExactlyMatchedException.
// Constructors do not inherit in Cangjie: every subclass spells its `init` out.

package ccxt

public open class BaseError <: Exception {
    public let WrappedError: Any
    public init(message: String, wrappedError!: Any = NULL) {
        super(message)
        this.WrappedError = wrappedError
    }
}

public open class ExchangeError <: BaseError {
    public init(message: String) { super(message) }
}
public open class AuthenticationError <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class PermissionDenied <: AuthenticationError {
    public init(message: String) { super(message) }
}
public open class AccountNotEnabled <: AuthenticationError {
    public init(message: String) { super(message) }
}
public open class AccountSuspended <: AuthenticationError {
    public init(message: String) { super(message) }
}
public open class ArgumentsRequired <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class BadRequest <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class BadSymbol <: BadRequest {
    public init(message: String) { super(message) }
}
public open class OperationRejected <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class NoChange <: OperationRejected {
    public init(message: String) { super(message) }
}
public open class MarginModeAlreadySet <: OperationRejected {
    public init(message: String) { super(message) }
}
public open class MarketClosed <: OperationRejected {
    public init(message: String) { super(message) }
}
public open class ManualInteractionNeeded <: OperationRejected {
    public init(message: String) { super(message) }
}
public open class RestrictedLocation <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class InsufficientFunds <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class InvalidAddress <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class AddressPending <: InvalidAddress {
    public init(message: String) { super(message) }
}
public open class InvalidOrder <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class OrderNotFound <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class OrderNotCached <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class OrderImmediatelyFillable <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class OrderNotFillable <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class DuplicateOrderId <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class ContractUnavailable <: InvalidOrder {
    public init(message: String) { super(message) }
}
public open class NotSupported <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class InvalidProxySettings <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class ExchangeClosedByUser <: ExchangeError {
    public init(message: String) { super(message) }
}
public open class OperationFailed <: ExchangeError {
    public init(message: String) { super(message) }
}

public open class NetworkError <: BaseError {
    public init(message: String) { super(message) }
}
public open class DDoSProtection <: NetworkError {
    public init(message: String) { super(message) }
}
public open class RateLimitExceeded <: NetworkError {
    public init(message: String) { super(message) }
}
public open class ExchangeNotAvailable <: NetworkError {
    public init(message: String) { super(message) }
}
public open class OnMaintenance <: NetworkError {
    public init(message: String) { super(message) }
}
public open class InvalidNonce <: NetworkError {
    public init(message: String) { super(message) }
}
public open class ChecksumError <: NetworkError {
    public init(message: String) { super(message) }
}
public open class RequestTimeout <: NetworkError {
    public init(message: String) { super(message) }
}
public open class BadResponse <: NetworkError {
    public init(message: String) { super(message) }
}
public open class NullResponse <: BadResponse {
    public init(message: String) { super(message) }
}
public open class CancelPending <: NetworkError {
    public init(message: String) { super(message) }
}

// WebSocket-side (pro tier); kept here so the whole registry lives in one place.
public open class UnsubscribeError <: BaseError {
    public init(message: String) { super(message) }
}

/** Builds the error a class *name* refers to, mirroring `new ClassName(message)`. */
public func ErrorFactoryOf(name: String, message: String): Exception {
    match (name) {
        case "BaseError" => BaseError(message)
        case "ExchangeError" => ExchangeError(message)
        case "AuthenticationError" => AuthenticationError(message)
        case "PermissionDenied" => PermissionDenied(message)
        case "AccountNotEnabled" => AccountNotEnabled(message)
        case "AccountSuspended" => AccountSuspended(message)
        case "ArgumentsRequired" => ArgumentsRequired(message)
        case "BadRequest" => BadRequest(message)
        case "BadSymbol" => BadSymbol(message)
        case "OperationRejected" => OperationRejected(message)
        case "NoChange" => NoChange(message)
        case "MarginModeAlreadySet" => MarginModeAlreadySet(message)
        case "MarketClosed" => MarketClosed(message)
        case "ManualInteractionNeeded" => ManualInteractionNeeded(message)
        case "RestrictedLocation" => RestrictedLocation(message)
        case "InsufficientFunds" => InsufficientFunds(message)
        case "InvalidAddress" => InvalidAddress(message)
        case "AddressPending" => AddressPending(message)
        case "InvalidOrder" => InvalidOrder(message)
        case "OrderNotFound" => OrderNotFound(message)
        case "OrderNotCached" => OrderNotCached(message)
        case "OrderImmediatelyFillable" => OrderImmediatelyFillable(message)
        case "OrderNotFillable" => OrderNotFillable(message)
        case "DuplicateOrderId" => DuplicateOrderId(message)
        case "ContractUnavailable" => ContractUnavailable(message)
        case "NotSupported" => NotSupported(message)
        case "InvalidProxySettings" => InvalidProxySettings(message)
        case "ExchangeClosedByUser" => ExchangeClosedByUser(message)
        case "OperationFailed" => OperationFailed(message)
        case "NetworkError" => NetworkError(message)
        case "DDoSProtection" => DDoSProtection(message)
        case "RateLimitExceeded" => RateLimitExceeded(message)
        case "ExchangeNotAvailable" => ExchangeNotAvailable(message)
        case "OnMaintenance" => OnMaintenance(message)
        case "InvalidNonce" => InvalidNonce(message)
        case "ChecksumError" => ChecksumError(message)
        case "RequestTimeout" => RequestTimeout(message)
        case "BadResponse" => BadResponse(message)
        case "NullResponse" => NullResponse(message)
        case "CancelPending" => CancelPending(message)
        case "UnsubscribeError" => UnsubscribeError(message)
        case _ => ExchangeError(message)
    }
}
