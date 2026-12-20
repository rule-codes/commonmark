#if (os(macOS) || os(Linux)) && !DEBUG
    import ASCII
    import Benchmark
    import Cardinal
    import CommonMark
    import Testing

    extension Allocations {
        static let line: CommonMark.Parser.Line = {
            var line = CommonMark.Parser.Line(bytes: [Byte](utf8: "  \ta b\n"))
            line.findNextNonspace()
            return line
        }()

        @Test
        func `CommonMark.Parser.Line.isIndented makes no allocation`() {
            Self.record("CommonMark.Parser.Line.isIndented", expected: 0) { Benchmark.consume(Self.line.isIndented) }
        }

        @Test
        func `CommonMark.Parser.Line.byte(at:) makes no allocation`() {
            Self.record("CommonMark.Parser.Line.byte(at:)", expected: 0) { Benchmark.consume(Self.line.byte(at: Cardinal(3))) }
        }

        @Test
        func `CommonMark.Parser.Line.remainder makes no allocation`() {
            Self.record("CommonMark.Parser.Line.remainder", expected: 0) { Benchmark.consume(Self.line.remainder) }
        }

        @Test
        func `CommonMark.Parser.Line.content makes no allocation`() {
            Self.record("CommonMark.Parser.Line.content", expected: 0) { Benchmark.consume(Self.line.content) }
        }

        @Test
        func `CommonMark.Parser.Line.advance(by:in:) makes no allocation`() {
            Self.record("CommonMark.Parser.Line.advance(by:in:)", expected: 0) {
                var line = Self.line
                line.advance(by: Cardinal(3), in: .columns)
                Benchmark.consume(line)
            }
        }

        @Test
        func `CommonMark.Parser.Line.advanceToNextNonspace() makes no allocation`() {
            Self.record("CommonMark.Parser.Line.advanceToNextNonspace()", expected: 0) {
                var line = Self.line
                line.advanceToNextNonspace()
                Benchmark.consume(line)
            }
        }

        @Test
        func `CommonMark.Parser.Line.advanceToEnd() makes no allocation`() {
            Self.record("CommonMark.Parser.Line.advanceToEnd()", expected: 0) {
                var line = Self.line
                line.advanceToEnd()
                Benchmark.consume(line)
            }
        }

        @Test
        func `CommonMark.Parser.Line.findNextNonspace() makes no allocation`() {
            Self.record("CommonMark.Parser.Line.findNextNonspace()", expected: 0) {
                var line = Self.line
                line.findNextNonspace()
                Benchmark.consume(line)
            }
        }
    }
#endif
