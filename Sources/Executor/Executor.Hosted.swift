internal import Stack_Atomic
public import _Concurrency

extension Executor {

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: an open class cannot be checked Sendable; its only stored properties are a lock-free inbox and a
    // @Sendable closure, both immutable after init.
    open class Hosted: SerialExecutor, TaskExecutor, @unchecked Sendable {
        private let inbox: Executor.Job.Inbox
        private let wake: @Sendable () -> Void

        public init(wake: @escaping @Sendable () -> Void) {
            self.inbox = Executor.Job.Inbox()
            self.wake = wake
            _ = inbox.park()
        }
    }
}

extension Executor.Hosted {

    public func enqueue(_ job: consuming ExecutorJob) {
        switch inbox.push(Executor.Job.Link(UnownedJob(job))) {
        case .added:
            break

        case .wake:
            wake()

        case .closed:
            preconditionFailure("a hosted executor never closes its inbox")
        }
    }

    public func asUnownedSerialExecutor() -> UnownedSerialExecutor {
        unsafe UnownedSerialExecutor(ordinary: self)
    }

    public func asUnownedTaskExecutor() -> UnownedTaskExecutor {
        unsafe UnownedTaskExecutor(ordinary: self)
    }

    public func drain() {
        while true {
            var jobs = inbox.take()
            if jobs.isEmpty {
                if inbox.park() { return }
                continue
            }
            while let link = jobs.next() {
                unsafe link.job.runSynchronously(on: asUnownedSerialExecutor())
            }
        }
    }
}
