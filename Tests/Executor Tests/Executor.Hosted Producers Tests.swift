import Dispatch
import Executor
import Synchronization
import Testing

extension `Executor.Hosted Tests` {
    final class Arrivals: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let order = Mutex<[(producer: Int, sequence: Int)]>([])
        let wakes = Atomic<Int>(0)
        // SAFETY: the executor's wake adds one from any producer thread while the consumer takes one; no await inside.
        let turns = Mutex(0)
    }
}

extension `Executor.Hosted Tests`.Arrivals {
    func wake() {
        wakes.add(1, ordering: .relaxed)
        turns.withLock { $0 += 1 }
    }

    func take() -> Bool {
        turns.withLock { turns in
            guard turns > 0 else { return false }
            turns -= 1
            return true
        }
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

        @Test(.timeLimit(.minutes(1)))
        func `jobs from several threads each run once, in order per producer, with one wake per sleep`() async {
            let arrivals = Arrivals()
            let executor = Executor.Hosted { arrivals.wake() }
            let total = Self.producers * Self.jobs
            let drains = Atomic<Int>(0)

            let consumer = Task.detached {
                while arrivals.count < total {
                    guard arrivals.take() else {
                        do { try await Task.sleep(for: .milliseconds(1)) } catch {}
                        continue
                    }
                    executor.drain()
                    drains.add(1, ordering: .sequentiallyConsistent)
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
