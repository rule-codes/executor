public import Stack_Atomic

extension Executor.Job {

    public typealias Inbox = __StackAtomic<Executor.Job.Link>
}
