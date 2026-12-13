public import Cardinal
public import Ordinal

extension Executor {

    @frozen public struct Affinity: Sendable, Equatable {

        public let index: Ordinal

        public let count: Cardinal

        public init(index: Ordinal, count: Cardinal) {
            precondition(count > .zero, "Executor.Affinity: count must be positive")
            precondition(index < Ordinal(count), "Executor.Affinity: index out of range")
            self.index = index
            self.count = count
        }
    }
}
