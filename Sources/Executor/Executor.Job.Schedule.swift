public import Clock
public import Heap
public import Index
public import Memory
public import _Concurrency

extension Executor.Job {

    // UNFROZEN: a timer queue; cancellation may add state
    public struct Schedule<Instant: Swift.Comparable & Sendable>: ~Copyable {
        @usableFromInline
        internal var _storage: Heap<Entry>

        @usableFromInline
        internal var _nextSequence: UInt64

        @usableFromInline
        internal var _wake: Instant?

        @inlinable
        public init() {
            self._storage = Heap()
            self._nextSequence = 0
            self._wake = nil
        }
    }
}

extension Executor.Job.Schedule {

    @inlinable
    public var count: Index<UnownedJob>.Count { _storage.count.retag(UnownedJob.self) }

    @inlinable
    public var isEmpty: Bool { _storage.isEmpty }

    @inlinable
    public var wake: Instant? { _wake }

    @inlinable
    public mutating func schedule<Domain>(
        _ job: UnownedJob,
        at deadline: Instant,
        tolerance: Swift.Duration = .zero
    ) where Instant == Clock.Instant<Domain> {
        let sequence = _nextSequence
        _nextSequence &+= 1
        let latest = Instant(offset: _latest(deadline.offset, tolerance: tolerance))
        _wake = _wake.map { min($0, latest) } ?? latest
        _storage.push(Entry(job: job, deadline: deadline, latest: latest, sequence: sequence))
    }

    @inlinable
    internal func _latest(_ deadline: Swift.Duration, tolerance: Swift.Duration) -> Swift.Duration {
        let (sum, isPastLast) = deadline.attoseconds.addingReportingOverflow(max(tolerance, .zero).attoseconds)
        return Swift.Duration(attoseconds: isPastLast ? .max : sum)
    }

    @inlinable
    public mutating func pop(now: Instant) -> UnownedJob? {
        guard let entry = _take(now: now) else { return nil }
        if entry.latest == _wake { _recomputeWake() }
        return entry.job
    }

    @inlinable
    public mutating func drain(now: Instant, _ body: (UnownedJob) -> Void) {
        var stale = false
        while let entry = _take(now: now) {
            if entry.latest == _wake { stale = true }
            body(entry.job)
        }
        if stale { _recomputeWake() }
    }

    @inlinable
    internal mutating func _take(now: Instant) -> Entry? {
        guard let deadline = _storage.peek({ $0.deadline }), deadline <= now else { return nil }
        return _storage.pop()
    }

    @inlinable
    internal mutating func _recomputeWake() {
        var wake: Instant?
        _storage.forEach { entry in
            wake = wake.map { min($0, entry.latest) } ?? entry.latest
        }
        _wake = wake
    }
}

extension Executor.Job.Schedule: Swift.Sendable where Instant: Swift.Sendable {}
