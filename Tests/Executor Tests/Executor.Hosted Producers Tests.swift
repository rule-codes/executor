import Dispatch
import Executor
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

extension `Executor.Hosted Tests` {
    final class Arrivals: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let order = Mutex<[(producer: Int, sequence: Int)]>([])
        let wakes = Atomic<Int>(0)
        let turns: AsyncStream<Void>
        private let turn: AsyncStream<Void>.Continuation

        init() {
            (turns, turn) = AsyncStream.makeStream()
        }
    }
}

extension `Executor.Hosted Tests`.Arrivals {
    func wake() {
        wakes.add(1, ordering: .relaxed)
        turn.yield()
    }

    func record(_ producer: Int, _ sequence: Int) {
        order.withLock { $0.append((producer, sequence)) }
    }

    var count: Int { order.withLock { $0.count } }
}

extension `Executor.Hosted Tests` {
    @Suite
    struct Producers {

        static let producers = 8
        static let jobs = 500

        @Test(.hang)
        func `jobs from several threads each run once, in order per producer, with one wake per sleep`() async {
            let arrivals = Arrivals()
            let executor = Executor.Hosted { arrivals.wake() }
            let total = Self.producers * Self.jobs
            let drains = Atomic<Int>(0)

            let consumer = Task.detached {
                for await _ in arrivals.turns {
                    executor.drain()
                    drains.add(1, ordering: .sequentiallyConsistent)
                    if arrivals.count >= total { break }
                }
            }

            DispatchQueue.concurrentPerform(iterations: Self.producers) { producer in
                for sequence in 0..<Self.jobs {
                    Task(executorPreference: executor) {
                        arrivals.record(producer, sequence)
                    }
                }
            }
            await consumer.value

            let order = arrivals.order.withLock { $0 }
            #expect(order.count == total)
            var next = [Int](repeating: 0, count: Self.producers)
            for arrival in order {
                #expect(arrival.sequence == next[arrival.producer])
                next[arrival.producer] = arrival.sequence + 1
            }
            #expect(next == [Int](repeating: Self.jobs, count: Self.producers))
            #expect(arrivals.wakes.load(ordering: .relaxed) == drains.load(ordering: .sequentiallyConsistent))
        }
    }
}
