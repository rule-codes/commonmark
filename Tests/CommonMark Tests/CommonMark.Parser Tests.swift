import Cardinal
import CommonMark
import Testing

@Suite
struct `CommonMark.Parser Tests` {
    static func blocks(_ markdown: String) -> [CommonMark.Block] {
        CommonMark.Document(CommonMark.Parser().parse(markdown)).blocks
    }

    static func inlines(_ markdown: String, smart: Bool = false) -> [CommonMark.Inline] {
        let parser = CommonMark.Parser(punctuation: smart ? .smart : .literal)
        guard case .paragraph(let content) = CommonMark.Document(parser.parse(markdown)).blocks.first else { return [] }
        return content
    }

    static func link(_ destination: String, _ text: String, title: String? = nil) -> CommonMark.Inline {
        .link(.init(destination: destination, title: title, content: [.text(text)]))
    }

    static func item(_ blocks: CommonMark.Block...) -> CommonMark.Block.List.Item { .init(blocks: blocks) }

    static func paragraph(_ text: String) -> CommonMark.Block { .paragraph([.text(text)]) }

    @Test(arguments: [
        "<@b>", "<a@>", "a <a@", "[a]: <b", "<a@-b>", "<a@b->", "<a@b", "<a:b", "<ab:c d>",
        "<a b=>", "<a b='c>", "<!>", "<!1>", "<1>", "</a", "</1>", "a <?a", "a <!--a", "a <![CDATA[a", "a <!A a",
        "[a](/b(c", "[a](\u{1})", "[a](/b (c(d)))", "[a](/b 'c)", "[a](<b)", "a..b", "&#x;", "&a", "é", "[a]:",
    ])
    func `syntax that does not close or holds what it may not is text`(_ markdown: String) {
        #expect(Self.inlines(markdown) == [.text(markdown)])
    }

    @Test
    func `a destination nests 32 parentheses and no more`() {
        func nested(_ depth: Int) -> String {
            "[a](" + String(repeating: "(", count: depth) + String(repeating: ")", count: depth) + ")"
        }
        #expect(Self.inlines(nested(32)) == [Self.link(String(nested(32).dropFirst(4).dropLast()), "a")])
        #expect(Self.inlines(nested(33)) == [.text(nested(33))])
    }

    @Test
    func `a label holds 999 bytes and no more`() {
        let long = String(repeating: "a", count: 999)
        #expect(Self.inlines("[\(long)]\n\n[\(long)]: /b") == [Self.link("/b", long)])
        #expect(Self.inlines("[\(long)a]\n\n[\(long)a]: /b") == [.text("[\(long)a]")])
    }

    @Test
    func `a label counts white space as one space and not as none`() {
        #expect(Self.inlines("[a \n b]\n\n[a b]: /c") == [.link(.init(destination: "/c", title: nil, content: [.text("a"), .softBreak, .text("b")]))])
        #expect(Self.inlines("[a b]\n\n[ab]: /c") == [.text("[a b]")])
    }

    @Test
    func `brackets nest past what is kept inline`() {
        let open = String(repeating: "[", count: 20)
        let close = String(repeating: "]", count: 19)
        #expect(Self.inlines(open + "a](/b)" + close) == [.text(String(open.dropLast())), Self.link("/b", "a"), .text(close)])
    }

    @Test
    func `images nest past what is kept inline`() {
        let markdown = String(repeating: "![", count: 12) + "a" + String(repeating: "](/b)", count: 12)
        var content = [CommonMark.Inline.text("a")]
        for _ in 0..<12 { content = [.image(.init(source: "/b", title: nil, description: content))] }
        #expect(Self.inlines(markdown) == content)
    }

    @Test
    func `a run that closed one emphasis opens no second`() {
        #expect(Self.inlines("*a*b*") == [.emphasis([.text("a")]), .text("b*")])
    }

    @Test
    func `a character of four bytes and a null character stand beside a delimiter`() {
        #expect(Self.inlines("😀*a*") == [.text("😀"), .emphasis([.text("a")])])
        #expect(Self.inlines("a😀*b*") == [.text("a😀"), .emphasis([.text("b")])])
        #expect(Self.inlines("𝐀_b_") == [.text("𝐀_b_")])
        #expect(Self.inlines("x*\0a*") == [.text("x*\u{FFFD}a*")])
    }

