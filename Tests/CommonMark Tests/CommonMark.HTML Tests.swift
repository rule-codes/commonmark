import Cardinal
import CommonMark
import CommonMark_Test_Support
import Testing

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
}
