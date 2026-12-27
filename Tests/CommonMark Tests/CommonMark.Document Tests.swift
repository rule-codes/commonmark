import Cardinal
import CommonMark
import Testing
import Text

extension CommonMark.Document {
    @Suite
    struct Test {
        @Suite
        struct Unit {
            @Test
            func `reads code as its lines and leaves out breaks and raw HTML`() {
                let document = CommonMark.Document(blocks: [
                    .paragraph([.text("one"), .softBreak, .text("two")]),
                    .thematicBreak,
                    .code(.init(info: "swift", text: "let a = 1\nlet b = 2\n")),
                    .html("<div>raw</div>"),
                ])
                #expect(document.plainText == "one two\nlet a = 1\nlet b = 2")
            }

            @Test
            func `reads the text in its containers and leaves out images and blank paragraphs`() {
                let document = CommonMark.Document(blocks: [
                    .quote([.paragraph([.text("a"), .image(.init(source: "/b", title: nil, description: [.text("c")])), .emphasis([.text("d")])])]),
                    .paragraph([.softBreak, .strong([.text(" ")])]),
                    .paragraph([.image(.init(source: "/e", title: nil, description: [.text("f")]))]),
                    .list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [.paragraph([.strong([.text("g")])])])])),
                ])
                #expect(document.plainText == "ad\ng")
            }

            @Test
            func `maps the destination of a link in a list item`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("- one\n- [two](/a) and <https://example.test/b>\n"))
                let expected = CommonMark.Document(CommonMark.Parser().parse("- one\n- [two](/a#x) and [https://example.test/b](https://example.test/b#x)\n"))
                #expect(document.destinations == ["/a", "https://example.test/b"])
                #expect(document.map(destinations: { $0 + "#x" }) == expected)
            }

            @Test
            func `keeps the title and the content of a link it maps`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("[go *now*](/a \"Title\")"))
                let expected = CommonMark.Document(CommonMark.Parser().parse("[go *now*](/b \"Title\")"))
                #expect(document.destinations == ["/a"])
                #expect(document.map(destinations: { _ in "/b" }) == expected)
            }
        }

        @Suite
        struct `Edge Case` {
            @Test
            func `takes one extent for each node, or none`() throws {
                let located = CommonMark.Parser().located("*a*")
                let whole = try #require(CommonMark.Document(located.nodes, extents: located.extents, lines: located.lines))
                #expect(whole.extents == located.extents)
                #expect(whole.lines?.count == 1)
                #expect(CommonMark.Document(located.nodes, extents: [])?.extents.isEmpty == true)
                #expect(CommonMark.Document(located.nodes, extents: Array(located.extents.dropLast())) == nil)
                #expect(CommonMark.Document([], extents: located.extents) == nil)
            }

            @Test(arguments: [Int.min, -1, 0, 1, 2, 9, Int.max])
            func `reads a node whose end is outside the document`(_ end: Int) {
                let nodes: [CommonMark.Node] = [.paragraph(end: end), .text("a")]
                let blocks: [CommonMark.Block] = end > 1 ? [.paragraph([.text("a")])] : [.paragraph([])]
                #expect(CommonMark.Document(nodes).blocks == blocks)
            }

            @Test
            func `starts an HTML block at a block tag that closes itself`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("<div/>\n*a*\n"))
                #expect(document.blocks == [.html("<div/>\n*a*")])
            }

            @Test
            func `ends a raw HTML block at its end tag in any case after other letters`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("<script>\né</SCRIPT>\nb\n"))
                #expect(document.blocks == [.html("<script>\né</SCRIPT>"), .paragraph([.text("b")])])
            }

            @Test
            func `reads a link definition that ends the text without a line end`() {
                let parser = CommonMark.Parser()
                #expect(parser.parse("[a]\n\n[a]: /b") == parser.parse("[a]\n\n[a]: /b\n"))
                #expect(CommonMark.Document(parser.parse("[a]\n\n[a]: /b")).destinations == ["/b"])
                #expect(CommonMark.Document(parser.parse("[a](/b")).destinations.isEmpty)
            }

            @Test
            func `reads a null character as the replacement character`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("a\0b\n"))
                #expect(document.blocks == [.paragraph([.text("a\u{FFFD}b")])])
            }

            @Test
            func `leaves the source of an image and maps the link around it`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("![alone](/i.png) [![inside](/j.png)](/a)"))
                let expected = CommonMark.Document(CommonMark.Parser().parse("![alone](/i.png) [![inside](/j.png)](/b)"))
                #expect(document.destinations == ["/a"])
                #expect(document.map(destinations: { _ in "/b" }) == expected)
            }

            @Test
            func `leaves a link in raw HTML`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("Go <a href=\"/a\">there</a>"))
                #expect(document.destinations.isEmpty)
                #expect(document.map(destinations: { _ in "/b" }) == document)
            }

            @Test
            func `leaves a document without links as it is`() {
                let document = CommonMark.Document(CommonMark.Parser().parse("# Title\n\nPlain *text*.\n"))
                #expect(document.destinations.isEmpty)
                #expect(document.map(destinations: { _ in "/b" }) == document)
            }
        }
    }
}
