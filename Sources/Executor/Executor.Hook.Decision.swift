extension Executor.Hook {

    /// What an interceptor did with a job it was shown.
    public enum Decision: Sendable, Equatable {

        /// The interceptor left the job alone; the next interceptor, then the runtime, enqueues it.
        case pass

        /// The interceptor enqueued the job itself; nothing else sees it.
        case taken
    }
}
