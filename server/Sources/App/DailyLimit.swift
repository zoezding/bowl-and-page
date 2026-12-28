import Foundation
import Synchronization

/// How often something may happen each day, for each of many. It only counts in memory, so it starts over the next day,
/// and also when the server does. What it counts by never gets into the log. A day ends at midnight in UTC.
final class DailyLimit: Sendable {
    private let most: Int
    private let today = Mutex((day: "", counts: [String: Int]()))

    init(_ most: Int) {
        self.most = most
    }

    /// Counts once more. False when that was all for today.
    func allows(_ who: String, at now: Date = .now) -> Bool {
        forgetYesterday(at: now)
        return today.withLock { today in
            guard today.counts[who, default: 0] < most else { return false }
            today.counts[who, default: 0] += 1
            return true
        }
    }

    func forgetYesterday(at now: Date = .now) {
        let day = day(of: now, in: .gmt)
        today.withLock { today in
            if today.day != day { today = (day, [:]) }
        }
    }
}

/// How many people get something new of ours each day, such as a trial. So nobody can keep filling the database.
struct NewPeople: Sendable {
    private let perAddress: DailyLimit
    private let inAll: DailyLimit

    init(perAddress: Int, inAll: Int = .max) {
        self.perAddress = DailyLimit(perAddress)
        self.inAll = DailyLimit(inAll)
    }

    /// Counts one more. False when their internet address has had all of today's, or everyone together. Without an
    /// address, as on our own computer, everyone has the same.
    func letIn(from address: String?, at now: Date = .now) -> Bool {
        // In this order, or someone who keeps trying from one address uses up those of everyone.
        perAddress.allows(network(of: address ?? ""), at: now) && inAll.allows("everyone", at: now)
    }

    func forgetYesterday() {
        perAddress.forgetYesterday()
        inAll.forgetYesterday()
    }
}

/// Whoever has an IPv6 address has billions of them, and they all begin with the same 64 bits. So only
/// those count.
private func network(of address: String) -> String {
    var bytes = in6_addr()
    guard inet_pton(AF_INET6, address, &bytes) == 1 else { return address }
    return withUnsafeBytes(of: bytes) { "\(Array($0.prefix(8)))" }
}
