public import Cardinal
public import Ordinal

extension Executor {

    /// The position of one executor among `count` executors that share work.
    public struct Affinity: Sendable, Equatable {

        public let index: Ordinal

        public let count: Cardinal

        public init(index: Ordinal, count: Cardinal) {
            precondition(count > .zero, "Executor.Affinity: count must be positive")
            precondition(index < Ordinal(count), "Executor.Affinity: index out of range")
            self.index = index
            self.count = count
        }

        @available(*, deprecated, message: "rewrite: Executor.Affinity(index: Ordinal(UInt($0)), count: Cardinal(UInt($1)))")
        public init(index: Int, count: Int) {
            precondition(count > 0, "Executor.Affinity: count must be positive")
            precondition((0..<count).contains(index), "Executor.Affinity: index out of range")
            self.init(index: Ordinal(UInt(index)), count: Cardinal(UInt(count)))
        }
    }
}
