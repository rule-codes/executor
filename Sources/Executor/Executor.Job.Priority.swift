public import Heap_Bucket
public import Index
public import Ordinal
public import _Concurrency

extension Executor.Job {

    // UNFROZEN: a run queue; a steal of half a band may add state
    public struct Priority: ~Copyable {
        @usableFromInline
        internal var _storage: Heap<UnownedJob>.Bucket

        @usableFromInline
        internal var _waiting: InlineArray<5, UInt>

        @usableFromInline
        internal var _served: InlineArray<5, UInt>

        @usableFromInline
        internal let _fairness: UInt

        @inlinable
        internal init(_fairness: UInt) {
            self._storage = Heap<UnownedJob>.Bucket(keys: 5)
            self._waiting = InlineArray(repeating: 0)
            self._served = InlineArray(repeating: 0)
            self._fairness = _fairness
        }

        @inlinable
        public init() {
            self.init(_fairness: 16)
        }

        @inlinable
        public init?(fairness: Index<UnownedJob>.Count) {
            guard fairness > .zero else { return nil }
            self.init(_fairness: fairness.cardinal.rawValue)
        }
    }
}

extension Executor.Job.Priority: Sendable {}

extension Executor.Job.Priority {

    @inlinable
    public var count: Index<UnownedJob>.Count { _storage.count }

    @inlinable
    public var isEmpty: Bool { _storage.isEmpty }

    @inlinable
    public mutating func push(_ job: UnownedJob) {
        push(job, band: Executor.Job.Band(job.priority))
    }

    @inlinable
    public mutating func push(_ job: UnownedJob, band: Executor.Job.Band) {
        let refused = _storage.push(job, key: Ordinal(UInt(band.rawValue)))
        precondition(refused == nil, "Each band has a key in the queue")
        _waiting[Int(band.rawValue)] &+= 1
    }

    @inlinable
    public mutating func pop() -> UnownedJob? {
        var band = 5
        while band > 0 {
            band -= 1
            let served = _served[band]
            if _waiting[band] > 0 {
                let isLowest = !_isWaiting(below: band)
                if isLowest || served < _fairness {
                    _served[band] = isLowest ? 0 : served &+ 1
                    _waiting[band] &-= 1
                    return _storage.pop(key: Ordinal(UInt(band)))
                }
            }
            _served[band] = 0
        }
        return nil
    }

    @inlinable
    internal func _isWaiting(below band: Int) -> Bool {
        var lower = band
        while lower > 0 {
            lower -= 1
            if _waiting[lower] > 0 { return true }
        }
        return false
    }
}
