import Cardinal
import CommonMark
import Testing

extension CommonMark.Document {
    @Suite
    struct Test {
        static let builder = """
            <div class="page"><div class="row"><div class="col">
              <script>var x = "<p>no</p>";</script>
              <style>p { color: red }</style>
              <h2 class="title"><span>Garden <em>notes</em></span></h2>
              <div class="text-block">
                Welcome to the <strong>garden</strong> of  <a href="https://example.test/a?x=1&amp;y=2">our friends</a>.
                <div></div>
                <p>   </p>
                <p>Second <i>part</i> here</p>
              </div>
              <form><p>Hidden form text</p></form>
              <noscript><p>Hidden script text</p></noscript>
              <template><p>Hidden template text</p></template>
              <ul class="list">
                <li>First</li>
                <li><span>Second</span> <b>bold</b></li>
                <li></li>
                <li>Third<ul><li>Inner one</li><li>Inner two</li></ul></li>
              </ul>
              <ol start="3"><li>Three</li><li>Four</li></ol>
              <blockquote><div>Wise <em>words</em></div><p>More words</p></blockquote>
              <figure>
                <img src="data:image/gif;base64,R0lGOD" data-src="https://example.test/real.jpg" alt="A  real
                  picture" title="Real">
                <img src="https://example.test/lazy.jpg" data-lazy-src="https://example.test/lazier.jpg" alt="Lazy">
                <img src="data:image/gif;base64,AAAA" alt="Placeholder only">
                <img src="https://example.test/plain.png">
              </figure>
              <div><div><div></div></div></div>
            </div></div></div>
            """

        static let kinds: [CommonMark.Block] = [
            .paragraph([.text("Plain text")]),
            .paragraph([.text("Special *chars* _here_ [x] <y> & `z` # 1. a\\b !")]),
            .paragraph([.text("1. not a list")]),
            .paragraph([.text("- not a list")]),
            .paragraph([.text("# not a heading")]),
            .paragraph([.strong([.text("strong")]), .text(" and "), .emphasis([.text("emphasis")])]),
            .paragraph([.strong([.emphasis([.text("both")])])]),
            .paragraph([.emphasis([.strong([.text("both")])])]),
            .paragraph([.strong([.text("a "), .emphasis([.text("b")]), .text(" c")])]),
            .paragraph([.link(.init(destination: "https://example.test/a b(c)", title: "T \"q\"", content: [.text("go "), .strong([.text("!")])]))]),
            .paragraph([.link(.init(destination: "https://example.test/?a=1&b=2", title: nil, content: [.text("go")]))]),
            .paragraph([.image(.init(source: "https://example.test/i.png", title: "Title", description: [.text("alt "), .emphasis([.text("em")])]))]),
            .paragraph([.image(.init(source: "https://example.test/i.png", title: nil, description: []))]),
            .paragraph([.text("one"), .softBreak, .text("two"), .lineBreak, .text("three")]),
            .paragraph([.code("a ` b"), .html("<br>")]),
            .heading(.init(level: Cardinal.one, content: [.text("One")])),
            .heading(.init(level: Cardinal(2), content: [.text("Two "), .emphasis([.text("em")])])),
            .heading(.init(level: Cardinal(3), content: [.text("Three #")])),
            .heading(.init(level: Cardinal(4), content: [.text("Four")])),
            .heading(.init(level: Cardinal(5), content: [.text("Five")])),
            .heading(.init(level: Cardinal(6), content: [.text("Six")])),
            .thematicBreak,
            .code(.init(info: "swift", text: "let a = 1\n```\n")),
            .code(.init(info: nil, text: "plain\n")),
            .html("<div>\nraw\n</div>"),
            .quote([.paragraph([.text("quoted")]), .quote([.paragraph([.text("deeper")])])]),
            .list(
                .init(
                    kind: .bullet,
                    isTight: true,
                    items: [.init(blocks: [.paragraph([.text("a")])]), .init(blocks: [.paragraph([.text("b")])])]
                )
            ),
            .list(
                .init(
                    kind: .bullet,
                    isTight: false,
                    items: [
                        .init(blocks: [.paragraph([.text("a")]), .paragraph([.text("a2")])]),
                        .init(blocks: [.paragraph([.text("b")])]),
                    ]
                )
            ),
            .list(
                .init(
                    kind: .ordered(start: 7),
                    isTight: true,
                    items: [
                        .init(
                            blocks: [
                                .paragraph([.text("a")]),
                                .list(.init(kind: .bullet, isTight: true, items: [.init(blocks: [.paragraph([.text("n")])])])),
                            ]
                        ),
                        .init(blocks: [.paragraph([.text("b")])]),
                    ]
                )
            ),
        ]

