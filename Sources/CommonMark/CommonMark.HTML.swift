import WHATWG_HTML

extension CommonMark {
    public enum HTML {}
}

extension CommonMark.HTML {
    public static func nodes(_ document: CommonMark.Document) -> [Node] {
        let nodes = document.nodes
        let all = 0..<nodes.count
        var builder = Builder(capacity: count(nodes, all, isTight: false))
        write(nodes, all, isTight: false, into: &builder)
        return builder.nodes
    }

    public static func nodes(_ blocks: [CommonMark.Block]) -> [Node] {
        nodes(CommonMark.Document(blocks: blocks))
    }

    public static func nodes(_ inlines: [CommonMark.Inline]) -> [Node] {
        var output = CommonMark.Parser.Output()
        output.append(inlines: inlines)
        return nodes(CommonMark.Document(output.array(from: 0)))
    }
}

extension CommonMark.HTML {
    static func count(_ nodes: [CommonMark.Node], _ range: Range<Int>, isTight: Bool) -> Int {
        var total = 0
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            total += count(nodes, index, end, isTight: isTight)
            index = end
        }
        return total
    }

    static func count(_ nodes: [CommonMark.Node], _ index: Int, _ end: Int, isTight: Bool) -> Int {
        let inner = (index + 1)..<end
        switch nodes[index] {
        case .paragraph:
            return (isTight ? 0 : 1) + count(nodes, inner, isTight: false)

        case .heading, .emphasis, .strong, .link, .quote:
            return 1 + count(nodes, inner, isTight: false)

        case .thematicBreak, .html, .block, .text, .raw, .softBreak, .image, .inline:
            return 1

        case .code:
            return 3

        case .span, .lineBreak:
            return 2

        case .list(_, let tight, _):
            var total = 1
            var child = inner.lowerBound
            while child < inner.upperBound {
                let next = nodes[child].end(at: child, within: inner.upperBound)
                total += 1 + count(nodes, (child + 1)..<next, isTight: tight)
                child = next
            }
            return total

        case .item:
            return 1 + count(nodes, inner, isTight: isTight)
        }
    }

    static func write(_ nodes: [CommonMark.Node], _ range: Range<Int>, isTight: Bool, into builder: inout Builder) {
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            write(nodes, index, end, isTight: isTight, into: &builder)
            index = end
        }
    }

    static func write(_ nodes: [CommonMark.Node], _ index: Int, _ end: Int, isTight: Bool, into builder: inout Builder) {
        let inner = (index + 1)..<end
        switch nodes[index] {
        case .paragraph:
            if isTight {
                write(nodes, inner, isTight: false, into: &builder)
            } else {
                let paragraph = builder.open(.paragraph(.init()))
                write(nodes, inner, isTight: false, into: &builder)
                builder.close(paragraph)
            }

        case .heading(let level, _):
            let element = builder.open(.heading(.init(level: level)))
            write(nodes, inner, isTight: false, into: &builder)
            builder.close(element)

        case .thematicBreak:
            builder.leaf(.thematicBreak(.init()))

        case .code(let info, let text):
            code(info: info, text: text, into: &builder)

        case .html(let html), .raw(let html):
            builder.append(.raw(html))

        case .quote:
            let quote = builder.open(.blockQuote(.init()))
            write(nodes, inner, isTight: false, into: &builder)
            builder.close(quote)

        case .list(let kind, let tight, _):
            let opened = builder.open(list(kind))
            var child = inner.lowerBound
            while child < inner.upperBound {
                let next = nodes[child].end(at: child, within: inner.upperBound)
                let listItem = builder.open(.listItem(.init()))
                write(nodes, (child + 1)..<next, isTight: tight, into: &builder)
                builder.close(listItem)
                child = next
            }
            builder.close(opened)

        case .item:
            let listItem = builder.open(.listItem(.init()))
            write(nodes, inner, isTight: isTight, into: &builder)
            builder.close(listItem)

        case .block(let node):
            builder.append(.block(node))

        case .text(let text):
            builder.append(.text(text))

        case .span(let code):
            let element = builder.open(.code(.init(), class: nil))
            builder.append(.text(code))
            builder.close(element)

        case .emphasis:
            let element = builder.open(.emphasis(.init()))
            write(nodes, inner, isTight: false, into: &builder)
            builder.close(element)

        case .strong:
            let element = builder.open(.strongImportance(.init()))
            write(nodes, inner, isTight: false, into: &builder)
            builder.close(element)

        case .link(let destination, let title, _):
            let anchor = WHATWG.HTML.Anchor.Element(href: .init(value: destination))
            let element = builder.open(.anchor(anchor, title: title.map { .init(value: $0) }))
            write(nodes, inner, isTight: false, into: &builder)
            builder.close(element)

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
        for index in range {
            switch nodes[index] {
            case .text(let text), .span(let text), .raw(let text): result += text
            case .softBreak, .lineBreak: result += " "
            case .inline(let node): result += node.plainText
            default: break
            }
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
        let preformatted = builder.open(.preformattedText(.init()))
        let element = builder.open(.code(.init(), class: `class`))
        builder.append(.text(text))
        builder.close(element)
        builder.close(preformatted)
    }
}
