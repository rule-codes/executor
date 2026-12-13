public import _Concurrency

extension UnownedJob {

    @unsafe
    @inlinable
    public static func mock(_ tag: UInt) -> UnownedJob {
        unsafe unsafeBitCast(tag &+ 1, to: UnownedJob.self)
    }

    @unsafe
    @inlinable
    public var tag: UInt {
        unsafe unsafeBitCast(self, to: UInt.self) &- 1
    }
}
