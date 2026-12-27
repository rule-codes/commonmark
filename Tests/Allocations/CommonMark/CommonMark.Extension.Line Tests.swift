#if (os(macOS) || os(Linux)) && !DEBUG
    import ASCII
    import Benchmark
    import CommonMark
    import Testing
    import Text

    extension Allocations {
        static let bytes = [Byte](utf8: "ab")

        @Test
        func `CommonMark.Extension.Line.init(_:at:) makes no allocation`() {
            Self.record("CommonMark.Extension.Line.init(_:at:)", expected: 0) {
                Benchmark.consume(CommonMark.Extension.Line(Self.bytes.span, at: .zero).bytes.count)
            }
        }

        @Test
        func `CommonMark.Extension.Line.range(of:) makes no allocation`() {
            Self.record("CommonMark.Extension.Line.range(of:)", expected: 0) {
                Benchmark.consume(CommonMark.Extension.Line(Self.bytes.span, at: .zero).range(of: 0..<1))
            }
        }

        @Test
        func `CommonMark.Extension.Line.part(_:) makes no allocation`() {
            Self.record("CommonMark.Extension.Line.part(_:)", expected: 0) {
                Benchmark.consume(CommonMark.Extension.Line(Self.bytes.span, at: .zero).part(0..<1)?.bytes.count)
            }
        }
    }
#endif
