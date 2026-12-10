public import _Concurrency

extension Executor.Hook {

    @frozen public struct Interceptor: Sendable {

        @usableFromInline
        internal let body: @Sendable (UnownedJob) -> Executor.Hook.Decision

        public init(_ body: @escaping @Sendable (UnownedJob) -> Executor.Hook.Decision) {
            self.body = body
        }
    }
}
