internal import Synchronization
internal import _Concurrency

extension Executor.Hook {

    /// The interceptors installed on one slot, and what the slot held before the first of them.
    internal struct Chain: Sendable {

        internal var entries: [Executor.Hook.Chain.Entry] = []

        internal var next: UInt = 0

        /// The address of the function the slot held before the first interceptor, or zero for none.
        internal var previous: UInt = 0
    }
}

extension Executor.Hook.Chain {

    internal static let global = Mutex(Executor.Hook.Chain())

    internal static let main = Mutex(Executor.Hook.Chain())
}
