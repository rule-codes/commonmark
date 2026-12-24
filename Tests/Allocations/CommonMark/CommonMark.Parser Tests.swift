#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        // CEILING: The document keeps its nodes, their extents and its line starts, each in an array.
        @Test
        func `CommonMark.Parser.located(_:) allocates the nodes, their extents and the line starts`() {
            Self.record("CommonMark.Parser.located(_:)", expected: 4) {
                Benchmark.consume(CommonMark.Parser().located("a"))
            }
        }

        @Test
        func `CommonMark.Parser.extent(of:of:in:) makes no allocation`() {
            Self.record("CommonMark.Parser.extent(of:of:in:)", expected: 0) {
                Benchmark.consume(CommonMark.Parser().extent(of: 0..<1, of: Self.extent, in: "a"))
            }
        }
    }
#endif
