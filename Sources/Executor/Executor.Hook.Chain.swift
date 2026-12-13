internal import Lock
internal import _Concurrency

extension Executor.Hook {

    internal struct Chain: Sendable {

        internal var entries: [Executor.Hook.Chain.Entry] = []

        internal var next: UInt = 0

        internal var previous: UInt = 0
    }
}

extension Executor.Hook.Chain {

    // swift-linter:disable:next lock without reason
    // REASON: the runtime calls the enqueue hook synchronously, on any thread, for each job, so the chain cannot be an actor; an insert changes the entries and the previous hook as one step, which an atomic cannot; no await is inside.
    internal static let global = Lock(Executor.Hook.Chain())
}
