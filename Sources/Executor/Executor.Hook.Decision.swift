extension Executor.Hook {

    @frozen public enum Decision: Sendable, Equatable {

        case pass

        case taken
    }
}