        @Suite
        struct Unit {
            @Test
            func `reads nested builder markup`() {
                let document = CommonMark.Document(html: Test.builder)
                let expected: [CommonMark.Block] = [
                    .heading(.init(level: Cardinal(2), content: [.text("Garden "), .emphasis([.text("notes")])])),
                    .paragraph([
                        .text("Welcome to the "), .strong([.text("garden")]), .text(" of "),
                        .link(.init(destination: "https://example.test/a?x=1&y=2", title: nil, content: [.text("our friends")])),
                        .text("."),
                    ]),
                    .paragraph([.text("Second "), .emphasis([.text("part")]), .text(" here")]),
                    .list(
                        .init(
                            kind: .bullet,
                            isTight: true,
                            items: [
                                .init(blocks: [.paragraph([.text("First")])]),
                                .init(blocks: [.paragraph([.text("Second "), .strong([.text("bold")])])]),
                                .init(
                                    blocks: [
                                        .paragraph([.text("Third")]),
                                        .list(
                                            .init(
                                                kind: .bullet,
                                                isTight: true,
                                                items: [
                                                    .init(blocks: [.paragraph([.text("Inner one")])]),
                                                    .init(blocks: [.paragraph([.text("Inner two")])]),
                                                ]
                                            )
                                        ),
                                    ]
                                ),
                            ]
                        )
                    ),
                    .list(
                        .init(
                            kind: .ordered(start: 3),
                            isTight: true,
                            items: [
                                .init(blocks: [.paragraph([.text("Three")])]),
                                .init(blocks: [.paragraph([.text("Four")])]),
                            ]
                        )
                    ),
                    .quote([
                        .paragraph([.text("Wise "), .emphasis([.text("words")])]),
                        .paragraph([.text("More words")]),
                    ]),
                    .paragraph([
                        .image(.init(source: "https://example.test/real.jpg", title: "Real", description: [.text("A real picture")])),
                        .text(" "),
                        .image(.init(source: "https://example.test/lazier.jpg", title: nil, description: [.text("Lazy")])),
                        .text(" "),
                        .image(.init(source: "https://example.test/plain.png", title: nil, description: [])),
                    ]),
                ]
                #expect(document.blocks == expected)
            }

            @Test
            func `treats text directly inside a container as a paragraph`() {
                let document = CommonMark.Document(html: "<div>one<div>two</div>three</div>")
                #expect(document.blocks == [.paragraph([.text("one")]), .paragraph([.text("two")]), .paragraph([.text("three")])])
            }

            @Test
            func `reads as plain text one line per block, without markup`() {
                let document = CommonMark.Document(
                    html:
                        "<h2>Garden <em>notes</em></h2><p>Welcome to <a href=\"https://example.test\">the garden</a>.</p><ul><li>One</li><li>Two</li></ul><blockquote><p>Wise</p></blockquote><hr><pre>a\nb</pre>"
                )
                #expect(document.plainText == "Garden notes\nWelcome to the garden.\nOne\nTwo\nWise\na b")
            }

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
            func `keeps the space at the edge of an inline element`() {
                let document = CommonMark.Document(html: #"<div>The basket is empty<a href="/shop"> go back </a>to the shop.</div>"#)
                #expect(document.plainText == "The basket is empty go back to the shop.")
            }

            @Test
            func `separates blocks and line breaks but not adjacent inline elements`() {
                let document = CommonMark.Document(
                    html: "<div><span>Ann</span><span>Walks</span></div><select><option>All</option><option>Hikes</option></select>one<br>two"
                )
                #expect(document.plainText == "AnnWalks\nAll\nHikes\none\ntwo")
            }

            @Test
            func `reads as plain text without the description of an image`() {
                let document = CommonMark.Document(
                    html: #"<p>A path <img src="https://example.test/hill.jpg" alt="Hill at dawn"> up.</p><p><img src="https://example.test/lake.jpg" alt="Lake"></p>"#
                )
                #expect(document.plainText == "A path  up.")
            }

            @Test
            func `moves the space at the edge of nested elements out of them`() {
                let document = CommonMark.Document(html: "a<strong> <em> b </em></strong>c<a> d </a><b> </b>e")
                #expect(
                    document.blocks == [
                        .paragraph([.text("a "), .strong([.emphasis([.text("b")])]), .text(" c d e")])
                    ]
                )
            }

