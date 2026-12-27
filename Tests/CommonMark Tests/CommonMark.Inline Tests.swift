import CommonMark
import Testing

@Suite
struct `CommonMark.Inline Tests` {
    @Test
    func `reads as plain text without its markup`() {
        let inlines: [CommonMark.Inline] = [
            .text("a"), .softBreak, .strong([.code("b")]),
            .link(.init(destination: "/c", title: nil, content: [.text("c")])),
            .lineBreak,
            .image(.init(source: "/d", title: nil, description: [.emphasis([.text("d")])])),
            .html("<i>"), .extension(CommonMark.Extension.Struck(content: [.text("e")])),
        ]
        #expect(inlines.plainText == "a bc d<i>e")
    }
}
