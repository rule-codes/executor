#if !(os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS))
    @_spi(ExperimentalCustomExecutors) import Executor
    import Standard_Library_Extensions_Test_Support
    import Testing
    @_spi(ExperimentalCustomExecutors) import _Concurrency

    @Suite(.hang)
    struct `Executor.Hosted+MainExecutor Tests` {

        @Test
        func `a run as the main executor runs what is queued and returns, also after a stop`() async throws {
            let (wakes, wake) = AsyncStream<Void>.makeStream()
            let hosted = Executor.Hosted { wake.yield() }
            let main: any MainExecutor = hosted
            main.stop()
            let job = Task(executorPreference: hosted) { true }
            for await _ in wakes { break }
            try main.run()
            #expect(await job.value)
        }
    }
#endif
