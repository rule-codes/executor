extension Executor {

    // UNFROZEN: the lifecycle may gain a state, such as starting or paused
    public enum Runtime: Sendable, Equatable {

        case running

        case draining

        case terminated
    }
}
