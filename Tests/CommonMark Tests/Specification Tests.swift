import CommonMark
import CommonMark_Test_Support
import Testing

@Suite
struct `Specification Tests` {
    @Test(arguments: CommonMark.Specification.examples)
    func `renders the example of CommonMark 0.31.2`(_ example: CommonMark.Specification.Example) {
        let document = CommonMark.Document(CommonMark.Parser().parse(example.markdown))
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(document))
        #expect(CommonMark.HTML.normalized(html) == CommonMark.HTML.normalized(example.html))
    }

    @Test(arguments: Punctuation.examples)
    func `renders the smart punctuation example`(_ example: CommonMark.Specification.Example) {
        let document = CommonMark.Document(CommonMark.Parser(punctuation: .smart).parse(example.markdown))
        let html = CommonMark.HTML.serialized(CommonMark.HTML.nodes(document))
        #expect(CommonMark.HTML.normalized(html) == CommonMark.HTML.normalized(example.html))
    }
}
