import Cardinal
import Dispatch
import Executor
import Testing

enum `Executor.Hop.Count Tests` {}

extension `Executor.Hop.Count Tests` {

    /// A serial executor the test makes, which counts the jobs it is given.
    final class Counting: SerialExecutor, Sendable {
        let hops = Executor.Hop.Count()
        let queue = DispatchQueue(label: "executor.hop.count.tests")

        func enqueue(_ job: consuming ExecutorJob) {
            hops.record()
            let unowned = UnownedJob(job)
            queue.async { unsafe unowned.runSynchronously(on: self.asUnownedSerialExecutor()) }
        }
    }

    actor Subject {
        let executor: Counting
        var value = 0

        nonisolated var unownedExecutor: UnownedSerialExecutor {
            unsafe executor.asUnownedSerialExecutor()
        }

        init(on executor: Counting) {
            self.executor = executor
        }

        func bump() {
            value += 1
        }

        func run(_ body: @Sendable (isolated Subject) -> Void) {
            body(self)
        }
    }

    actor Other {
        var value = 0

        func bump() {
            value += 1
        }
    }

    @Suite
    struct Unit {

        @Test
        func `a new count is zero`() {
            let hops = Executor.Hop.Count()
            #expect(hops.capture() == 0)
        }

        @Test
        func `record adds one`() {
            let hops = Executor.Hop.Count()
            hops.record()
            hops.record()
            #expect(hops.capture() == 2)
        }

        @Test
        func `since is the difference from an earlier capture`() {
            let hops = Executor.Hop.Count()
            hops.record()
            let earlier = hops.capture()
            hops.record()
            hops.record()
            #expect(hops.since(earlier) == 2)
        }

        @Test
        func `since a later capture is zero`() {
            let hops = Executor.Hop.Count()
            let earlier = Cardinal(5 as UInt)
            #expect(hops.since(earlier) == 0)
        }
    }

    @Suite
    struct Integration {

        @Test
        func `a hop per call is counted once per call`() async {
            let executor = Counting()
            let subject = Subject(on: executor)
            let earlier = executor.hops.capture()
            for _ in 0..<1_000 {
                await subject.bump()
            }
            let hops = executor.hops.since(earlier)
            #expect(hops > 1)
            #expect(hops <= 1_000)
        }

        @Test
        func `a lent body is one hop`() async {
            let executor = Counting()
            let subject = Subject(on: executor)
            let earlier = executor.hops.capture()
            await subject.run { subject in
                for _ in 0..<1_000 { subject.bump() }
            }
            #expect(executor.hops.since(earlier) <= 1)
        }

        @Test
        func `hops onto other actors are not counted`() async {
            let executor = Counting()
            _ = Subject(on: executor)
            await withTaskGroup(of: Void.self) { group in
                for _ in 0..<4 {
                    group.addTask {
                        let other = Other()
                        for _ in 0..<1_000 { await other.bump() }
                    }
                }
            }
            #expect(executor.hops.capture() == 0)
        }
    }
}
