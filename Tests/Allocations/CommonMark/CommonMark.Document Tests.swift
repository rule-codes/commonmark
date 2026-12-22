#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        static let paragraph = CommonMark.Document([.paragraph(end: 2), .text("a")])

        @Test
        func `CommonMark.Document.init(html:) allocates its nodes`() {
            Self.record("CommonMark.Document.init(html:)", expected: 1) {
                Benchmark.consume(CommonMark.Document(html: "a"))
            }
        }

        @Test
        func `CommonMark.Document.init(blocks:) allocates its nodes`() {
            Self.record("CommonMark.Document.init(blocks:)", expected: 1) {
                Benchmark.consume(CommonMark.Document(blocks: [.thematicBreak]))
            }
        }

        @Test
        func `CommonMark.Document.blocks allocates a paragraph, its text and the array of each`() {
            Self.record("CommonMark.Document.blocks", expected: 4) {
                Benchmark.consume(Self.paragraph.blocks)
            }
        }
    }
#endif
