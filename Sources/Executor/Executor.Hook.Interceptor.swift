public import _Concurrency

extension Executor.Hook {

    // UNFROZEN: an interceptor may gain a name or an order
    public struct Interceptor: Sendable {

        internal let body: @Sendable (UnownedJob) -> Executor.Hook.Decision

        public init(_ body: @escaping @Sendable (UnownedJob) -> Executor.Hook.Decision) {
            self.body = body
        }
    }
}
