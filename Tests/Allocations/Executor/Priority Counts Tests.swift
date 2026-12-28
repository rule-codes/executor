#if (os(macOS) || os(Linux)) && !DEBUG
    import _Concurrency
    import Benchmark
    import Executor
    import Testing

    extension Allocations {
        static let band = Executor.Job.Band.initiated
        static let priority = JobPriority(rawValue: 0x19)

        static func job(_ tag: UInt) -> UnownedJob {
            unsafe unsafeBitCast(tag &+ 1, to: UnownedJob.self)
        }

        static func run() -> Executor.Job.Priority {
            var queue = Executor.Job.Priority()
            for band in Executor.Job.Band.allCases {
                for tag in UInt(0)..<16 { queue.push(Self.job(tag), band: band) }
            }
            while queue.pop() != nil {}
            for band in Executor.Job.Band.allCases {
                for tag in UInt(0)..<8 { queue.push(Self.job(tag), band: band) }
            }
            return queue
        }

        @Test
        func `Job.Band.init reads a priority without an allocation`() {
            Self.record("Executor.Job.Band.init(_:)", expected: 0) {
                Benchmark.consume(Executor.Job.Band(Self.priority))
            }
        }

        @Test
        func `Job.Priority.init makes the bucket queue it keeps`() {
            Self.record("Executor.Job.Priority.init()", expected: 2) {
                Benchmark.consume(Executor.Job.Priority())
            }
            Self.record("Executor.Job.Priority.init(fairness:)", expected: 2) {
                if let queue = Executor.Job.Priority(fairness: 1) { Benchmark.consume(queue) }
            }
        }

        @Test
        func `Job.Priority.push keeps nothing once the band's ring has grown`() {
            var queue = Self.run()
            Self.record("Executor.Job.Priority.push(_:band:)", expected: 0) {
                queue.push(Self.job(1), band: Self.band)
            }
            Benchmark.consume(queue.count)
        }

        @Test
        func `Job.Priority.pop keeps nothing`() {
            var queue = Self.run()
            Self.record("Executor.Job.Priority.pop()", expected: 0) {
                Benchmark.consume(queue.pop())
            }
        }

        @Test
        func `Job.Priority.count and isEmpty keep nothing`() {
            let queue = Self.run()
            Self.record("Executor.Job.Priority.count", expected: 0) {
                Benchmark.consume(queue.count)
            }
            Self.record("Executor.Job.Priority.isEmpty", expected: 0) {
                Benchmark.consume(queue.isEmpty)
            }
        }

        @Test
        func `Job.Priority.push reads the band from the job`() {
            var queue = Self.run()
            Self.record("Executor.Job.Priority.push(_:)", expected: 0) {
                queue.push(Self.fake)
                Benchmark.consume(queue.pop())
            }
        }
    }
#endif
