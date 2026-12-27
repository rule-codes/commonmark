import Cardinal
import CommonMark
import Testing

@Suite
struct `CommonMark.Node Tests` {
    typealias Box = CommonMark.Extension.Box
    typealias Struck = CommonMark.Extension.Struck

    static func areDistinct<Value: Hashable>(_ values: [Value]) -> Bool {
        values.indices.allSatisfy { a in values.indices.allSatisfy { b in (values[a] == values[b]) == (a == b) } }
            && Set(values + values).count == values.count
            && Set(values.map(\.hashValue)).count == values.count
    }

    @Test
    func `nodes are equal when their kind and all they hold are`() {
        #expect(
            Self.areDistinct([
                CommonMark.Node.thematicBreak, .softBreak, .lineBreak,
                .paragraph(end: 1), .paragraph(end: 2), .quote(end: 1), .item(end: 1), .emphasis(end: 1), .strong(end: 1),
                .heading(level: 1, end: 1), .heading(level: 2, end: 1), .heading(level: 1, end: 2),
                .code(info: nil, text: "a"), .code(info: "b", text: "a"), .code(info: nil, text: "b"),
                .html("a"), .text("a"), .span("a"), .raw("a"),
                .list(kind: .bullet, isTight: true, end: 1), .list(kind: .ordered(start: 1), isTight: true, end: 1),
                .list(kind: .bullet, isTight: false, end: 1), .list(kind: .bullet, isTight: true, end: 2),
                .link(destination: "a", title: nil, end: 1), .link(destination: "b", title: nil, end: 1),
                .link(destination: "a", title: "a", end: 1), .link(destination: "a", title: nil, end: 2),
                .image(source: "a", title: nil, end: 1), .image(source: "b", title: nil, end: 1),
                .image(source: "a", title: "a", end: 1), .image(source: "a", title: nil, end: 2),
                .block(Box()), .block(Box(paragraph: "a")),
                .inline(Struck(content: [])), .inline(Struck(content: [.softBreak])),
            ])
        )
    }

    @Test
    func `blocks are equal when their kind and all they hold are`() {
        #expect(
            Self.areDistinct([
                CommonMark.Block.thematicBreak, .paragraph([]), .paragraph([.softBreak]), .html("a"),
                .heading(.init(level: 1, content: [])), .heading(.init(level: 2, content: [])),
                .code(.init(info: nil, text: "a")), .code(.init(info: "a", text: "a")),
                .quote([]), .quote([.thematicBreak]), .list(.init(kind: .bullet, isTight: true, items: [])),
                .extension(Box()), .extension(Box(paragraph: "a")),
            ])
        )
    }

    @Test
    func `inlines are equal when their kind and all they hold are`() {
        #expect(
            Self.areDistinct([
                CommonMark.Inline.softBreak, .lineBreak, .text("a"), .code("a"), .html("a"), .emphasis([]), .strong([]),
                .link(.init(destination: "a", title: nil, content: [])), .image(.init(source: "a", title: nil, description: [])),
                .extension(Struck(content: [])), .extension(Struck(content: [.softBreak])),
            ])
        )
    }

    @Test
    func `nodes in a place their parent does not hold are read as they can be`() {
        let nodes: [CommonMark.Node] = [
            .list(kind: .bullet, isTight: true, end: 4), .paragraph(end: 3), .text("a"), .thematicBreak,
            .paragraph(end: 7), .thematicBreak, .text("b"), .text("c"),
        ]
        let list = CommonMark.Block.List(
            kind: .bullet,
            isTight: true,
            items: [.init(blocks: [.paragraph([.text("a")])]), .init(blocks: [.thematicBreak])]
        )
        #expect(CommonMark.Document(nodes).blocks == [.list(list), .paragraph([.text("b")])])
    }
}
