public import _Concurrency

extension UnownedJob {

    /// A job that is never run, told apart from others by `tag`.
    @unsafe
    @inlinable
    public static func mock(_ tag: UInt) -> UnownedJob {
        unsafe unsafeBitCast(tag &+ 1, to: UnownedJob.self)
    }

    @available(*, deprecated, message: "rewrite: mock(UInt($0))")
    @unsafe
    @inlinable
    public static func mock(_ tag: Int) -> UnownedJob {
        unsafe mock(UInt(tag))
    }

    /// The tag `mock(_:)` gave this job.
    @unsafe
    @inlinable
    public var tag: UInt {
        unsafe unsafeBitCast(self, to: UInt.self) &- 1
    }
}
