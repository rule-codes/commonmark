#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        static let extent = CommonMark.Parser().located("a").extents[0]

        @Test
        func `CommonMark.Extent.init(_:children:) makes no allocation`() {
            Self.record("CommonMark.Extent.init(_:children:)", expected: 0) {
                Benchmark.consume(CommonMark.Extent(Self.extent.range))
            }
        }
    }
#endif
