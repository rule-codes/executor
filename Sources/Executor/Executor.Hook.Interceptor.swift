public import _Concurrency

extension Executor.Hook {

    /// A function shown each job enqueued through a slot while it is installed.
    ///
    /// It runs on the thread that enqueues, often with no current task, so it must not block or suspend. A job it
    /// returns ``Decision/taken`` for must be enqueued by it, exactly once.
    public struct Interceptor: Sendable {

        @usableFromInline
        internal let body: @Sendable (UnownedJob) -> Executor.Hook.Decision

        public init(_ body: @escaping @Sendable (UnownedJob) -> Executor.Hook.Decision) {
            self.body = body
        }
    }
}
