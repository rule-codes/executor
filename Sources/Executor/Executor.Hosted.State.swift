import Buffer_Ring
import Index
import Memory
import Queue
import _Concurrency

extension Executor.Hosted {

    struct State: ~Copyable {
        var jobs: Queue<UnownedJob>
        var draining: Bool

        init() {
            self.jobs = Queue<UnownedJob>(minimumCapacity: Index<UnownedJob>.Count(64))
            self.draining = false
        }
    }
}