    @Test
    func `an escaped line end and an entity lose their source form`() {
        #expect(Self.inlines("a\\\nb") == [.text("a"), .lineBreak, .text("b")])
        #expect(Self.inlines("[a](\\\\)") == [Self.link("\\", "a")])
        #expect(Self.inlines("[a](/b\\*&amp;\\c)") == [Self.link("/b*&\\c", "a")])
    }

    @Test
    func `a code span turns its line ends into spaces and keeps the rest`() {
        #expect(Self.inlines("`a\nb`") == [.code("a b")])
        #expect(Self.inlines("`\n`") == [.code(" ")])
        #expect(Self.inlines("` a `") == [.code("a")])
        #expect(Self.inlines("` a`") == [.code(" a")])
        #expect(Self.inlines("`  `") == [.code("  ")])
    }

    @Test
    func `smart quotes pair with the nearest open quote of their kind`() {
        func text(_ markdown: String) -> String { Self.inlines(markdown, smart: true).plainText }
        #expect(text("'a 'b' c'") == "‘a ‘b’ c’")
        #expect(text("'a b\" c'") == "‘a b” c’")
        #expect(text("\"a b' c\"") == "“a b’ c”")
        #expect(text("a' b' 'c'") == "a’ b’ ‘c’")
        #expect(text("'a [b' c](d)") == "’a b’ c")
        #expect(text("['a](b) c'") == "’a c’")
        #expect(text("a..b...c") == "a..b…c")
    }
}

extension `CommonMark.Parser Tests` {
    @Test
    func `the parts of a list stand at their column`() {
        #expect(Self.blocks("1234. a\n\n    \tb") == [.list(.init(kind: .ordered(start: 1234), isTight: false, items: [Self.item(Self.paragraph("a"), Self.paragraph("b"))]))])
        let list = CommonMark.Block.list(.init(kind: .ordered(start: 123), isTight: true, items: [Self.item(Self.paragraph("a"))]))
        #expect(Self.blocks("123. a\n\n \tb") == [list, .code(.init(info: nil, text: "b\n"))])
        let code = CommonMark.Block.code(.init(info: nil, text: "a\n\nb\n"))
        #expect(Self.blocks("- ```\n  a\n \n  b\n  ```") == [.list(.init(kind: .bullet, isTight: true, items: [Self.item(code)]))])
        #expect(Self.blocks("a\n* \nb") == [.paragraph([.text("a"), .softBreak, .text("*"), .softBreak, .text("b")])])
    }

    @Test
    func `a code block keeps its lines and names its language`() {
        #expect(Self.blocks("```  swift  \na\n``` x\n```  \nb") == [.code(.init(info: "swift", text: "a\n``` x\n")), Self.paragraph("b")])
        #expect(Self.blocks("```\n``\n```") == [.code(.init(info: nil, text: "``\n"))])
        #expect(Self.blocks("```\na") == [.code(.init(info: nil, text: "a\n"))])
        #expect(Self.blocks("```") == [.code(.init(info: nil, text: ""))])
        #expect(Self.blocks("    a") == [.code(.init(info: nil, text: "a\n"))])
        #expect(Self.blocks("    a\n  \n    b\n\n\nc") == [.code(.init(info: nil, text: "a\n\nb\n")), Self.paragraph("c")])
    }

    @Test
    func `a heading loses the spaces and the number signs around it`() {
        func heading(_ content: [CommonMark.Inline]) -> [CommonMark.Block] { [.heading(.init(level: 1, content: content))] }
        #expect(Self.blocks("#   a  ##  ") == heading([.text("a")]))
        #expect(Self.blocks("# a#") == heading([.text("a#")]))
        #expect(Self.blocks("# ##") == heading([]))
        #expect(Self.blocks("#") == heading([]))
    }

    @Test
    func `raw HTML ends where its kind says`() {
        #expect(Self.blocks("<!A\n*b*>\n*c*") == [.html("<!A\n*b*>"), .paragraph([.emphasis([.text("c")])])])
        #expect(Self.blocks("<a>  \n*b*\n\nc") == [.html("<a>  \n*b*"), Self.paragraph("c")])
        #expect(Self.blocks("<a \n*b*") == [.paragraph([.text("<a"), .softBreak, .emphasis([.text("b")])])])
        #expect(Self.blocks("</a>\n*b*") == [.html("</a>\n*b*")])
        #expect(Self.blocks("<a> b\n*c*") == [.paragraph([.html("<a>"), .text(" b"), .softBreak, .emphasis([.text("c")])])])
    }
}
