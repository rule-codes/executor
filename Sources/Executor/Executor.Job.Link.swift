internal import Executor_Shims
public import Stack_Atomic
public import _Concurrency

extension Executor.Job {

    @frozen
    public struct Link: Sendable {

        public let job: UnownedJob

        @inlinable
        public init(_ job: UnownedJob) {
            self.job = job
        }
    }
}

extension Executor.Job.Link: __StackAtomicLinkProtocol {

    public init(word: Executor.Job.Inbox.Word) {
        self.job = unsafe unsafeBitCast(word.bits, to: UnownedJob.self)
    }

    public var word: Executor.Job.Inbox.Word {
        guard let word = Executor.Job.Inbox.Word(bits) else {
            preconditionFailure("a job's word is the address the runtime aligned")
        }
        return word
    }

    public var link: UInt {
        get { unsafe first.pointee }
        nonmutating set { unsafe first.pointee = newValue }
    }
}

extension Executor.Job.Link {

    private var bits: UInt { unsafe unsafeBitCast(job, to: UInt.self) }

    private var first: UnsafeMutablePointer<UInt> {
        unsafe swift_executor_job_private_v1(bits)
    }
}
