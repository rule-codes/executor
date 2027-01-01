import Executor
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

enum `Executor.Hosted Tests` {}

extension `Executor.Hosted Tests` {
    final class Wakes: Sendable {
        let count = Atomic<Int>(0)
        let signal: AsyncStream<Void>
        let continuation: AsyncStream<Void>.Continuation

        init() {
            (signal, continuation) = AsyncStream<Void>.makeStream()
        }

        func record() {
            count.add(1, ordering: .sequentiallyConsistent)
            continuation.yield()
        }
    }

    actor Counter {
        let executor: Executor.Hosted
        var value = 0

        init(executor: Executor.Hosted) {
            self.executor = executor
        }

        nonisolated var unownedExecutor: UnownedSerialExecutor {
            unsafe executor.asUnownedSerialExecutor()
        }

        func increment() {
            value += 1
        }

        func increment(across gate: AsyncStream<Void>) async {
            value += 1
            for await _ in gate { break }
            value += 1
        }
    }
}

extension `Executor.Hosted Tests` {
    @Suite
    struct Test {

        @Test
        func `a drain with nothing queued returns without a wake`() {
            let wakes = Atomic<Int>(0)
            let executor = Executor.Hosted { wakes.add(1, ordering: .sequentiallyConsistent) }
            executor.drain()
            #expect(wakes.load(ordering: .sequentiallyConsistent) == 0)
        }

        @Test(.hang)
        func `an enqueued job asks for a turn and runs only when drained`() async {
            let wakes = Wakes()
            let ran = Atomic<Bool>(false)
            let executor = Executor.Hosted { wakes.record() }
            let counter = Counter(executor: executor)

            let task = Task {
                await counter.increment()
                ran.store(true, ordering: .sequentiallyConsistent)
            }
            for await _ in wakes.signal { break }

            #expect(wakes.count.load(ordering: .sequentiallyConsistent) == 1)
            #expect(ran.load(ordering: .sequentiallyConsistent) == false)

            executor.drain()
            await task.value

            #expect(ran.load(ordering: .sequentiallyConsistent) == true)
            #expect(wakes.count.load(ordering: .sequentiallyConsistent) == 1)
        }

        @Test(.hang)
        func `a job that arrives after a drain asks for another turn`() async {
            let wakes = Wakes()
            let executor = Executor.Hosted { wakes.record() }
            let counter = Counter(executor: executor)
            let finished = Atomic<Bool>(false)
            let (gate, open) = AsyncStream<Void>.makeStream()

            let task = Task {
                await counter.increment(across: gate)
                finished.store(true, ordering: .sequentiallyConsistent)
            }
            var turns = wakes.signal.makeAsyncIterator()

            await turns.next()
            executor.drain()
            #expect(finished.load(ordering: .sequentiallyConsistent) == false)

            open.yield()
            await turns.next()
            executor.drain()
            await task.value

            #expect(finished.load(ordering: .sequentiallyConsistent) == true)
            #expect(wakes.count.load(ordering: .sequentiallyConsistent) == 2)
        }
    }
}
