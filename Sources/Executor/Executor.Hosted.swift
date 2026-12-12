import Buffer_Ring
internal import Lock
import Queue
public import _Concurrency

extension Executor {

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: an open class cannot be checked Sendable; its only stored properties are a Lock that owns every
    // mutable field and a @Sendable closure, both immutable after init.
    open class Hosted: SerialExecutor, TaskExecutor, @unchecked Sendable {
        private let state: Lock<State>
        private let wake: @Sendable () -> Void

        public init(wake: @escaping @Sendable () -> Void) {
            self.state = Lock(State())
            self.wake = wake
        }
    }
}

extension Executor.Hosted {

    public var isEmpty: Bool {
        state.withLock { $0.jobs.isEmpty }
    }

    public func enqueue(_ job: consuming ExecutorJob) {
        let unowned = UnownedJob(job)
        let request = state.withLock { state -> Bool in
            let request = state.jobs.isEmpty && !state.draining
            state.jobs.enqueue(unowned)
            return request
        }
        if request { wake() }
    }

    public func asUnownedSerialExecutor() -> UnownedSerialExecutor {
        unsafe UnownedSerialExecutor(ordinary: self)
    }

    public func asUnownedTaskExecutor() -> UnownedTaskExecutor {
        unsafe UnownedTaskExecutor(ordinary: self)
    }

    public func drain() {
        let entered = state.withLock { state -> Bool in
            if state.draining { return false }
            state.draining = true
            return true
        }
        guard entered else { return }
        while let job = next() {
            unsafe job.runSynchronously(on: asUnownedSerialExecutor())
        }
    }

    private func next() -> UnownedJob? {
        state.withLock { state -> UnownedJob? in
            if let job = state.jobs.dequeue() { return job }
            state.draining = false
            return nil
        }
    }
}
