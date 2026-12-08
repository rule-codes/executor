extension Executor.Hook.Chain {

    internal struct Entry: Sendable {

        internal let identity: UInt

        internal let interceptor: Executor.Hook.Interceptor
    }
}
