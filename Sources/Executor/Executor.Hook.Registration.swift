extension Executor.Hook {

    @frozen public struct Registration: ~Copyable, Sendable {

        internal let slot: Executor.Hook.Slot

        internal let identity: UInt
    }
}

extension Executor.Hook.Registration {

    public consuming func remove() {
        slot.remove(identity)
    }
}
