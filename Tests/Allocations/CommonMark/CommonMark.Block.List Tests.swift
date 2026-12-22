#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import CommonMark
    import Testing

    extension Allocations {
        @Test
        func `CommonMark.Block.List.init(kind:isTight:items:) makes no allocation`() {
            Self.record("CommonMark.Block.List.init(kind:isTight:items:)", expected: 0) {
                Benchmark.consume(CommonMark.Block.List(kind: .bullet, isTight: true, items: []))
            }
        }
    }
#endif
