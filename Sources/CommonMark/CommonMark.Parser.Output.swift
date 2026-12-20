extension CommonMark.Parser {
    struct Output {
        var nodes = Small<CommonMark.Node>(repeating: .thematicBreak)
    }
}

extension CommonMark.Parser.Output {
    var count: Int { nodes.count }

    mutating func open(_ node: CommonMark.Node) -> Int {
        let index = nodes.count
        nodes.append(node)
        return index
    }

    mutating func close(_ index: Int) {
        nodes[index] = nodes[index].closed(at: nodes.count)
    }

    mutating func append(_ node: CommonMark.Node) {
        nodes.append(node)
    }

    func array(from start: Int) -> [CommonMark.Node] {
        var result: [CommonMark.Node] = []
        result.reserveCapacity(nodes.count - start)
        for index in start..<nodes.count {
            result.append(nodes[index])
        }
        return result
    }
}

extension CommonMark.Parser.Output {
    mutating func append(blocks: [CommonMark.Block]) {
        for block in blocks {
            append(block: block)
        }
    }

    mutating func append(block: CommonMark.Block) {
        switch block {
        case .paragraph(let content):
            let index = open(.paragraph(end: 0))
            append(inlines: content)
            close(index)

        case .heading(let heading):
            let index = open(.heading(level: heading.level, end: 0))
            append(inlines: heading.content)
            close(index)

        case .thematicBreak:
            append(.thematicBreak)

        case .code(let code):
            append(.code(info: code.info, text: code.text))

        case .html(let html):
            append(.html(html))

        case .quote(let blocks):
            let index = open(.quote(end: 0))
            append(blocks: blocks)
            close(index)

        case .list(let list):
            let index = open(.list(kind: list.kind, isTight: list.isTight, end: 0))
            for item in list.items {
                let opened = open(.item(end: 0))
                append(blocks: item.blocks)
                close(opened)
            }
            close(index)

        case .extension(let node):
            append(.block(node))
        }
    }

    mutating func append(inlines: [CommonMark.Inline]) {
        for inline in inlines {
            append(inline: inline)
        }
    }

    mutating func append(inline: CommonMark.Inline) {
        switch inline {
        case .text(let text):
            append(.text(text))

        case .code(let code):
            append(.span(code))

        case .emphasis(let content):
            let index = open(.emphasis(end: 0))
            append(inlines: content)
            close(index)

        case .strong(let content):
            let index = open(.strong(end: 0))
            append(inlines: content)
            close(index)

        case .link(let link):
            let index = open(.link(destination: link.destination, title: link.title, end: 0))
            append(inlines: link.content)
            close(index)

        case .image(let image):
            let index = open(.image(source: image.source, title: image.title, end: 0))
            append(inlines: image.description)
            close(index)

        case .html(let html):
            append(.raw(html))

        case .softBreak:
            append(.softBreak)

        case .lineBreak:
            append(.lineBreak)

        case .extension(let node):
            append(.inline(node))
        }
    }
}
