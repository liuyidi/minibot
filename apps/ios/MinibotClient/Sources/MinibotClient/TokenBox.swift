import Foundation

/// Shared mutable token for SessionsAPI without capturing `self` in init.
final class TokenBox: @unchecked Sendable {
    private let lock = NSLock()
    private var _token: String = ""

    var token: String {
        get {
            lock.lock(); defer { lock.unlock() }
            return _token
        }
        set {
            lock.lock(); defer { lock.unlock() }
            _token = newValue
        }
    }
}
