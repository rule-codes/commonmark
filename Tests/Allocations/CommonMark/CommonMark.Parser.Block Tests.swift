#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        struct Rule: CommonMark.Parser.Block {
            var isContainer: Bool { false }
            var acceptsLines: Bool { false }
            var isInterruptible: Bool { false }

            mutating func `continue`(_ line: inout CommonMark.Parser.Line) -> CommonMark.Parser.Continuation {
                .unmatched
            }

            mutating func add(_ line: CommonMark.Parser.Line) {}

            func finish(
                _ blocks: [CommonMark.Block],
                inlines: (String) -> [CommonMark.Inline]
            ) -> CommonMark.Block {
                .thematicBreak
            }
        }

        @Test
        func `CommonMark.Parser.Block.closes(_:) makes no allocation`() {
            Self.record("CommonMark.Parser.Block.closes(_:)", expected: 0) { Benchmark.consume(Rule().closes(Self.line)) }
        }

        @Test
        func `CommonMark.Parser.Opening.init(block:takesLastParagraphLine:) makes no allocation`() {
            Self.record("CommonMark.Parser.Opening.init(block:takesLastParagraphLine:)", expected: 0) {
                Benchmark.consume(CommonMark.Parser.Opening(block: Rule(), takesLastParagraphLine: true))
            }
        }

        @Test
        func `CommonMark.Block.List.init(kind:isTight:items:) makes no allocation`() {
            Self.record("CommonMark.Block.List.init(kind:isTight:items:)", expected: 0) {
                Benchmark.consume(CommonMark.Block.List(kind: .bullet, isTight: true, items: []))
            }
        }
    }
#endif
