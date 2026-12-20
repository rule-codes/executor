import Dispatch
import Executor
import Synchronization
import Testing

extension `Executor.Hosted Tests` {
    final class Arrivals: Sendable {
        let order = Mutex<[(producer: Int, sequence: Int)]>([])
        let wakes = Atomic<Int>(0)
        let turn = DispatchSemaphore(value: 0)
    }
}

extension `Executor.Hosted Tests`.Arrivals {
    func wake() {
        wakes.add(1, ordering: .relaxed)
        turn.signal()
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
        func `jobs from several threads each run once, in order per producer, with one wake per sleep`() {
            let arrivals = Arrivals()
            let executor = Executor.Hosted { arrivals.wake() }
            let total = Self.producers * Self.jobs
            let finished = DispatchSemaphore(value: 0)
            let drains = Mutex(0)

            let consumer = DispatchQueue(label: "consumer")
            consumer.async {
                while arrivals.count < total {
                    arrivals.turn.wait()
                    executor.drain()
                    drains.withLock { $0 += 1 }
                }
                finished.signal()
            }

            DispatchQueue.concurrentPerform(iterations: Self.producers) { producer in
                for sequence in 0..<Self.jobs {
                    Task(executorPreference: executor) {
                        arrivals.record(producer, sequence)
                    }
                }
            }
            finished.wait()

            let order = arrivals.order.withLock { $0 }
            #expect(order.count == total)
            var next = [Int](repeating: 0, count: Self.producers)
            for arrival in order {
                #expect(arrival.sequence == next[arrival.producer])
                next[arrival.producer] = arrival.sequence + 1
            }
            #expect(next == [Int](repeating: Self.jobs, count: Self.producers))
            #expect(arrivals.wakes.load(ordering: .relaxed) == drains.withLock { $0 })
        }
    }
}
