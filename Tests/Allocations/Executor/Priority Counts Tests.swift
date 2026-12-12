#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Executor
    import Testing

    extension Allocations {
        @Test
        func `Job.Priority.init() makes the empty heap it keeps`() {
            Self.record("Executor.Job.Priority.init()", expected: 1) {
                Benchmark.consume(Executor.Job.Priority())
            }
        }
    }
#endif
