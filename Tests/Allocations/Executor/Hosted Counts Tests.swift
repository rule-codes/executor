#if (os(macOS) || os(Linux)) && !DEBUG
    import _Concurrency
    import Benchmark
    import Executor
    import Testing

    extension Allocations {
        // WHY: set once and never drained; the counted enqueues push into it and are never run.
        nonisolated(unsafe) static let hosted = Executor.Hosted {}

        // SAFETY: the counted suite is serialized; the job is allocated once, zeroed, and never freed or run.
        nonisolated(unsafe) static let fake: UnownedJob = {
            let job = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
            unsafe job.initializeMemory(as: UInt.self, repeating: 0, count: 8)
            guard let word = Executor.Job.Inbox.Word(UInt(bitPattern: job)) else {
                preconditionFailure("the job is aligned to sixteen bytes")
            }
            return Executor.Job.Link(word: word).job
        }()

        @Test
        func `Hosted.enqueue pushes the job into its inbox without an allocation`() {
            Self.record("Executor.Hosted.enqueue(_:)", expected: 0) {
                Self.hosted.enqueue(ExecutorJob(Self.fake))
            }
        }

        @Test
        func `Job.Link wraps a job and reads its link without an allocation`() {
            Self.record("Executor.Job.Link.init(_:)", expected: 0) {
                Benchmark.consume(Executor.Job.Link(Self.fake))
            }
            Self.record("Executor.Job.Link.link", expected: 0) {
                Benchmark.consume(Executor.Job.Link(Self.fake).link)
            }
        }
    }
#endif
