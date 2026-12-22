public import Cardinal
public import Ordinal

extension Executor {

    @frozen public struct Affinity: Sendable, Equatable {

        public let index: Ordinal

        public let count: Cardinal

        public init(index: Ordinal, count: Cardinal) {
            precondition(count > .zero)
            precondition(index < Ordinal(count))
            self.index = index
            self.count = count
        }
    }
}

extension Executor.Affinity: Swift.Hashable {}
