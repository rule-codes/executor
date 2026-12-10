internal import Synchronization
internal import _Concurrency

extension Executor.Hook {

    internal struct Chain: Sendable {

        internal var entries: [Executor.Hook.Chain.Entry] = []

        internal var next: UInt = 0

        internal var previous: UInt = 0
    }
}

extension Executor.Hook.Chain {

    internal static let global = Mutex(Executor.Hook.Chain())
}
