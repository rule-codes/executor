import Cardinal
import Executor
import Ordinal
import Testing

@Suite
struct `Executor.Affinity Tests` {

    @Test
    func `an affinity keeps its index among its count, up to the last`() {
        let last = Executor.Affinity(index: Ordinal(UInt(3)), count: Cardinal(UInt(4)))
        #expect(last.index == Ordinal(UInt(3)))
        #expect(last.count == Cardinal(UInt(4)))
    }

    @Test
    func `an index equal to the count traps`() async {
        await #expect(processExitsWith: .failure) {
            _ = Executor.Affinity(index: Ordinal(UInt(4)), count: Cardinal(UInt(4)))
        }
    }

    @Test
    func `a count of zero traps`() async {
        await #expect(processExitsWith: .failure) {
            _ = Executor.Affinity(index: Ordinal(UInt(0)), count: .zero)
        }
    }
}
