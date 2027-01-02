import ASCII
import Cardinal
import CommonMark
import CommonMark_Test_Support
import Synchronization
import Testing

@Suite
struct `CommonMark.Extension.Laws Tests` {
    typealias Laws = CommonMark.Extension.Laws
    typealias Fixture = CommonMark.Extension.Fixture
}

private struct Emphatic: CommonMark.Extension.Delimiter {
    var character: Byte { .ascii.asterisk }

    func accepts(run count: Cardinal) -> Bool { true }

    func pairs(opener: Cardinal, closer: Cardinal) -> Cardinal? { min(opener, closer) }

    func node(
        _ content: CommonMark.Located<[CommonMark.Inline]>,
        characters: Cardinal
    ) -> CommonMark.Located<CommonMark.Inline> {
        .init(.extension(CommonMark.Extension.Struck(content: content.value)), extents: content.extents)
    }
}

private final class Hoarding: CommonMark.Extension.Start {
    let lines = Mutex<[String]>([])

    func open(
        _ line: CommonMark.Extension.Line,
        after paragraph: CommonMark.Extension.Line,
        in place: CommonMark.Extension.Place
    ) -> CommonMark.Extension.Match<Int>? {
        lines.withLock { $0 = [] }
        return .init(state: 0, content: .lines)
    }

    func read(_ line: CommonMark.Extension.Line, into state: inout Int) -> CommonMark.Extension.Content {
        let text = CommonMark.Extension.Fixture.string(line.bytes)
        lines.withLock { $0.append(text) }
        return .lines
    }

    func finish(
        _ state: Int,
        blocks: CommonMark.Located<[CommonMark.Block]>,
        inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
    ) -> CommonMark.Located<CommonMark.Block> {
        .init(.html(lines.withLock { $0.joined(separator: "\n") }))
    }
}

private final class Alternating: CommonMark.Extension.Start {
    let isNext = Mutex(true)

    func open(
        _ line: CommonMark.Extension.Line,
        after paragraph: CommonMark.Extension.Line,
        in place: CommonMark.Extension.Place
    ) -> CommonMark.Extension.Match<Int>? {
        let opens = isNext.withLock { next in
            defer { next.toggle() }
            return next
        }
        return opens ? .init(state: 0, content: .none) : nil
    }

    func read(_ line: CommonMark.Extension.Line, into state: inout Int) -> CommonMark.Extension.Content { .none }

    func finish(
        _ state: Int,
        blocks: CommonMark.Located<[CommonMark.Block]>,
        inlines: (CommonMark.Extension.Passage) -> CommonMark.Located<[CommonMark.Inline]>
    ) -> CommonMark.Located<CommonMark.Block> { .init(.thematicBreak) }
}

extension `CommonMark.Extension.Laws Tests` {
    @Test
    func `a delimiter of two characters keeps every law`() {
        let strike = CommonMark.Extension.Strike()
        let counts: [Cardinal] = [1, 2, 3, 4]
        for opener in counts {
            for closer in counts { #expect(Laws.pairs(strike, opener: opener, closer: closer)) }
            #expect(Laws.encloses(strike, run: opener))
        }
    }

    @Test
    func `a delimiter that pairs none or more than a run holds breaks pairs`() {
        #expect(!Laws.pairs(CommonMark.Extension.Pair(count: Cardinal.zero), opener: 2, closer: 2))
        #expect(!Laws.pairs(CommonMark.Extension.Pair(count: 3), opener: 3, closer: 2))
        #expect(!Laws.pairs(CommonMark.Extension.Pair(count: 3), opener: 2, closer: 3))
        #expect(Laws.pairs(CommonMark.Extension.Pair(count: 2), opener: 2, closer: 3))
    }

    @Test
    func `a delimiter of a character CommonMark reads itself breaks encloses`() {
        #expect(!Laws.encloses(Emphatic(), run: 1))
    }

    @Test(arguments: [
        Fixture(mark: .ascii.commercialAt, content: .none, length: 1),
        Fixture(mark: .ascii.commercialAt, content: .lines),
        Fixture(mark: .ascii.commercialAt, content: .text, readsLines: true),
        Fixture(mark: .ascii.commercialAt, content: .blocks(closing: .ascii.rightCurlyBracket), paragraph: .taken),
    ])
    func `a start that keeps its lines in its state keeps every law`(_ start: Fixture) {
        #expect(Laws.opens(start, within: "@ a", after: "b"))
        #expect(Laws.opens(start, within: "a", in: .quote))
        #expect(Laws.separates(start, ["@", "a", "b"], from: ["@", "c"]))
    }

    @Test
    func `a start that takes more than its line breaks opens`() {
        #expect(!Laws.opens(Fixture(mark: .ascii.commercialAt, content: .none, length: 4), within: "@ a"))
    }

    @Test
    func `a start that answers the same line in two ways breaks opens`() {
        #expect(!Laws.opens(Alternating(), within: "@"))
    }

    @Test
    func `a start that keeps the lines of a block in itself breaks separates`() {
        #expect(!Laws.separates(Hoarding(), ["@", "a"], from: ["@", "b"]))
    }
}