            @Test
            func `leaves out a block that is in a list but in no item`() {
                let document = CommonMark.Document(html: "<ul>a<p>b</p><blockquote>c</blockquote><li>d<p>e</p></li><li> </li></ul>")
                let item = CommonMark.Block.List.Item(blocks: [.paragraph([.text("d")]), .paragraph([.text("e")])])
                #expect(document.blocks == [.list(.init(kind: .bullet, isTight: false, items: [item]))])
            }

            @Test
            func `writes a list, a quote and code within an item`() {
                let document = CommonMark.Document(blocks: [
                    .list(
                        .init(
                            kind: .ordered(start: 9),
                            isTight: false,
                            items: [
                                .init(blocks: []),
                                .init(blocks: [.quote([]), .quote([.paragraph([.text("a"), .softBreak, .text("b")]), .thematicBreak])]),
                                .init(blocks: [.code(.init(info: nil, text: "c\n\nd\n"))]),
                            ]
                        )
                    )
                ])
                #expect(
                    document.markdown
                        == "9.\n\n10. >\n\n    > a\n    > b\n    >\n    > ***\n\n11. ```\n    c\n\n    d\n    ```"
                )
            }

            @Test
            func `hashes equal blocks equally`() {
                #expect(Set(Test.kinds + Test.kinds) == Set(Test.kinds))
                #expect(Set(Test.kinds).count == Test.kinds.count)
            }

            @Test
            func `writes two lists of the same kind so that they stay two`() {
                let list = CommonMark.Block.list(
                    .init(kind: .bullet, isTight: true, items: [.init(blocks: [.paragraph([.text("a")])])])
                )
                let document = CommonMark.Document(blocks: [list, list])
                #expect(CommonMark.Document(CommonMark.Parser().parse(document.markdown)).blocks == [list, list])
            }

            @Test
            func `writes a code span that starts and ends with a space`() {
                let blocks: [CommonMark.Block] = [.paragraph([.code(" a ")])]
                let document = CommonMark.Document(blocks: blocks)
                #expect(CommonMark.Document(CommonMark.Parser().parse(document.markdown)).blocks == blocks)
            }

            @Test
            func `hashes equal documents equally`() {
                let first = CommonMark.Document(html: Test.builder)
                let second = CommonMark.Document(html: Test.builder)
                #expect(first == second)
                #expect(Set([first, second]).count == 1)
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
            func `skips an element to the end tag of its own level`() {
                let document = CommonMark.Document(html: "<template><template></template><p>a</p></template><p>b</p>")
                #expect(document.blocks == [.paragraph([.text("b")])])
            }

            @Test
            func `reads an anchor without a destination as its text`() {
                let document = CommonMark.Document(html: #"<p><a name="x">go</a></p>"#)
                #expect(document.blocks == [.paragraph([.text("go")])])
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

            @Test
            func `leaves out hidden and empty content`() {
                let document = CommonMark.Document(
                    html: "<div><form>a</form><template>b</template><noscript>c</noscript><script>d</script><style>e</style><p></p><ul></ul><blockquote><div> </div></blockquote></div>"
                )
                #expect(document.blocks.isEmpty)
            }
        }

        @Suite
        struct Integration {
            @Test
            func `parsing the written document gives an equal document`() {
                let document = CommonMark.Document(html: Test.builder)
                let parsed = CommonMark.Document(CommonMark.Parser().parse(document.markdown))
                #expect(parsed.blocks == document.blocks)
                #expect(parsed == document)
            }

            @Test(arguments: Test.kinds)
            func `parsing the written block gives an equal document`(_ block: CommonMark.Block) {
                let document = CommonMark.Document(blocks: [block])
                let parsed = CommonMark.Document(CommonMark.Parser().parse(document.markdown))
                #expect(parsed == document)
            }
        }
    }
}
