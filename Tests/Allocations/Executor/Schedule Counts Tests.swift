#if (os(macOS) || os(Linux)) && !DEBUG
    import _Concurrency
    import Benchmark
    import Clock
    import Executor
    import Testing

    extension Allocations {
        static let deadline = Clock.Continuous.Instant(offset: .milliseconds(10))
        static let now = Clock.Continuous.Instant(offset: .milliseconds(20))

        static func grown() -> Executor.Job.Schedule<Clock.Continuous.Instant> {
            var schedule = Executor.Job.Schedule<Clock.Continuous.Instant>()
            for tag in UInt(0)..<16 { schedule.schedule(Self.job(tag), at: Self.deadline) }
            schedule.drain(now: Self.now) { _ in }
            return schedule
        }

        @Test
        func `Job.Schedule.init() makes the empty heap it keeps`() {
            Self.record("Executor.Job.Schedule.init()", expected: 1) {
                Benchmark.consume(Executor.Job.Schedule<Clock.Continuous.Instant>())
            }
        }

        @Test
        func `Job.Schedule.schedule keeps nothing once the heap has grown`() {
            var schedule = Self.grown()
            Self.record("Executor.Job.Schedule.schedule(_:at:tolerance:)", expected: 0) {
                schedule.schedule(Self.job(1), at: Self.deadline, tolerance: .milliseconds(1))
            }
            Benchmark.consume(schedule.count)
        }

        @Test
        func `Job.Schedule.pop keeps nothing once the heap has grown`() {
            var schedule = Self.grown()
            for tag in UInt(0)..<8 { schedule.schedule(Self.job(tag), at: Self.deadline) }
            Self.record("Executor.Job.Schedule.pop(now:)", expected: 0) {
                Benchmark.consume(schedule.pop(now: Self.now))
            }
        }

        @Test
        func `Job.Schedule.drain keeps nothing once the heap has grown`() {
            var schedule = Self.grown()
            Self.record("Executor.Job.Schedule.drain(now:_:)", expected: 0) {
                schedule.schedule(Self.job(1), at: Self.deadline)
                schedule.drain(now: Self.now) { Benchmark.consume($0) }
            }
        }
    }
#endif
