import CommonMark
import CommonMark_Test_Support
import Testing

@Suite
struct `Specification Tests` {
    @Test(arguments: Specification.examples)
    func `renders the example of CommonMark 0.31.2`(_ example: Example) {
        let document = CommonMark.Parser().parse(example.markdown)
        #expect(CommonMark.HTML().render(document) == example.html)
    }

    @Test(arguments: Punctuation.examples)
    func `renders the smart punctuation example`(_ example: Example) {
        let document = CommonMark.Parser(punctuation: .smart).parse(example.markdown)
        #expect(CommonMark.HTML().render(document) == example.html)
    }
}
