extension Executor.Hook {

    // UNFROZEN: an opaque handle; its internal fields may change
    public struct Registration: ~Copyable, Sendable {

        internal let slot: Executor.Hook.Slot

        internal let identity: UInt
    }
}

extension Executor.Hook.Registration {

    public consuming func remove() {
        slot.remove(identity)
    }
}

extension Executor.Hook.Registration: Swift.Equatable {}
extension Executor.Hook.Registration: Swift.Hashable {}
