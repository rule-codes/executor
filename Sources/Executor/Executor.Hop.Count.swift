public import Cardinal
public import Synchronization

extension Executor.Hop {

    @frozen public struct Count: ~Copyable, Sendable {

        @usableFromInline
        internal let _atomic: Atomic<UInt>

        @inlinable
        public init() {
            self._atomic = .init(0)
        }
    }
}

extension Executor.Hop.Count {

    @inlinable
    public func record() {
        _atomic.wrappingAdd(1, ordering: .relaxed)
    }

    @inlinable
    public func capture() -> Cardinal {
        Cardinal(_atomic.load(ordering: .relaxed))
    }

    @inlinable
    public func since(_ earlier: Cardinal) -> Cardinal {
        capture().subtract.saturating(earlier)
    }
}
