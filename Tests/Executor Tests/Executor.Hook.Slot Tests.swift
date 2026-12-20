import Executor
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
