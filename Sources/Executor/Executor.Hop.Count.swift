public import Cardinal
public import Synchronization

extension Executor.Hop {

    /// The hops onto one executor: how many jobs its `enqueue` was given.
    ///
    /// An executor owns its count and calls ``record()`` once for each job it is given. A test reads the count with
    /// ``capture()`` before and after the work it measures, so it observes only the executor it made, never the rest
    /// of the process.
    ///
    /// For an executor that owns a thread, a hop is a hand-over between threads. A default actor put on a counting
    /// executor for a test counts entries into the actor: in production a hop to it from a background task switches
    /// in place on the same thread. A hop the optimizer merges is not made, so a count of expected hops is a ceiling,
    /// measured in a release build.
    public struct Count: ~Copyable, Sendable {

        @usableFromInline
        internal let _atomic: Atomic<UInt>

        @inlinable
        public init() {
            self._atomic = .init(0)
        }
    }
}

extension Executor.Hop.Count {

    /// Counts one job given to the executor.
    @inlinable
    public func record() {
        _atomic.add(1, ordering: .relaxed)
    }

    /// The hops recorded so far.
    @inlinable
    public func capture() -> Cardinal {
        Cardinal(_atomic.load(ordering: .relaxed))
    }

    /// The hops recorded since `earlier`, a value ``capture()`` returned.
    @inlinable
    public func since(_ earlier: Cardinal) -> Cardinal {
        capture().subtract.saturating(earlier)
    }
}
