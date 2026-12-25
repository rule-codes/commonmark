#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        static let paragraph = CommonMark.Document([.paragraph(end: 2), .text("a")])
        static let place = CommonMark.Parser().located("***")

        @Test
        func `CommonMark.Document.init(blocks:) allocates its nodes`() {
            Self.record("CommonMark.Document.init(blocks:)", expected: 1) {
                Benchmark.consume(CommonMark.Document(blocks: [.thematicBreak]))
            }
        }

        // CEILING: The blocks and the paragraph's inlines are an array each.
        @Test
        func `CommonMark.Document.blocks allocates the blocks and a paragraph's inlines`() {
            Self.record("CommonMark.Document.blocks", expected: 2) {
                Benchmark.consume(Self.paragraph.blocks)
            }
        }

        // CEILING: The blocks and their extents are an array each.
        @Test
        func `CommonMark.Document.located allocates the blocks and their extents`() {
            Self.record("CommonMark.Document.located", expected: 2) {
                Benchmark.consume(Self.place.located)
            }
        }
    }
#endif
