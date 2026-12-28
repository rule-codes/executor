public import _Concurrency

extension Executor.Job.Schedule {

    @usableFromInline
    package struct Entry: Sendable {

        @usableFromInline
        package let job: UnownedJob

        @usableFromInline
        package let deadline: Instant

        @usableFromInline
        package let latest: Instant

        @usableFromInline
        package let sequence: UInt64

        @usableFromInline
        package init(job: UnownedJob, deadline: Instant, latest: Instant, sequence: UInt64) {
            self.job = job
            self.deadline = deadline
            self.latest = latest
            self.sequence = sequence
        }
    }
}

extension Executor.Job.Schedule.Entry: Swift.Equatable {

    @inlinable
    package static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.deadline == rhs.deadline && lhs.sequence == rhs.sequence
    }
}

extension Executor.Job.Schedule.Entry: Swift.Comparable {

    @inlinable
    package static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.deadline, lhs.sequence) < (rhs.deadline, rhs.sequence)
    }
}
