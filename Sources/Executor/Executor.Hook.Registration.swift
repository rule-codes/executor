extension Executor.Hook {

    /// An interceptor installed in a slot until ``remove()`` is called.
    ///
    /// ``Slot/intercept(with:_:)`` keeps an interceptor for the length of a body. A registration
    /// keeps one for as long as its owner holds it: a tracer or a profiler installed when a process starts, or a
    /// switch that is turned on in one place and off in another. A registration that is never removed keeps its
    /// interceptor for the life of the process.
    public struct Registration: ~Copyable, Sendable {

        internal let slot: Executor.Hook.Slot

        internal let identity: UInt

        internal init(slot: Executor.Hook.Slot, identity: UInt) {
            self.slot = slot
            self.identity = identity
        }
    }
}

extension Executor.Hook.Registration {

    /// Removes the interceptor from its slot.
    public consuming func remove() {
        slot.remove(identity)
    }
}
