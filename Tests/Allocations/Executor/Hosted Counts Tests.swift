#if (os(macOS) || os(Linux)) && !DEBUG
    import _Concurrency
    import Benchmark
    import Executor
    import Testing

    extension Allocations {
        static let hosted = Executor.Hosted {}

        static let fake: UnownedJob = {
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
            let word = Executor.Job.Link(Self.fake).word
            Self.record("Executor.Job.Link.word", expected: 0) {
                Benchmark.consume(Executor.Job.Link(Self.fake).word)
            }
            Self.record("Executor.Job.Link.init(word:)", expected: 0) {
                Benchmark.consume(Executor.Job.Link(word: word))
            }
        }

        @Test
        func `Hosted.checkIsolated passes inside drain without an allocation`() {
            let executor = Executor.Hosted {}
            _ = Task(executorPreference: executor) {
                Self.record("Executor.Hosted.checkIsolated()", expected: 0) {
                    executor.checkIsolated()
                }
            }
            executor.drain()
        }
    }
#endif
