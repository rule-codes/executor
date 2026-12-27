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
        internal var _waiting: InlineArray<5, Int>

        @usableFromInline
        internal var _served: InlineArray<5, Int>

        @usableFromInline
        internal let _fairness: Int

        @inlinable
        public init(fairness: Index<UnownedJob>.Count = Index<UnownedJob>.Count(UInt(16))) {
            let fairness = Int(bitPattern: fairness)
            precondition(fairness > 0)
            self._storage = Heap<UnownedJob>.Bucket(keys: 5)
            self._waiting = InlineArray(repeating: 0)
            self._served = InlineArray(repeating: 0)
            self._fairness = fairness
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
        _waiting[Int(band.rawValue)] += 1
    }

    @inlinable
    public mutating func pop() -> UnownedJob? {
        guard var band = _highest(below: 5) else { return nil }
        while true {
            guard let lower = _highest(below: band) else {
                _served[band] = 0
                break
            }
            if _served[band] < _fairness {
                _served[band] += 1
                break
            }
            _served[band] = 0
            band = lower
        }
        var higher = band + 1
        while higher < 5 {
            _served[higher] = 0
            higher += 1
        }
        _waiting[band] -= 1
        return _storage.pop(key: Ordinal(UInt(band)))
    }

    @inlinable
    internal func _highest(below band: Int) -> Int? {
        var candidate = band - 1
        while candidate >= 0 {
            if _waiting[candidate] > 0 { return candidate }
            candidate -= 1
        }
        return nil
    }
}
