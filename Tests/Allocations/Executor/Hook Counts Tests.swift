#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Executor
    import Testing

    extension Allocations {
        @Test
        func `install keeps its interceptor in the slot's chain`() {
            Self.record("Executor.Hook.Slot.install(_:)", expected: 1) {
                _ = Executor.Hook.Slot.global.install(Executor.Hook.Interceptor { _ in .pass })
            }
        }

        @Test
        func `Registration.remove takes its interceptor out of the chain`() {
            Self.record("Executor.Hook.Registration.remove()", expected: 0) {
                Executor.Hook.Slot.global.install(Executor.Hook.Interceptor { _ in .pass }).remove()
            }
        }
    }
#endif
