import Clock
import Executor
import Executor_Test_Support
import Testing
import _Concurrency

private typealias Instant = Clock.Continuous.Instant
private typealias Entry = Executor.Job.Schedule<Instant>.Entry

private func entry(deadline: Int64, sequence: UInt64, tag: UInt = 0, latest: Int64 = 100) -> Entry {
    Entry(
        job: unsafe UnownedJob.mock(tag),
        deadline: Instant(offset: .milliseconds(deadline)),
        latest: Instant(offset: .milliseconds(latest)),
        sequence: sequence
    )
}

@Suite
struct `Executor.Job.Schedule.Entry Tests` {

    @Test
    func `entries are equal by deadline and sequence, as they are ordered`() {
        let one = entry(deadline: 10, sequence: 1)
        #expect(one == entry(deadline: 10, sequence: 1, tag: 7, latest: 50))
        #expect(one != entry(deadline: 10, sequence: 2))
        #expect(one != entry(deadline: 11, sequence: 1))
        #expect(!(one < entry(deadline: 10, sequence: 1, tag: 7, latest: 50)))
        #expect(one < entry(deadline: 10, sequence: 2))
        #expect(entry(deadline: 10, sequence: 2) < entry(deadline: 11, sequence: 1))
    }
}
