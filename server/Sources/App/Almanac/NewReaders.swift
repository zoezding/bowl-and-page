import Foundation
import Synchronization

/// Counts how many people got a record today from each internet address, so nobody can keep filling the
/// database. It is only in memory and never in the log. The next day it is gone, or when the server restarts.
final class NewReaders: Sendable {
    private let perAddress: Int
    private let today = Mutex((day: "", counts: [String: Int]()))

    init(perAddress: Int = 20) {
        self.perAddress = perAddress
    }

    /// Counts one more. False when this address has had all of today's. Without an address, as on our own
    /// computer, everyone counts together.
    func letIn(from address: String?, at now: Date = .now) -> Bool {
        let network = network(of: address ?? "")
        forgetYesterday(at: now)
        return today.withLock { today in
            guard today.counts[network, default: 0] < perAddress else { return false }
            today.counts[network, default: 0] += 1
            return true
        }
    }

    /// A day ends at midnight in UTC.
    func forgetYesterday(at now: Date = .now) {
        let day = day(of: now, in: .gmt)
        today.withLock { today in
            if today.day != day { today = (day, [:]) }
        }
    }
}

/// Whoever has an IPv6 address has billions of them, and they all begin with the same 64 bits. So only
/// those count.
private func network(of address: String) -> String {
    var bytes = in6_addr()
    guard inet_pton(AF_INET6, address, &bytes) == 1 else { return address }
    return withUnsafeBytes(of: bytes) { "\(Array($0.prefix(8)))" }
}
