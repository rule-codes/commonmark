import Cardinal
import CommonMark
import CommonMark_Test_Support
import Testing
import WHATWG_HTML

@Suite
struct `CommonMark.HTML Tests` {
    @Test(arguments: CommonMark.Specification.examples)
    func `renders the blocks of a document as it renders the document`(_ example: CommonMark.Specification.Example) {
        let document = CommonMark.Document(CommonMark.Parser().parse(example.markdown))
        let blocks = CommonMark.HTML.serialized(CommonMark.HTML.nodes(document.blocks))
        #expect(blocks == CommonMark.HTML.serialized(CommonMark.HTML.nodes(document)))
    }

    @Test
    func `renders inlines without a paragraph around them`() {
        let inlines: [CommonMark.Inline] = [.emphasis([.text("a")]), .lineBreak, .code("b")]
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(inlines))
        #expect(CommonMark.HTML.normalized(html) == CommonMark.HTML.normalized("<em>a</em><br />\n<code>b</code>"))
    }

    @Test
    func `gives a heading element the level it was made from, within 1 to 6`() {
        let made: [Cardinal] = [Cardinal.zero, Cardinal.one, Cardinal(2), Cardinal(3), Cardinal(4), Cardinal(5), Cardinal(6), Cardinal(7)]
        let levels = made.map { CommonMark.HTML.Element.Heading(level: $0).level }
        #expect(levels == [1, 1, 2, 3, 4, 5, 6, 6])
    }

    @Test(arguments: [Int.min, 0, 1, 2, 3, Int.max])
    func `an element holds at least itself and at most the rest of its parent`(_ end: Int) {
        let element = CommonMark.HTML.Element.emphasis(.init())
        let fragment = CommonMark.HTML.Fragment([.element(element, end: 3), .element(element, end: end), .text("a"), .text("b")])
        #expect(fragment.count == 2)
        guard case .element(_, let outer) = fragment.first, case .element(_, let inner) = outer.first else {
            Issue.record("The first node is no element.")
            return
        }
        #expect(outer.count == (end > 2 ? 1 : 2))
        #expect(inner.count == (end > 2 ? 1 : 0))
    }

    @Test
    func `writes each form exactly`() {
        let parser = CommonMark.Parser()
        let markdown = "# a\n\nb\nc  \nd `e` ![f *g*\nh](/i \"j\")\n\n1. k\n2. l\n\n> - m\n>\n> - n\n\n```swift o\np\n```\n***\n<q>\n"
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(CommonMark.Document(parser.parse(markdown))))
        let expected = """
            <h1>a</h1>
            <p>b
            c<br />
            d <code>e</code> <img src="/i" alt="f g h" title="j" /></p>
            <ol>
            <li>k</li>
            <li>l</li>
            </ol>
            <blockquote>
            <ul>
            <li>
            <p>m</p>
            </li>
            <li>
            <p>n</p>
            </li>
            </ul>
            </blockquote>
            <pre><code class="language-swift">p
            </code></pre>
            <hr />
            <q>

            """
        #expect(html == expected)
    }

    @Test
    func `keeps the nodes of extensions, and an item that stands alone`() {
        let box = CommonMark.Extension.Box(paragraph: "a")
        let struck = CommonMark.Extension.Struck(content: [.text("b")])
        let image = CommonMark.Inline.image(.init(source: "/c", title: nil, description: [.extension(struck), .lineBreak, .code("d")]))
        let items = Array(CommonMark.HTML.Fragment(CommonMark.HTML.nodes([.extension(box), .paragraph([.extension(struck), image])])))
        guard case .block(let block) = items.first, case .element(_, let children) = items.last,
            case .inline(let inline) = children.first, case .element(.image(let element, _), _) = Array(children).last
        else {
            Issue.record("The nodes stand in their order.")
            return
        }
        #expect(block as? CommonMark.Extension.Box == box)
        #expect(inline as? CommonMark.Extension.Struck == struck)
        #expect(element.alt == WHATWG.HTML.Alt.Attribute(value: "b d"))
        let item = CommonMark.Document([.item(end: 3), .paragraph(end: 3), .text("e")])
        #expect(CommonMark.HTML.serialized(CommonMark.HTML.nodes(item)) == "<li>\n<p>e</p>\n</li>\n")
    }

    @Test
    func `a place outside a fragment stops the program`() async {
        await #expect(processExitsWith: .failure) {
            _ = CommonMark.HTML.Fragment([.text("a")])[1]
        }
        await #expect(processExitsWith: .failure) {
            _ = CommonMark.HTML.Fragment([.text("a")]).index(after: 1)
        }
    }
}
