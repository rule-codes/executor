internal import Executor_Shims
internal import Synchronization
internal import _Concurrency

extension Executor.Hook {

    /// One of the runtime's enqueue hook slots.
    public enum Slot: Sendable, Equatable, CaseIterable {

        /// Jobs enqueued on the global concurrent executor: new tasks, and default actors that must be scheduled.
        case global

        /// Jobs enqueued on the main executor.
        case main
    }
}

extension Executor.Hook.Slot {

    internal typealias Original = @convention(thin) (UnownedJob) -> Void

    internal typealias Function = @convention(thin) (UnownedJob, Original) -> Void

    /// Whether the runtime has this slot. Without it, an interceptor is never called.
    public var isAvailable: Bool {
        unsafe address != nil
    }

    /// Runs `body` with `interceptor` installed on this slot, and removes it when `body` returns or throws.
    public func intercept<Result: ~Copyable, Failure: Swift.Error>(
        with interceptor: Executor.Hook.Interceptor,
        _ body: () throws(Failure) -> Result
    ) throws(Failure) -> Result {
        let identity = install(interceptor)
        defer { remove(identity) }
        return try body()
    }

    /// Runs `body` with `interceptor` installed on this slot, and removes it when `body` returns or throws.
    public func intercept<Result: ~Copyable, Failure: Swift.Error>(
        with interceptor: Executor.Hook.Interceptor,
        _ body: nonisolated(nonsending) () async throws(Failure) -> Result
    ) async throws(Failure) -> Result {
        let identity = install(interceptor)
        defer { remove(identity) }
        return try await body()
    }
}

extension Executor.Hook.Slot {

    internal func withChain<Result: Sendable>(
        _ body: (inout sending Executor.Hook.Chain) -> sending Result
    ) -> Result {
        switch self {
        case .global: Executor.Hook.Chain.global.withLock(body)
        case .main: Executor.Hook.Chain.main.withLock(body)
        }
    }

    internal var address: UnsafeMutablePointer<UnsafeMutableRawPointer?>? {
        switch self {
        case .global: unsafe swift_executor_hook_global_v1()
        case .main: unsafe swift_executor_hook_main_v1()
        }
    }

    internal var function: Function {
        switch self {
        case .global: { job, original in Executor.Hook.Slot.global.run(job, original) }
        case .main: { job, original in Executor.Hook.Slot.main.run(job, original) }
        }
    }

    internal func install(_ interceptor: Executor.Hook.Interceptor) -> UInt {
        withChain { chain in
            let identity = chain.next
            chain.next += 1
            if chain.entries.isEmpty, let address = unsafe address {
                chain.previous = UInt(
                    bitPattern: unsafe swift_executor_hook_exchange_v1(
                        address,
                        unsafe unsafeBitCast(function, to: UnsafeMutableRawPointer.self)
                    )
                )
            }
            chain.entries.append(Executor.Hook.Chain.Entry(identity: identity, interceptor: interceptor))
            return identity
        }
    }

    internal func remove(_ identity: UInt) {
        withChain { chain in
            chain.entries.removeAll { $0.identity == identity }
            if chain.entries.isEmpty, let address = unsafe address {
                _ = unsafe swift_executor_hook_exchange_v1(
                    address,
                    UnsafeMutableRawPointer(bitPattern: chain.previous)
                )
                chain.previous = 0
            }
        }
    }

    internal func run(_ job: UnownedJob, _ original: Original) {
        let (entries, previous) = withChain { chain in (chain.entries, chain.previous) }
        for entry in entries.reversed() where entry.interceptor.body(job) == .taken {
            return
        }
        if let previous = unsafe UnsafeMutableRawPointer(bitPattern: previous) {
            unsafe unsafeBitCast(previous, to: Function.self)(job, original)
        } else {
            original(job)
        }
    }
}
