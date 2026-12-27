import Cardinal
import Executor
import Ordinal
import Testing

@Suite
struct `Executor.Affinity Tests` {

    @Test
    func `an affinity keeps its index among its count, up to the last`() {
        for index in UInt(0)..<4 {
            let affinity = Executor.Affinity(index: Ordinal(index), count: Cardinal(UInt(4)))
            #expect(affinity?.index == Ordinal(index))
            #expect(affinity?.count == Cardinal(UInt(4)))
        }
    }

    @Test
    func `an index equal to the count is no affinity`() {
        #expect(Executor.Affinity(index: Ordinal(UInt(4)), count: Cardinal(UInt(4))) == nil)
    }

    @Test
    func `a count of zero has no affinity`() {
        #expect(Executor.Affinity(index: Ordinal(UInt(0)), count: .zero) == nil)
    }
}
