import ASCII
import CommonMark
import CommonMark_Test_Support
import Testing
import Text

@Suite
struct `CommonMark.Extent Tests` {
    typealias Document = CommonMark.Document
    typealias Fixture = CommonMark.Extension.Fixture

    @Test(arguments: CommonMark.Specification.examples)
    func `every range lies in the source, in its parent and after its sibling`(_ example: CommonMark.Specification.Example) {
        for source in [example.markdown, example.markdown.replacing("\n", with: "\r\n")] {
            for parser in [CommonMark.Parser(), CommonMark.Parser(punctuation: .smart)] {
                let document = parser.located(source)
                #expect(document.nodes == parser.parse(source))
                #expect(document.extents.count == document.nodes.count)
                #expect(CommonMark.Extent.isOrdered(document.located.extents, in: 0..<source.utf8.count))
            }
        }
    }

    @Test
    func `a block runs from its first byte to the end of its last line`() {
        #expect(Document.texts("  # a #\n\n***\n") == ["# a #", "a", "***"])
        #expect(Document.texts("a\nb\n===\n") == ["a\nb\n===", "a", "\n", "b"])
        #expect(Document.texts("```x\na\n```\nb\n") == ["```x\na\n```", "b", "b"])
        #expect(Document.texts("    a\n\n    b\n\nc") == ["a\n\n    b", "c", "c"])
        #expect(Document.texts("<div>\na\n\nb") == ["<div>\na", "b", "b"])
        #expect(Document.texts("[a]: /b\nc\n") == ["c", "c"])
    }

    @Test
    func `a container holds its markers and its lazy lines`() {
        #expect(Document.texts("> a\nb\n>\n\nc") == ["> a\nb\n>", "a\nb", "a", "\n", "b", "c", "c"])
        #expect(Document.texts("- a\n\n  b\n- c\n") == ["- a\n\n  b\n- c", "- a\n\n  b", "a", "a", "b", "b", "- c", "c", "c"])
        #expect(Document.texts("> [a]:\n/b\n\nc") == ["> [a]:\n/b", "c", "c"])
    }

    @Test
    func `an inline keeps its place across container prefixes`() {
        let expected = [
            "> *a\n>  b* `c\n> d`", "*a\n>  b* `c\n> d`", "*a\n>  b*", "a", "\n", "b", " ", "`c\n> d`",
        ]
        #expect(Document.texts("> *a\n>  b* `c\n> d`\n") == expected)
    }

    @Test
    func `tabs, entities and escapes keep their bytes in the source`() {
        let item = "-\ta\\*&amp;b\t*c*"
        let paragraph = "a\\*&amp;b\t*c*"
        #expect(Document.texts(item + "\n") == [item, item, paragraph, "a\\*&amp;b\t", "*c*", "c"])
        #expect(Document.texts("\\*\n") == ["\\*", "\\*"])
        #expect(Document.texts("é *ü*") == ["é *ü*", "é ", "*ü*", "ü"])
        #expect(Document.texts(">\t\tcode\n") == [">\t\tcode", "\tcode"])
    }

    @Test
    func `emphasis takes the delimiters nearest to its text`() {
        #expect(Document.texts("**a*") == ["**a*", "*", "*a*", "a"])
        #expect(Document.texts("*a**") == ["*a**", "*a*", "a", "*"])
        #expect(Document.texts("***a***") == ["***a***", "***a***", "**a**", "a"])
    }

