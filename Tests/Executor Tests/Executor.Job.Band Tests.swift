import Executor
import Testing
import _Concurrency

@Suite
struct `Executor.Job.Band Tests` {

    @Test(arguments: [
        (UInt8(0x00), Executor.Job.Band.default),
        (UInt8(0x01), Executor.Job.Band.background),
        (UInt8(0x09), Executor.Job.Band.background),
        (UInt8(0x10), Executor.Job.Band.background),
        (UInt8(0x11), Executor.Job.Band.utility),
        (UInt8(0x14), Executor.Job.Band.utility),
        (UInt8(0x15), Executor.Job.Band.default),
        (UInt8(0x18), Executor.Job.Band.default),
        (UInt8(0x19), Executor.Job.Band.initiated),
        (UInt8(0x20), Executor.Job.Band.initiated),
        (UInt8(0x21), Executor.Job.Band.interactive),
        (UInt8(0xFF), Executor.Job.Band.interactive),
    ])
    func `a priority is in the band of the highest named level at or below it`(
        raw: UInt8,
        band: Executor.Job.Band
    ) {
        #expect(Executor.Job.Band(JobPriority(rawValue: raw)) == band)
    }

    @Test
    func `the task priorities name one band each`() {
        #expect(Executor.Job.Band(JobPriority(rawValue: TaskPriority.background.rawValue)) == .background)
        #expect(Executor.Job.Band(JobPriority(rawValue: TaskPriority.utility.rawValue)) == .utility)
        #expect(Executor.Job.Band(JobPriority(rawValue: TaskPriority.medium.rawValue)) == .default)
        #expect(Executor.Job.Band(JobPriority(rawValue: TaskPriority.userInitiated.rawValue)) == .initiated)
    }

    @Test
    func `the bands are ordered from background up to interactive`() {
        #expect(Executor.Job.Band.allCases == [.background, .utility, .default, .initiated, .interactive])
        for (lower, higher) in zip(Executor.Job.Band.allCases, Executor.Job.Band.allCases.dropFirst()) {
            #expect(lower < higher)
            #expect(!(higher < lower))
        }
    }
}
