import Executor
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

enum `Executor.Hosted Isolation Tests` {}

extension `Executor.Hosted Isolation Tests` {
    actor Owner {
        let executor: Executor.Hosted

        init(executor: Executor.Hosted) {
            self.executor = executor
        }

        nonisolated var unownedExecutor: UnownedSerialExecutor {
            unsafe executor.asUnownedSerialExecutor()
        }

        nonisolated func confirm() -> Bool {
            preconditionIsolated()
            return true
        }
    }
}

extension `Executor.Hosted Isolation Tests` {
    @Suite(.hang)
    struct Test {

        @Test
        func `a job in a drain has the isolation of an actor on the executor`() async {
            let (outerWakes, outerWake) = AsyncStream<Void>.makeStream()
            let (innerWakes, innerWake) = AsyncStream<Void>.makeStream()
            let outer = Executor.Hosted { outerWake.yield() }
            let inner = Executor.Hosted { innerWake.yield() }
            let owner = Owner(executor: outer)

            let confirmed = Task(executorPreference: inner) {
                owner.confirm()
            }
            for await _ in innerWakes { break }
            let lend = Task(executorPreference: outer) {
                inner.drain()
            }
            for await _ in outerWakes { break }
            outer.drain()
            await lend.value

            #expect(await confirmed.value)
        }

        @Test
        func `outside a drain the executor does not isolate the current context`() {
            let executor = Executor.Hosted {}
            #expect(executor.isIsolatingCurrentContext() == false)
            executor.drain()
            #expect(executor.isIsolatingCurrentContext() == false)
        }

        @Test
        func `another thread is not isolated while a drain runs`() async {
            let (wakes, wake) = AsyncStream<Void>.makeStream()
            let (entries, entry) = AsyncStream<Bool?>.makeStream()
            let checked = Atomic(false)
            let executor = Executor.Hosted { wake.yield() }

            let job = Task(executorPreference: executor) {
                entry.yield(executor.isIsolatingCurrentContext())
                while !checked.load(ordering: .acquiring) {}
            }
            for await _ in wakes { break }
            let drain = Task.detached { executor.drain() }

            var inside: Bool?? = nil
            for await value in entries {
                inside = value
                break
            }
            let elsewhere = executor.isIsolatingCurrentContext()
            checked.store(true, ordering: .releasing)
            await job.value
            await drain.value

            #expect(inside == true)
            #expect(elsewhere == false)
        }

        @Test
        func `checking the isolation from a job in a drain returns`() async {
            let (wakes, wake) = AsyncStream<Void>.makeStream()
            let executor = Executor.Hosted { wake.yield() }
            let job = Task(executorPreference: executor) {
                executor.checkIsolated()
                return true
            }
            for await _ in wakes { break }
            executor.drain()
            #expect(await job.value)
        }

        @Test
        func `checking the isolation from a thread that does not drain traps`() async {
            await #expect(processExitsWith: .failure) {
                let executor = Executor.Hosted {}
                executor.checkIsolated()
            }
        }
    }
}
