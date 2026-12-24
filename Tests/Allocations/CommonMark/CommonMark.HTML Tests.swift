#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        static let blocks: [CommonMark.Block] = [.thematicBreak]
        static let inlines: [CommonMark.Inline] = [.softBreak]

        // CEILING: The blocks become the nodes of a document, which become the nodes of the HTML.
        @Test
        func `CommonMark.HTML.nodes(_:) of blocks allocates the document and the HTML`() {
            Self.record("CommonMark.HTML.nodes(_: [CommonMark.Block])", expected: 2) {
                Benchmark.consume(CommonMark.HTML.nodes(Self.blocks))
            }
        }

        // CEILING: The inlines become the nodes of a document, which become the nodes of the HTML.
        @Test
        func `CommonMark.HTML.nodes(_:) of inlines allocates the document and the HTML`() {
            Self.record("CommonMark.HTML.nodes(_: [CommonMark.Inline])", expected: 2) {
                Benchmark.consume(CommonMark.HTML.nodes(Self.inlines))
            }
        }
    }
#endif
