import Executor
import Executor_Test_Support
import Standard_Library_Extensions_Test_Support
import Testing

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    import _Concurrency
#else
    @_spi(ExperimentalCustomExecutors) import _Concurrency
#endif

private final class Capture: SerialExecutor {
    let jobs: AsyncStream<UnownedJob>.Continuation

    init(jobs: AsyncStream<UnownedJob>.Continuation) { self.jobs = jobs }

    func enqueue(_ job: consuming ExecutorJob) {
        jobs.yield(UnownedJob(job))
    }
}

private actor Subject {
    nonisolated let executor: Capture
    var value = 0

    init(executor: Capture) { self.executor = executor }

    nonisolated var unownedExecutor: UnownedSerialExecutor { unsafe executor.asUnownedSerialExecutor() }

    func increment() -> Int {
        value += 1
        return value
    }
}

@Suite(.hang)
struct `Executor.Job.Link Tests` {

    @Test
    func `a link is kept in the job's first private word, and the job still runs`() async throws {
        let (stream, continuation) = AsyncStream<UnownedJob>.makeStream()
        let capture = Capture(jobs: continuation)
        let subject = Subject(executor: capture)
        let task = Task { await subject.increment() }
        var jobs = stream.makeAsyncIterator()
        let job = try #require(await jobs.next())

        let link = Executor.Job.Link(job)
        link.link = 0x1234
        #expect(link.link == 0x1234)
        #expect(Executor.Job.Link(word: link.word).link == 0x1234)
        #if !(os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS))
            let first = ExecutorJob(job).withUnsafeExecutorPrivateData { unsafe $0.load(as: UInt.self) }
            #expect(first == 0x1234)
        #endif

        unsafe job.runSynchronously(on: capture.asUnownedSerialExecutor())
        #expect(await task.value == 1)
    }

    @Test
    func `the word of a job that no runtime aligned traps`() async {
        await #expect(processExitsWith: .failure) {
            _ = Executor.Job.Link(unsafe UnownedJob.mock(4)).word
        }
        let aligned = Executor.Job.Link(unsafe UnownedJob.mock(3))
        #expect(unsafe Executor.Job.Link(word: aligned.word).job.tag == 3)
    }
}
