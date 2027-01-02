import CommonMark
import CommonMark_Test_Support
import Testing

@Suite
struct `CommonMark.Block.Laws Tests` {
    typealias Laws = CommonMark.Block.Laws
    typealias Box = CommonMark.Extension.Box
}

private struct Measure: CommonMark.Block.Extension {
    var width: Double
}

private struct Loose: CommonMark.Block.Extension {
    var name: String

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.name.lowercased() == rhs.name.lowercased() }

    func hash(into hasher: inout Hasher) { hasher.combine(name) }
}

extension `CommonMark.Block.Laws Tests` {
    @Test
    func `a block compared by what it holds keeps equality`() {
        let box = Box(lines: ["a"], blocks: [.extension(Box())])
        #expect(Laws.equality(box, Box(lines: ["a"], blocks: [.extension(Box())])))
        #expect(Laws.equality(box, Box(lines: ["a"])))
    }

    @Test
    func `a block that is not equal to itself breaks equality`() {
        #expect(Laws.equality(Measure(width: 1), Measure(width: 2)))
        #expect(!Laws.equality(Measure(width: .nan), Measure(width: .nan)))
    }

    @Test
    func `equal blocks that hash apart break equality`() {
        #expect(!Laws.equality(Loose(name: "a"), Loose(name: "A")))
    }
}
