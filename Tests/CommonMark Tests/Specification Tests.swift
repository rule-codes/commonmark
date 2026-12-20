import CommonMark
import Testing

@Suite
struct `Specification Tests` {
    @Test(arguments: Specification.examples)
    func `renders the example of CommonMark 0.31.2`(_ example: Example) {
        let document = CommonMark.Document(CommonMark.Parser().parse(example.markdown))
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(document))
        #expect(CommonMark.HTML.normalized(html) == CommonMark.HTML.normalized(example.html))
    }

    @Test(arguments: Punctuation.examples)
    func `renders the smart punctuation example`(_ example: Example) {
        let document = CommonMark.Document(CommonMark.Parser(punctuation: .smart).parse(example.markdown))
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(document))
        #expect(CommonMark.HTML.normalized(html) == CommonMark.HTML.normalized(example.html))
    }
}
