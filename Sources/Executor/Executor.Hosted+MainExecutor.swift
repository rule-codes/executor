#if !(os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS))
    @_spi(ExperimentalCustomExecutors) public import _Concurrency

    @_spi(ExperimentalCustomExecutors)
    extension Executor.Hosted: MainExecutor {

        public func run() {
            drain()
        }

        public func stop() {}
    }
#endif
