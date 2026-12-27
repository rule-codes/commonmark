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

    @Test
    func `a delimiter pairs at least one character and at most what both runs hold`() {
        func inlines(_ markdown: String, pairing count: Cardinal?) -> [CommonMark.Block] {
            var parser = CommonMark.Parser()
            parser.delimiters = [CommonMark.Extension.Pair(count: count)]
            return CommonMark.Document(parser.parse(markdown)).blocks
        }
        let struck = CommonMark.Extension.Struck(content: [.text("a")])
        #expect(inlines("~~a~~", pairing: 2) == [.paragraph([.extension(struck)])])
        #expect(inlines("~~a~~~", pairing: 2) == [.paragraph([.extension(struck), .text("~")])])
        #expect(inlines("~~a~~", pairing: nil) == [Self.paragraph("~~a~~")])
        #expect(inlines("~~a~~", pairing: Cardinal.zero) == [Self.paragraph("~~a~~")])
        #expect(inlines("~~a~~", pairing: 3) == [Self.paragraph("~~a~~")])
        #expect(inlines("b ~~~a~~", pairing: 3) == [Self.paragraph("b ~~~a~~")])
        #expect(inlines("~~a~~", pairing: Cardinal(UInt.max)) == [Self.paragraph("~~a~~")])
    }

    static func inlines(_ bytes: [Byte]) -> [CommonMark.Inline] {
        var parser = CommonMark.Parser()
        parser.starts = [CommonMark.Extension.Reading(passages: [bytes])]
        guard case .paragraph(let content) = CommonMark.Document(parser.parse("@")).blocks.first else { return [] }
        return content
    }

    @Test
    func `a passage may indent its lines and hold blank ones`() {
        #expect(Self.inlines([Byte](utf8: "a\\\n b")) == [.text("a"), .lineBreak, .text("b")])
        #expect(Self.inlines([Byte](utf8: "<a\n b>")) == [.html("<a\n b>")])
        #expect(Self.inlines([Byte](utf8: "<a\n\nb>")) == [.text("<a"), .softBreak, .softBreak, .text("b>")])
        #expect(Self.inlines([Byte](utf8: " \n")).isEmpty)
    }

    @Test
    func `a passage may cut a character`() {
        #expect(Self.inlines([.ascii.asterisk, Byte(bitPattern: 0xF0), Byte(bitPattern: 0x9F)]) == [.text("*\u{FFFD}")])
        #expect(Self.inlines([Byte(bitPattern: 0x9F), .ascii.asterisk]) == [.text("\u{FFFD}*")])
    }

    @Test
    func `a delimiter leaves the runs it does not accept`() {
        var parser = CommonMark.Parser()
        parser.delimiters = [CommonMark.Extension.Strike()]
        #expect(CommonMark.Document(parser.parse("~a~")).blocks == [Self.paragraph("~a~")])
    }

    @Test
    func `a closing byte ends the block and all that is open in it, but not in code or HTML`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .blocks(closing: .ascii.rightCurlyBracket))
        #expect(
            CommonMark.Extension.blocks("@\n[a]: /b\n  }\n[a]", start)
                == [.extension(Box()), .paragraph([.link(.init(destination: "/b", title: nil, content: [.text("a")]))])]
        )
        #expect(
            CommonMark.Extension.blocks("@\n```\n}\n```\n}\n", start)
                == [.extension(Box(blocks: [.code(.init(info: nil, text: "}\n"))]))]
        )
        #expect(CommonMark.Extension.blocks("@\n<!--\n}\n-->\n}\n", start) == [.extension(Box(blocks: [.html("<!--\n}\n-->")]))])
    }

    @Test
    func `the rest of the line that opens blocks is their first line`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .blocks(closing: .ascii.rightCurlyBracket), length: 1)
        let list = CommonMark.Block.list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [Self.paragraph("a")])]))
        #expect(CommonMark.Extension.blocks("@ - a\n}\n", start) == [.extension(Box(blocks: [list]))])
    }

    @Test
    func `a start that takes a line leaves the definitions and the blocks before it`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .none, length: 1, paragraph: .taken)
        #expect(CommonMark.Extension.blocks("***\n[a]: /b\nc\n@ > d\n", start) == [.thematicBreak, .extension(Box(paragraph: "c")), Self.paragraph("> d")])
        #expect(
            CommonMark.Extension.blocks("***\na\nb\n@\n", start)
                == [.thematicBreak, Self.paragraph("a"), .extension(Box(paragraph: "b"))]
        )
    }

    @Test
    func `a start that takes a line keeps it from being a heading or a break`() {
        let start = Fixture(mark: .ascii.hyphen, content: .none, paragraph: .taken)
        #expect(CommonMark.Extension.blocks("a\n---\n", start) == [.extension(Box(paragraph: "a"))])
        let stars = Fixture(mark: .ascii.asterisk, content: .none, paragraph: .taken)
        #expect(CommonMark.Extension.blocks("a\n***\n", stars) == [.extension(Box(paragraph: "a"))])
    }

    @Test
    func `a start is asked in a list`() {
        let start = Fixture(mark: .ascii.commercialAt, content: .none, places: { $0 == .list })
        let list = CommonMark.Block.list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [Self.paragraph("a")])]))
        #expect(CommonMark.Extension.blocks("- a\n\n@", start) == [list, .extension(Box())])
    }

    @Test
    func `the paragraph a start sees has a place only in a located document`() {
        var parser = CommonMark.Parser()
        parser.starts = [Fixture(mark: .ascii.commercialAt, content: .none, notesPlace: true)]
        func place(_ nodes: [CommonMark.Node]) -> Range<Int>? {
            nodes.lazy.compactMap { node in
                if case .block(let box as Box) = node { box } else { nil }
            }.first?.place
        }
        #expect(place(parser.located("a\nbc\n@").nodes) == 2..<4)
        #expect(place(parser.located("a\r\nbc\r\n@").nodes) == 3..<5)
        #expect(place(parser.parse("a\nbc\n@")) == nil)
        #expect(place(parser.parse("a\r\nbc\r\n@")) == nil)
    }

    @Test
    func `nodes an extension gives no extents for lie at its own`() {
        var parser = CommonMark.Parser()
        parser.starts = [CommonMark.Extension.Reading(passages: [[Byte](utf8: "*a*")])]
        #expect(CommonMark.Document.texts("@b", parser) == ["@b", "@b", "@b"])
    }
}
