#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        // CEILING: A passage keeps its bytes in an array.
        @Test
        func `CommonMark.Extension.Passage.append(_:) keeps the bytes`() {
            Self.record("CommonMark.Extension.Passage.append(_:)", expected: 1) {
                var passage = CommonMark.Extension.Passage()
                passage.append(CommonMark.Extension.Line(Self.bytes.span))
                Benchmark.consume(passage)
            }
        }
    }
#endif
