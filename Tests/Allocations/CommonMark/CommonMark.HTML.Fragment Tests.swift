#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        static let fragment = CommonMark.HTML.Fragment(CommonMark.HTML.nodes([CommonMark.Inline.emphasis([.softBreak])]))

        @Test
        func `CommonMark.HTML.Fragment.index(after:) makes no allocation`() {
            Self.record("CommonMark.HTML.Fragment.index(after:)", expected: 0) {
                Benchmark.consume(Self.fragment.index(after: Self.fragment.startIndex))
            }
        }

        @Test
        func `CommonMark.HTML.Fragment.subscript(_:) makes no allocation`() {
            Self.record("CommonMark.HTML.Fragment.subscript(_:)", expected: 0) {
                Benchmark.consume(Self.fragment[Self.fragment.startIndex])
            }
        }
    }
#endif
