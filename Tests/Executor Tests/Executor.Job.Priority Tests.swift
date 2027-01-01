import Executor
import Executor_Test_Support
import Index
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing
import _Concurrency

private final class Capture: SerialExecutor {
    let jobs: AsyncStream<UnownedJob>.Continuation

    init(jobs: AsyncStream<UnownedJob>.Continuation) { self.jobs = jobs }

    func enqueue(_ job: consuming ExecutorJob) {
        jobs.yield(UnownedJob(job))
    }
}

private actor Recorder {
    nonisolated let executor: Capture
    // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
    nonisolated let order = Mutex<[Int]>([])

    init(executor: Capture) { self.executor = executor }

    nonisolated var unownedExecutor: UnownedSerialExecutor { unsafe executor.asUnownedSerialExecutor() }

    func record(_ value: Int) { order.withLock { $0.append(value) } }
}

private func drain(_ queue: inout Executor.Job.Priority) -> [UInt] {
    var observed: [UInt] = []
    while let job = queue.pop() { unsafe observed.append(job.tag) }
    return observed
}

private struct NoQueue: Swift.Error {}

private func makeQueue(fairness: UInt) throws -> Executor.Job.Priority {
    guard let queue = Executor.Job.Priority(fairness: Index<UnownedJob>.Count(fairness)) else { throw NoQueue() }
    return queue
}

@Suite
struct `Executor.Job.Priority Tests` {

    @Test
    func `a fairness of zero makes no queue`() {
        #expect(throws: NoQueue.self) { _ = try makeQueue(fairness: 0) }
    }

    @Test
    func `the largest fairness serves a higher band first`() throws {
        var queue = try makeQueue(fairness: .max)
        queue.push(unsafe UnownedJob.mock(0), band: .background)
        for tag in UInt(1)..<4 { queue.push(unsafe UnownedJob.mock(tag), band: .interactive) }
        #expect(drain(&queue) == [1, 2, 3, 0])
    }

    @Test
    func `without a stated fairness a lower band is served after sixteen pops`() {
        var queue = Executor.Job.Priority()
        for tag in UInt(0)..<20 { queue.push(unsafe UnownedJob.mock(tag), band: .interactive) }
        queue.push(unsafe UnownedJob.mock(900), band: .background)
        #expect(drain(&queue) == Array(0..<16) + [900] + Array(16..<20))
    }

    @Test
    func `an empty queue pops nothing`() {
        var queue = Executor.Job.Priority()
        let empty = queue.isEmpty
        let popped = queue.pop()
        #expect(empty)
        #expect(popped == nil)
    }

    @Test
    func `count and isEmpty follow push and pop`() {
        var queue = Executor.Job.Priority()
        queue.push(unsafe UnownedJob.mock(1), band: .utility)
        queue.push(unsafe UnownedJob.mock(2), band: .interactive)
        let two = queue.count
        #expect(two == Index<UnownedJob>.Count(UInt(2)))
        _ = queue.pop()
        _ = queue.pop()
        let empty = queue.isEmpty
        #expect(empty)
    }

    @Test
    func `jobs leave by band, highest first`() {
        var queue = Executor.Job.Priority()
        queue.push(unsafe UnownedJob.mock(0), band: .background)
        queue.push(unsafe UnownedJob.mock(2), band: .default)
        queue.push(unsafe UnownedJob.mock(4), band: .interactive)
        queue.push(unsafe UnownedJob.mock(1), band: .utility)
        queue.push(unsafe UnownedJob.mock(3), band: .initiated)
        #expect(drain(&queue) == [4, 3, 2, 1, 0])
    }

    @Test
    func `jobs of one band leave in the order they were pushed`() {
        var queue = Executor.Job.Priority()
        queue.push(unsafe UnownedJob.mock(10), band: .default)
        queue.push(unsafe UnownedJob.mock(30), band: .initiated)
        queue.push(unsafe UnownedJob.mock(11), band: .default)
        queue.push(unsafe UnownedJob.mock(31), band: .initiated)
        queue.push(unsafe UnownedJob.mock(12), band: .default)
        #expect(drain(&queue) == [30, 31, 10, 11, 12])
    }

    @Test
    func `a lower band is served after the fixed number of pops while a higher band never empties`() throws {
        var queue = try makeQueue(fairness: 3)
        queue.push(unsafe UnownedJob.mock(900), band: .background)
        queue.push(unsafe UnownedJob.mock(901), band: .background)
        var observed: [UInt] = []
        for tag in UInt(0)..<8 {
            queue.push(unsafe UnownedJob.mock(tag), band: .initiated)
            queue.push(unsafe UnownedJob.mock(tag + 100), band: .initiated)
            if let job = queue.pop() { unsafe observed.append(job.tag) }
        }
        #expect(observed == [0, 100, 1, 900, 101, 2, 102, 901])
    }

    @Test
    func `the turn goes to the highest lower band, and below it once that band had its turns`() throws {
        var queue = try makeQueue(fairness: 2)
        for tag in UInt(0)..<20 { queue.push(unsafe UnownedJob.mock(tag), band: .interactive) }
        for tag in UInt(100)..<110 { queue.push(unsafe UnownedJob.mock(tag), band: .default) }
        queue.push(unsafe UnownedJob.mock(900), band: .background)
        var observed: [UInt] = []
        for _ in 0..<9 {
            if let job = queue.pop() { unsafe observed.append(job.tag) }
        }
        #expect(observed == [0, 1, 100, 2, 3, 101, 4, 5, 900])
    }

    @Test
    func `pops made while no lower band waits do not count`() throws {
        var queue = try makeQueue(fairness: 2)
        for tag in UInt(0)..<6 { queue.push(unsafe UnownedJob.mock(tag), band: .interactive) }
        var observed: [UInt] = []
        for _ in 0..<3 {
            if let job = queue.pop() { unsafe observed.append(job.tag) }
        }
        queue.push(unsafe UnownedJob.mock(900), band: .utility)
        observed += drain(&queue)
        #expect(observed == [0, 1, 2, 3, 4, 900, 5])
    }

    @Test
    func `a fairness of one alternates between two bands`() throws {
        var queue = try makeQueue(fairness: 1)
        for tag in UInt(0)..<3 { queue.push(unsafe UnownedJob.mock(tag), band: .initiated) }
        for tag in UInt(100)..<103 { queue.push(unsafe UnownedJob.mock(tag), band: .utility) }
        #expect(drain(&queue) == [0, 100, 1, 101, 2, 102])
    }

    @Test(.hang)
    func `push reads the band from the job's priority`() async {
        let (stream, continuation) = AsyncStream<UnownedJob>.makeStream()
        let capture = Capture(jobs: continuation)
        let recorder = Recorder(executor: capture)
        let low = Task(priority: .background) { await recorder.record(0) }
        let high = Task(priority: .userInitiated) { await recorder.record(1) }

        var queue = Executor.Job.Priority()
        var enqueued = stream.makeAsyncIterator()
        for _ in 0..<2 {
            if let job = await enqueued.next() { queue.push(job) }
        }
        while let job = queue.pop() {
            unsafe job.runSynchronously(on: capture.asUnownedSerialExecutor())
        }
        await low.value
        await high.value
        let order = recorder.order.withLock { $0 }
        #expect(order == [1, 0])
    }
}
