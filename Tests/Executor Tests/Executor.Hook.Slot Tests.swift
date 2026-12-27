import Executor
import Executor_Shims
import Synchronization
import Testing

enum `Executor.Hook.Slot Tests` {}

extension `Executor.Hook.Slot Tests` {

    enum Marker {
        @TaskLocal static var scope: UInt = 0
    }

    final class Seen: Sendable {
        let count = Atomic<Int>(0)
        let scope: UInt

        init(scope: UInt) {
            self.scope = scope
        }

        func interceptor(_ decision: Executor.Hook.Decision) -> Executor.Hook.Interceptor {
            Executor.Hook.Interceptor { job in
                guard Marker.scope == self.scope else { return .pass }
                self.count.add(1, ordering: .relaxed)
                if decision == .taken { MainActor.shared.enqueue(job) }
                return decision
            }
        }

        var value: Int {
            count.load(ordering: .relaxed)
        }
    }

    static let scopes = Atomic<UInt>(1)

    static func scope() -> UInt {
        scopes.add(1, ordering: .relaxed).newValue
    }

    @Suite
    struct Unit {

        @Test
        func `the global slot is available`() {
            #expect(Executor.Hook.Slot.global.isAvailable)
        }

        @Test
        func `intercept returns what its body returns`() {
            let value = Executor.Hook.Slot.global.intercept(
                with: Executor.Hook.Interceptor { _ in .pass }
            ) { 7 }
            #expect(value == 7)
        }
    }

    @Suite
    struct Integration {

        @Test(.timeLimit(.minutes(1)))
        func `an interceptor sees the creation of a task the test makes`() async {
            let scope = `Executor.Hook.Slot Tests`.scope()
            let seen = Seen(scope: scope)
            await Marker.$scope.withValue(scope) {
                await Executor.Hook.Slot.global.intercept(with: seen.interceptor(.pass)) {
                    await Task.detached {}.value
                }
            }
            #expect(seen.value == 1)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a removed interceptor sees nothing`() async {
            let scope = `Executor.Hook.Slot Tests`.scope()
            let seen = Seen(scope: scope)
            await Marker.$scope.withValue(scope) {
                Executor.Hook.Slot.global.intercept(with: seen.interceptor(.pass)) {}
                await Task.detached {}.value
            }
            #expect(seen.value == 0)
        }

        private static func detachedAfterIntercepting(_ interceptor: Executor.Hook.Interceptor) -> Task<Void, Never> {
            Executor.Hook.Slot.global.intercept(with: interceptor) {}
            return Task.detached {}
        }

        @Test(.timeLimit(.minutes(1)))
        func `an interceptor of a synchronous body sees nothing after it`() async {
            let scope = `Executor.Hook.Slot Tests`.scope()
            let seen = Seen(scope: scope)
            await Marker.$scope.withValue(scope) {
                await Self.detachedAfterIntercepting(seen.interceptor(.pass)).value
            }
            #expect(seen.value == 0)
        }

        private static let earlier = Atomic<Int>(0)

        @Test(.timeLimit(.minutes(1)))
        func `a hook set before the first interceptor still gets each passed job, and is back after the last`() async {
            await #expect(processExitsWith: .success) {
                typealias Original = @convention(thin) (UnownedJob) -> Void
                let hook: @convention(thin) (UnownedJob, Original) -> Void = { job, original in
                    Integration.earlier.add(1, ordering: .sequentiallyConsistent)
                    original(job)
                }
                let word = unsafe UnsafeMutableRawPointer(bitPattern: unsafeBitCast(hook, to: UInt.self))
                _ = unsafe swift_executor_hook_exchange_v1(swift_executor_hook_global_v1(), word)

                await Executor.Hook.Slot.global.intercept(with: Executor.Hook.Interceptor { _ in .pass }) {
                    let before = Integration.earlier.load(ordering: .sequentiallyConsistent)
                    await Task.detached {}.value
                    precondition(Integration.earlier.load(ordering: .sequentiallyConsistent) > before)
                }
                precondition(unsafe swift_executor_hook_exchange_v1(swift_executor_hook_global_v1(), nil) == word)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `an installed interceptor sees tasks until its registration is removed`() async {
            let scope = `Executor.Hook.Slot Tests`.scope()
            let seen = Seen(scope: scope)
            await Marker.$scope.withValue(scope) {
                let registration = Executor.Hook.Slot.global.install(seen.interceptor(.pass))
                await Task.detached {}.value
                registration.remove()
                await Task.detached {}.value
            }
            #expect(seen.value == 1)
        }

        @Test(.timeLimit(.minutes(1)))
        func `the newest interceptor runs first and a taken job reaches no other`() async {
            let scope = `Executor.Hook.Slot Tests`.scope()
            let older = Seen(scope: scope)
            let newer = Seen(scope: scope)
            let ran = await Marker.$scope.withValue(scope) {
                await Executor.Hook.Slot.global.intercept(with: older.interceptor(.pass)) {
                    await Executor.Hook.Slot.global.intercept(with: newer.interceptor(.taken)) {
                        await Task.detached { true }.value
                    }
                }
            }
            #expect(ran)
            #expect(newer.value == 1)
            #expect(older.value == 0)
        }
    }
}
