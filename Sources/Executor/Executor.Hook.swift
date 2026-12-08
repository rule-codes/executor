extension Executor {

    /// The Swift runtime's enqueue hooks, owned in one place.
    ///
    /// The runtime offers one hook slot for each kind of enqueue. A slot holds one function, so a program that sets
    /// it in two places loses one of them. `Hook` is the one owner: while an interceptor is installed it puts a fixed
    /// function in the slot, which runs the installed interceptors, newest first, and then the enqueue the slot held
    /// before. When the last interceptor is removed, it puts back what the slot held.
    ///
    /// The hooks are not public API of the runtime and can change between releases. Where a slot cannot be found,
    /// ``Slot/isAvailable`` is `false` and an interceptor is never called.
    ///
    /// The hooks do not count hops: a hop between default actors off the main actor switches in place and enqueues
    /// nothing. ``Executor/Hop/Count`` counts hops, on the executor they land on.
    public enum Hook {}
}
