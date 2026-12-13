public import _Concurrency

extension Executor.Job {

    @frozen public enum Band: UInt8, Sendable, CaseIterable {
        case background
        case utility
        case `default`
        case initiated
        case interactive
    }
}

extension Executor.Job.Band {

    @inlinable
    public init(_ priority: JobPriority) {
        switch priority.rawValue {
        case 0: self = .default
        case 0x21...: self = .interactive
        case 0x19...: self = .initiated
        case 0x15...: self = .default
        case 0x11...: self = .utility
        default: self = .background
        }
    }
}

extension Executor.Job.Band: Swift.Comparable {

    @inlinable
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
