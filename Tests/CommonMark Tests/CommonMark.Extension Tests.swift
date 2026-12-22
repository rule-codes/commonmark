import ASCII
import CommonMark
import Testing

@Suite
struct `CommonMark.Extension Tests` {
    typealias Box = CommonMark.Extension.Box
    typealias Fixture = CommonMark.Extension.Fixture

    static func paragraph(_ text: String) -> CommonMark.Block { .paragraph([.text(text)]) }

    @Test
    func `a block with no content ends with its line, and the rest of the line is parsed`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .none, length: 1)
        #expect(CommonMark.Extension.blocks("@ a\nb\n", start) == [.extension(Box()), .paragraph([.text("a"), .softBreak, .text("b")])])
    }

    @Test
    func `lines are read until the block asks for something else`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .lines)
        #expect(
            CommonMark.Extension.blocks("@\n  a\n\n# b\nend\nc\n", start)
                == [.extension(Box(lines: ["a", "", "# b", "end"])), Self.paragraph("c")]
        )
    }

    @Test
    func `text ends at a blank line and at the start of another block`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .text)
        #expect(CommonMark.Extension.blocks("@\na\n\nb\n", start) == [.extension(Box(lines: ["a"])), Self.paragraph("b")])
        #expect(CommonMark.Extension.blocks("@\na\n***\n", start) == [.extension(Box(lines: ["a"])), .thematicBreak])
    }

    @Test
    func `blocks end at the closing byte and lose the indentation of their first line`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .blocks(closing: .ascii.rightCurlyBracket))
        #expect(
            CommonMark.Extension.blocks("@\n    a\n\n    > b\n}\nc\n", start)
                == [.extension(Box(blocks: [Self.paragraph("a"), .quote([Self.paragraph("b")])])), Self.paragraph("c")]
        )
    }

    @Test
    func `a start sees the last line of the open paragraph and takes it`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .none, paragraph: .taken)
        #expect(
            CommonMark.Extension.blocks("a\n  b\n@\nc\n", start)
                == [Self.paragraph("a"), .extension(Box(paragraph: "b")), Self.paragraph("c")]
        )
        #expect(
            CommonMark.Extension.blocks("> a\r\n> b\r\n> @\r\n", start)
                == [.quote([Self.paragraph("a"), .extension(Box(paragraph: "b"))])]
        )
    }

    @Test
    func `a start is asked with the place of the block it would open`() {
        let empty = Fixture(mark: .ascii.commercialAt, content: .none, places: { $0 == .item(isEmpty: true) })
        #expect(CommonMark.Extension.blocks("@\n", empty) == [Self.paragraph("@")])
        #expect(
            CommonMark.Extension.blocks("- @\n", empty)
                == [.list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [.extension(Box())])]))]
        )
        let own = Fixture(
            mark: .ascii.commercialAt,
            content: .blocks(closing: .ascii.rightCurlyBracket),
            places: { $0 == .document || $0 == .own }
        )
        let other = Fixture(mark: .ascii.plusSign, content: .blocks(closing: .ascii.rightCurlyBracket))
        #expect(CommonMark.Extension.blocks("@\n@\n}\n}\n", own, other) == [.extension(Box(blocks: [.extension(Box())]))])
        #expect(CommonMark.Extension.blocks("+\n@\n}\n", own, other) == [.extension(Box(blocks: [Self.paragraph("@")]))])
    }

    @Test
    func `a line indented as code opens no block`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .none)
        #expect(CommonMark.Extension.blocks("    @\n", start) == [.code(.init(info: nil, text: "@\n"))])
    }

    @Test
    func `a block reads the text of its lines as inlines`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .text, readsLines: true)
        #expect(
            CommonMark.Extension.blocks("@\n*a*\nb\n", start)
                == [.paragraph([.emphasis([.text("a")]), .softBreak, .text("b")])]
        )
    }

    @Test
    func `a delimiter turns the text between its runs into its node`() {
        var parser = CommonMark.Parser()
        parser.delimiters = [CommonMark.Extension.Strike()]
        let blocks = CommonMark.Document(parser.parse("a ~~*b* c~~ d\n")).blocks
        let struck = CommonMark.Extension.Struck(content: [.emphasis([.text("b")]), .text(" c")])
        #expect(blocks == [.paragraph([.text("a "), .extension(struck), .text(" d")])])
        #expect(CommonMark.Document(blocks: blocks).plainText == "a b c d")
    }
}
