internal import Executor_Shims
internal import Stack_Atomic
internal import Synchronization
public import _Concurrency

extension Executor {

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: an open class cannot be checked Sendable; its stored properties are a lock-free inbox, a
    // @Sendable closure and an atomic, all set in init and never replaced.
    open class Hosted: SerialExecutor, TaskExecutor, @unchecked Sendable {
        private let inbox: Executor.Job.Inbox
        private let wake: @Sendable () -> Void
        private let drainer: Atomic<UInt>

        public init(wake: @escaping @Sendable () -> Void) {
            self.inbox = Executor.Job.Inbox()
            self.wake = wake
            self.drainer = Atomic(0)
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
        let previous = drainer.exchange(UInt(swift_executor_thread_current_v1()), ordering: .acquiringAndReleasing)
        defer { drainer.store(previous, ordering: .releasing) }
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

extension Executor.Hosted {

    public func isIsolatingCurrentContext() -> Bool? {
        drainer.load(ordering: .acquiring) == UInt(swift_executor_thread_current_v1())
    }

    // swift-linter:disable:next compound identifier
    // REASON: witness of SerialExecutor.checkIsolated(), a requirement of the standard library.
    public func checkIsolated() {
        guard isIsolatingCurrentContext() == true else {
            preconditionFailure(
                "\(type(of: self)): expected current thread to be the thread that drains the executor"
            )
        }
    }
}