    @Test
    func `links, images, raw HTML and breaks hold their syntax`() {
        let line = "[a](/b \"c\")![d][e]<i><fg:h>"
        #expect(
            Document.texts(line + "\n\n[e]: /h")
                == [line, "[a](/b \"c\")", "a", "![d][e]", "d", "<i>", "<fg:h>", "fg:h"]
        )
        #expect(Document.texts("a  \nb\\\n  c") == ["a  \nb\\\n  c", "a", "  \n", "b", "\\\n", "c"])
        #expect(Document.texts("a\r\nb\r\n") == ["a\r\nb", "a", "\r\n", "b"])
    }

    @Test
    func `an offset has its line and column`() throws {
        let document = CommonMark.Parser().located("a\r\n\r> *b*\n")
        let lines = try #require(document.lines)
        let extent = try #require(document.extents.last)
        #expect(try lines.location(for: extent.range.start) == Text.Location(line: 3, column: Text.Line.Column(_unchecked: 4)))
        #expect(try lines.location(for: extent.range.end) == Text.Location(line: 3, column: Text.Line.Column(_unchecked: 5)))
        let empty = CommonMark.Parser().located("")
        #expect(empty.extents.isEmpty)
        #expect(empty.lines?.count == 1)
    }

    @Test
    func `two documents are equal wherever they stand`() {
        let near = CommonMark.Parser().located("a\n")
        let far = CommonMark.Parser().located("\n\n a\n")
        #expect(near.extents != far.extents)
        #expect(near == far)
        #expect(near.hashValue == far.hashValue)
        #expect(near == CommonMark.Document(CommonMark.Parser().parse("a")))
        #expect(CommonMark.Document(near.nodes).extents.isEmpty)
        #expect(near.map(destinations: { $0 }).extents == near.extents)
    }

    @Test
    func `an extension block has a range and gives those of its blocks`() throws {
        var parser = CommonMark.Parser()
        parser.starts = [Fixture(mark: .ascii.commercialAt, content: .blocks(closing: .ascii.rightCurlyBracket))]
        let source = "a\n@\n  *b*\n}\nc"
        let extents = parser.located(source).extents
        #expect(extents.map { $0.text(in: source) } == ["a", "a", "@\n  *b*\n}", "c", "c"])
        let paragraph = try #require(extents[2].children.first)
        #expect(paragraph.text(in: source) == "*b*")
        #expect(paragraph.children.first?.children.first?.text(in: source) == "b")
    }

    @Test
    func `the text an extension reads keeps its place`() {
        var parser = CommonMark.Parser()
        parser.starts = [Fixture(mark: .ascii.commercialAt, content: .text, readsLines: true)]
        let texts = Document.texts("> @\n> *a*\n>  b\n", parser)
        #expect(texts == ["> @\n> *a*\n>  b", "@\n> *a*\n>  b", "*a*", "a", "\n", "b"])
    }

    @Test
    func `an extension that takes the last line of a paragraph starts there`() {
        var parser = CommonMark.Parser()
        parser.starts = [Fixture(mark: .ascii.commercialAt, content: .none, paragraph: .taken)]
        #expect(Document.texts("> a\n> b\n> @\n", parser) == ["> a\n> b\n> @", "a", "a", "b\n> @"])
        #expect(Document.texts("a\r\nb\r\n@\r\n", parser) == ["a", "a", "b\r\n@"])
    }

    @Test
    func `a delimiter node holds its delimiters and gives the ranges of its content`() throws {
        var parser = CommonMark.Parser()
        parser.delimiters = [CommonMark.Extension.Strike()]
        let source = "a ~~*b* c~~"
        let extents = parser.located(source).extents
        #expect(extents.map { $0.text(in: source) } == [source, "a ", "~~*b* c~~"])
        #expect(try #require(extents.last).children.map { $0.text(in: source) } == ["*b*", " c"])
    }

    @Test
    func `a line and a passage know their place`() {
        let bytes = [Byte](utf8: "ab|cd")
        let line = CommonMark.Extension.Line(bytes.span, at: Text.Position(_unchecked: Ordinal(10)))
        #expect(line.range(of: 1..<3).map { CommonMark.Extent($0).offsets } == 11..<13)
        var passage = CommonMark.Extension.Passage()
        #expect(passage.range == nil)
        if let part = line.part(0..<2) { passage.append(part) }
        if let part = line.part(3..<5) { passage.append(part) }
        #expect(passage.bytes == [Byte](utf8: "abcd"))
        #expect(passage.range.map { CommonMark.Extent($0).offsets } == 10..<15)
        var unplaced = CommonMark.Extension.Passage()
        unplaced.append(CommonMark.Extension.Line(bytes.span))
        unplaced.breakLine()
        #expect(unplaced.range == nil)
    }

    @Test
    func `a part of a text is found behind entities and escapes`() throws {
        let source = "\n\\*x&amp;yz 'w'"
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.last)
        #expect(parser.extent(of: 1..<2, of: text, in: source)?.text(in: source) == "x")
        #expect(parser.extent(of: 2..<4, of: text, in: source)?.text(in: source) == "&amp;y")
        #expect(parser.extent(of: 0..<1, of: text, in: source)?.text(in: source) == "\\*")
        #expect(parser.extent(of: 6..<9, of: text, in: source)?.text(in: source) == "'w'")
        let smart = CommonMark.Parser(punctuation: .smart)
        #expect(smart.extent(of: 9..<10, of: text, in: source)?.text(in: source) == "w")
    }

    @Test
    func `a part outside the text, or a text outside the source, has no place`() throws {
        let source = "a &amp; b"
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.last)
        #expect(parser.extent(of: 0..<5, of: text, in: source)?.text(in: source) == source)
        #expect(parser.extent(of: 5..<5, of: text, in: source)?.offsets == 9..<9)
        #expect(parser.extent(of: 0..<6, of: text, in: source) == nil)
        #expect(parser.extent(of: 6..<6, of: text, in: source) == nil)
        #expect(parser.extent(of: -1..<1, of: text, in: source) == nil)
        #expect(parser.extent(of: 0..<1, of: text, in: "a &amp; ") == nil)
        let empty = CommonMark.Extent(try Text.Range(start: .zero, end: .zero))
        #expect(parser.extent(of: 0..<0, of: empty, in: source)?.offsets == 0..<0)
        #expect(parser.extent(of: 0..<1, of: empty, in: source) == nil)
        let past = Text.Position(_unchecked: Ordinal(UInt.max))
        #expect(parser.extent(of: 0..<0, of: CommonMark.Extent(try Text.Range(start: past, end: past)), in: source) == nil)
    }

    @Test
    func `a part of a text may span a line break or a smart sign`() throws {
        let source = "a\\\nb -- c"
        let whole = try #require(CommonMark.Parser().located(source).extents.first)
        #expect(CommonMark.Parser().extent(of: 1..<2, of: whole, in: source)?.text(in: source) == "b")
        let smart = CommonMark.Parser(punctuation: .smart)
        #expect(smart.extent(of: 4..<5, of: whole, in: source)?.text(in: source) == "--")
        #expect(smart.extent(of: 6..<8, of: whole, in: source)?.text(in: source) == " c")
    }

    @Test
    func `a part of a text may reach into the spaces at its end`() throws {
        let source = "a &amp;  *b*"
        let text = try #require(CommonMark.Parser().located(source).extents.dropFirst().first)
        func part(_ range: Range<Int>) -> String? {
            CommonMark.Parser().extent(of: range, of: text, in: source)?.text(in: source)
        }
        #expect(part(0..<5) == "a &amp;  ")
        #expect(part(2..<4) == "&amp; ")
        #expect(part(3..<5) == "  ")
        #expect(part(4..<5) == " ")
        #expect(part(5..<5)?.isEmpty == true)
        #expect(part(0..<6) == nil)
    }

    @Test(arguments: [
        ("> Tip: é", 2..<9, 5..<7, 7..<9),
        ("> éTip: A", 2..<10, 7..<8, 9..<10),
    ])
    func `a part behind a character of several bytes has its own place`(
        source: String,
        whole: Range<Int>,
        part: Range<Int>,
        expected: Range<Int>
    ) throws {
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.last)
        #expect(text.offsets == whole)
        #expect(parser.extent(of: part, of: text, in: source)?.offsets == expected)
    }

    @Test(arguments: ["é", "€", "😀"])
    func `a part is found with a character of several bytes before, inside and after it`(character: String) throws {
        let source = "> \(character)a\(character)b\(character)"
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.last)
        let width = character.utf8.count
        func part(_ range: Range<Int>) -> String? {
            parser.extent(of: range, of: text, in: source)?.text(in: source)
        }
        #expect(part(0..<width) == character)
        #expect(part(width..<width + 1) == "a")
        #expect(part(width..<2 * width + 2) == "a\(character)b")
        #expect(part(width + 1..<2 * width + 1) == character)
        #expect(part(2 * width + 1..<2 * width + 2) == "b")
        #expect(part(2 * width + 2..<3 * width + 2) == character)
        #expect(part(0..<3 * width + 3) == nil)
    }

    @Test
    func `a part behind a replaced NUL has its own place`() throws {
        let source = "> \0a\0é"
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.last)
        func part(_ range: Range<Int>) -> String? {
            parser.extent(of: range, of: text, in: source)?.text(in: source)
        }
        #expect(part(0..<3) == "\0")
        #expect(part(3..<4) == "a")
        #expect(part(4..<7) == "\0")
        #expect(part(7..<9) == "é")
        #expect(part(0..<10) == nil)
    }

    @Test
    func `the spaces at the end of a text are found behind a character of several bytes`() throws {
        let source = "é &amp;  *b*"
        let parser = CommonMark.Parser()
        let text = try #require(parser.located(source).extents.dropFirst().first)
        func part(_ range: Range<Int>) -> String? {
            parser.extent(of: range, of: text, in: source)?.text(in: source)
        }
        #expect(part(0..<2) == "é")
        #expect(part(3..<5) == "&amp; ")
        #expect(part(5..<6) == " ")
        #expect(part(0..<7) == nil)
    }

    @Test
    func `a located value is equal by its value and its extents`() {
        let document = CommonMark.Parser().located("a")
        #expect(document.located == CommonMark.Located(document.blocks, extents: document.located.extents))
        #expect(document.located != CommonMark.Located(document.blocks))
        #expect(Set([document.located, document.located]).count == 1)
    }
}
