import CommonMark
import CommonMark_Test_Support
import Testing

@Suite
struct `CommonMark.Inline.Laws Tests` {
    typealias Laws = CommonMark.Inline.Laws
    typealias Struck = CommonMark.Extension.Struck
}

private struct Mention: CommonMark.Inline.Extension {
    var id: Int
    var plainText: String

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }

    func hash(into hasher: inout Hasher) { hasher.combine(plainText) }
}

extension `CommonMark.Inline.Laws Tests` {
    @Test
    func `an inline compared by what it holds keeps every law`() {
        let struck = Struck(content: [.text("a"), .emphasis([.text("b")])])
        for other in [struck, Struck(content: [.text("ab")]), Struck(content: [])] {
            #expect(Laws.equality(struck, other))
            #expect(Laws.text(of: struck, followsEqualityWith: other))
        }
    }

    @Test
    func `equal inlines that read or hash apart break the laws`() {
        let old = Mention(id: 1, plainText: "a")
        let new = Mention(id: 1, plainText: "b")
        #expect(!Laws.text(of: old, followsEqualityWith: new))
        #expect(!Laws.equality(old, new))
    }
}
