import Clock
import Executor
import Executor_Test_Support
import Index
import Testing
import _Concurrency

private typealias Continuous = Clock.Continuous.Instant
private typealias Suspending = Clock.Suspending.Instant

private func at(_ milliseconds: Int64) -> Continuous {
    Continuous(offset: .milliseconds(milliseconds))
}

@Suite
struct `Executor.Job.Schedule Tests` {

    @Test
    func `an empty schedule has no wake and pops nothing`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        let empty = schedule.isEmpty
        let wake = schedule.wake
        let popped = schedule.pop(now: at(1_000))
        #expect(empty)
        #expect(wake == nil)
        #expect(popped == nil)
    }

    @Test
    func `no job leaves before its deadline, also within its tolerance`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10), tolerance: .milliseconds(5))
        let early = schedule.pop(now: at(9))
        #expect(early == nil)
        let wake = schedule.wake
        #expect(wake == at(15))
        let due = schedule.pop(now: at(10))
        #expect(unsafe due?.tag == 1)
        let after = schedule.wake
        #expect(after == nil)
    }

    @Test
    func `jobs leave by deadline, then in the order they were scheduled`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(100)), at: at(50))
        schedule.schedule(unsafe UnownedJob.mock(UInt(0)), at: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(101)), at: at(50))
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10), tolerance: .milliseconds(30))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(10))

        var observed: [UInt] = []
        schedule.drain(now: at(1_000)) { unsafe observed.append($0.tag) }
        #expect(observed == [0, 1, 2, 100, 101])
    }

    @Test
    func `drain stops at the first job not yet due`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(30))

        var observed: [UInt] = []
        schedule.drain(now: at(20)) { unsafe observed.append($0.tag) }
        #expect(observed == [1])
        let count = schedule.count
        #expect(count == Index<UnownedJob>.Count(1))
    }

    @Test
    func `the wake instant is the smallest deadline plus tolerance of all entries`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10), tolerance: .milliseconds(40))
        let first = schedule.wake
        #expect(first == at(50))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(30), tolerance: .milliseconds(5))
        let second = schedule.wake
        #expect(second == at(35))
        schedule.schedule(unsafe UnownedJob.mock(UInt(3)), at: at(40))
        let third = schedule.wake
        #expect(third == at(35))
    }

    @Test
    func `jobs whose windows overlap leave in one wake`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10), tolerance: .milliseconds(30))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(25), tolerance: .milliseconds(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(3)), at: at(60))

        let wake = schedule.wake
        #expect(wake == at(35))

        var observed: [UInt] = []
        if let wake { schedule.drain(now: wake) { unsafe observed.append($0.tag) } }
        #expect(observed == [1, 2])
        let next = schedule.wake
        #expect(next == at(60))
    }

    @Test
    func `the wake instant follows the entries that remain after a pop`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(20), tolerance: .milliseconds(30))
        schedule.schedule(unsafe UnownedJob.mock(UInt(3)), at: at(25), tolerance: .milliseconds(5))

        let popped = schedule.pop(now: at(10))
        #expect(unsafe popped?.tag == 1)
        let wake = schedule.wake
        #expect(wake == at(30))
    }

    @Test
    func `the wake instant follows the entries that remain after a drain`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(20), tolerance: .milliseconds(5))
        schedule.schedule(unsafe UnownedJob.mock(UInt(3)), at: at(30), tolerance: .milliseconds(30))

        var observed: [UInt] = []
        schedule.drain(now: at(10)) { unsafe observed.append($0.tag) }
        #expect(observed == [1])
        let wake = schedule.wake
        #expect(wake == at(25))
    }

    @Test
    func `a job scheduled after a pop with an earlier deadline sets the wake`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(2)), at: at(50))
        _ = schedule.pop(now: at(10))
        schedule.schedule(unsafe UnownedJob.mock(UInt(3)), at: at(5), tolerance: .milliseconds(1))
        let wake = schedule.wake
        #expect(wake == at(6))
        var observed: [UInt] = []
        schedule.drain(now: at(10)) { unsafe observed.append($0.tag) }
        #expect(observed == [3])
    }

    @Test
    func `the schedule works on the suspending clock's instants`() {
        var schedule = Executor.Job.Schedule<Suspending>()
        schedule.schedule(
            unsafe UnownedJob.mock(UInt(7)),
            at: Suspending(offset: .milliseconds(10)),
            tolerance: .milliseconds(2)
        )
        let wake = schedule.wake
        #expect(wake == Suspending(offset: .milliseconds(12)))
        let popped = schedule.pop(now: Suspending(offset: .milliseconds(10)))
        #expect(unsafe popped?.tag == 7)
    }

    @Test
    func `a tolerance below zero allows no delay`() {
        var schedule = Executor.Job.Schedule<Continuous>()
        schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: at(10), tolerance: .milliseconds(-5))
        let wake = schedule.wake
        #expect(wake == at(10))
    }

    @Test
    func `a tolerance past the last instant ends the window at the last instant`() {
        let last = Swift.Duration(attoseconds: .max)
        let step = Swift.Duration(attoseconds: 1)
        for (deadline, tolerance) in [(last, last), (last, step), (last - step, step), (step, last)] {
            var schedule = Executor.Job.Schedule<Continuous>()
            schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: Continuous(offset: deadline), tolerance: tolerance)
            let wake = schedule.wake
            #expect(wake == Continuous(offset: last))
        }
    }

    @Test
    func `a window that fits ends at the deadline plus the tolerance`() {
        let last = Swift.Duration(attoseconds: .max)
        let step = Swift.Duration(attoseconds: 1)
        let spread: [(Swift.Duration, Swift.Duration)] = (1...100).map { factor in
            let word = Int128(factor) &* 0x5851_F42D_4C95_7F2D_1405_7B7E_F767_814F
            return (Swift.Duration(attoseconds: word / 2), Swift.Duration(attoseconds: Int128((word &* 31).magnitude >> 2)))
        }
        for (deadline, tolerance) in [(.zero, .zero), (.zero, step), (step, .zero), (.zero, last), (last - step, .zero), (last, .zero)] + spread {
            var schedule = Executor.Job.Schedule<Continuous>()
            schedule.schedule(unsafe UnownedJob.mock(UInt(1)), at: Continuous(offset: deadline), tolerance: tolerance)
            let wake = schedule.wake
            #expect(wake == Continuous(offset: deadline + tolerance))
        }
    }
}
