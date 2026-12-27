public import Stack_Atomic
#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Executor_Shims
    public import _Concurrency
#else
    @_spi(ExperimentalCustomExecutors) public import _Concurrency
#endif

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
        guard let word = unsafe Executor.Job.Inbox.Word(unsafeBitCast(job, to: UInt.self)) else {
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

    private var first: UnsafeMutablePointer<UInt> {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            guard let job = unsafe UnsafeMutableRawPointer(bitPattern: word.bits) else {
                preconditionFailure()
            }
            return unsafe swift_executor_job_private_v1(job)
        #else
            return ExecutorJob(job).withUnsafeExecutorPrivateData { words in
                guard let base = words.baseAddress else { preconditionFailure() }
                return unsafe base.assumingMemoryBound(to: UInt.self)
            }
        #endif
    }
}
