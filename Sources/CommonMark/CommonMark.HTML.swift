import WHATWG_HTML

extension CommonMark {
    public enum HTML {}
}

extension CommonMark.HTML {
    public static func nodes(_ document: CommonMark.Document) -> [Node] {
        let nodes = document.nodes
        var builder = Builder(nodes)
        write(nodes, 0..<nodes.count, isTight: false, into: &builder)
        return builder.nodes
    }

    public static func nodes(_ blocks: [CommonMark.Block]) -> [Node] {
        nodes(CommonMark.Document(blocks: blocks))
    }

    public static func nodes(_ inlines: [CommonMark.Inline]) -> [Node] {
        var output = CommonMark.Parser.Output()
        output.append(inlines: inlines)
        return nodes(CommonMark.Document(output.nodes.array))
    }
}

extension CommonMark.HTML {
    static func write(_ nodes: [CommonMark.Node], _ range: Range<Int>, isTight: Bool, into builder: inout Builder) {
        var children = CommonMark.Node.Children(range)
        while let child = children.next(in: nodes) {
            write(nodes, child, isTight: isTight, into: &builder)
        }
    }

    static func write(
        _ nodes: [CommonMark.Node],
        _ child: CommonMark.Node.Child,
        isTight: Bool,
        into builder: inout Builder
    ) {
        let inner = child.inner
        switch nodes.node(child) {
        case .paragraph:
            if isTight {
                write(nodes, inner, isTight: false, into: &builder)
            } else {
                builder.open(.paragraph(.init())) { write(nodes, inner, isTight: false, into: &$0) }
            }

        case .heading(let level, _):
            builder.open(.heading(.init(level: level))) { write(nodes, inner, isTight: false, into: &$0) }

        case .thematicBreak:
            builder.leaf(.thematicBreak(.init()))

        case .code(let info, let text):
            code(info: info, text: text, into: &builder)

        case .html(let html), .raw(let html):
            builder.append(.raw(html))

        case .quote:
            builder.open(.blockQuote(.init())) { write(nodes, inner, isTight: false, into: &$0) }

        case .list(let kind, let tight, _):
            builder.open(list(kind)) { list in
                var children = CommonMark.Node.Children(inner)
                while let item = children.next(in: nodes) {
                    list.open(.listItem(.init())) { write(nodes, item.inner, isTight: tight, into: &$0) }
                }
            }

        case .item:
            builder.open(.listItem(.init())) { write(nodes, inner, isTight: isTight, into: &$0) }

        case .block(let node):
            builder.append(.block(node))

        case .text(let text):
            builder.append(.text(text))

        case .span(let code):
            builder.open(.code(.init(), class: nil)) { $0.append(.text(code)) }

        case .emphasis:
            builder.open(.emphasis(.init())) { write(nodes, inner, isTight: false, into: &$0) }

        case .strong:
            builder.open(.strongImportance(.init())) { write(nodes, inner, isTight: false, into: &$0) }

        case .link(let destination, let title, _):
            let anchor = WHATWG.HTML.Anchor.Element(href: .init(value: destination))
            builder.open(.anchor(anchor, title: title.map { .init(value: $0) })) { write(nodes, inner, isTight: false, into: &$0) }

        case .image(let source, let title, _):
            let element = WHATWG.HTML.Image.Element(
                src: .init(value: source),
                alt: .init(value: plainText(nodes, inner))
            )
            builder.leaf(.image(element, title: title.map { .init(value: $0) }))

        case .softBreak:
            builder.append(.text("\n"))

        case .lineBreak:
            builder.leaf(.lineBreak(.init()))
            builder.append(.text("\n"))

        case .inline(let node):
            builder.append(.inline(node))
        }
    }

    static func plainText(_ nodes: [CommonMark.Node], _ range: Range<Int>) -> String {
        var result = ""
        var children = CommonMark.Node.Children(range)
        while let child = children.next(in: nodes) {
            if let text = nodes.node(child).plainText { result += text }
            result += plainText(nodes, child.inner)
        }
        return result
    }

    static func list(_ kind: CommonMark.Block.List.Kind) -> CommonMark.HTML.Element {
        switch kind {
        case .bullet:
            .unorderedList(.init())

        case .ordered(let start):
            .orderedList(.init(start: start == 1 ? nil : .init(start)))
        }
    }

    static func code(info: String?, text: String, into builder: inout Builder) {
        let language = info?.split { $0 == " " || $0 == "\t" }.first
        let `class` = language.map { WHATWG.HTML.Class.Attribute(value: "language-" + $0) }
        builder.open(.preformattedText(.init())) { preformatted in
            preformatted.open(.code(.init(), class: `class`)) { $0.append(.text(text)) }
        }
    }
}
