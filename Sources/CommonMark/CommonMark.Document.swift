extension CommonMark {
    public struct Document: Sendable, Hashable {
        public let nodes: [CommonMark.Node]

        public init(_ nodes: [CommonMark.Node]) {
            self.nodes = nodes
        }
    }
}

extension CommonMark.Document {
    public var blocks: [CommonMark.Block] {
        Self.blocks(nodes, 0..<nodes.count, base: 0)
    }
}

extension CommonMark.Document {
    public var destinations: [String] {
        nodes.compactMap { node in
            guard case .link(let destination, _, _) = node else { return nil }
            return destination
        }
    }

    public func map<Failure: Swift.Error>(
        destinations transform: (String) throws(Failure) -> String
    ) throws(Failure) -> Self {
        Self(
            try nodes.map { (node: CommonMark.Node) throws(Failure) -> CommonMark.Node in
                guard case .link(let destination, let title, let end) = node else { return node }
                return .link(destination: try transform(destination), title: title, end: end)
            }
        )
    }
}

extension CommonMark.Document {
    static func children(_ nodes: [CommonMark.Node], _ range: Range<Int>, base: Int) -> Int {
        var total = 0
        var index = range.lowerBound
        while index < range.upperBound {
            index = nodes[index - base].end(at: index, within: range.upperBound)
            total += 1
        }
        return total
    }

    static func blocks(_ nodes: [CommonMark.Node], _ range: Range<Int>, base: Int) -> [CommonMark.Block] {
        var result: [CommonMark.Block] = []
        result.reserveCapacity(children(nodes, range, base: base))
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index - base].end(at: index, within: range.upperBound)
            if let block = block(nodes, index, end, base: base) {
                result.append(block)
            }
            index = end
        }
        return result
    }

    static func block(_ nodes: [CommonMark.Node], _ index: Int, _ end: Int, base: Int) -> CommonMark.Block? {
        let inner = (index + 1)..<end
        switch nodes[index - base] {
        case .thematicBreak:
            return .thematicBreak

        case .paragraph:
            return .paragraph(inlines(nodes, inner, base: base))

        case .heading(let level, _):
            return .heading(.init(level: level, content: inlines(nodes, inner, base: base)))

        case .code(let info, let text):
            return .code(.init(info: info, text: text))

        case .html(let html):
            return .html(html)

        case .quote:
            return .quote(blocks(nodes, inner, base: base))

        case .list(let kind, let isTight, _):
            var items: [CommonMark.Block.List.Item] = []
            items.reserveCapacity(children(nodes, inner, base: base))
            var child = inner.lowerBound
            while child < inner.upperBound {
                let next = nodes[child - base].end(at: child, within: inner.upperBound)
                if case .item = nodes[child - base] {
                    items.append(.init(blocks: blocks(nodes, (child + 1)..<next, base: base)))
                } else {
                    items.append(.init(blocks: blocks(nodes, child..<next, base: base)))
                }
                child = next
            }
            return .list(.init(kind: kind, isTight: isTight, items: items))

        case .block(let node):
            return .extension(node)

        default:
            return nil
        }
    }

    static func inlines(_ nodes: [CommonMark.Node], _ range: Range<Int>, base: Int) -> [CommonMark.Inline] {
        var result: [CommonMark.Inline] = []
        result.reserveCapacity(children(nodes, range, base: base))
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index - base].end(at: index, within: range.upperBound)
            if let inline = inline(nodes, index, end, base: base) {
                result.append(inline)
            }
            index = end
        }
        return result
    }

    static func inline(_ nodes: [CommonMark.Node], _ index: Int, _ end: Int, base: Int) -> CommonMark.Inline? {
        let inner = (index + 1)..<end
        switch nodes[index - base] {
        case .text(let text): return .text(text)
        case .span(let code): return .code(code)
        case .raw(let html): return .html(html)
        case .softBreak: return .softBreak
        case .lineBreak: return .lineBreak
        case .inline(let node): return .extension(node)
        case .emphasis: return .emphasis(inlines(nodes, inner, base: base))
        case .strong: return .strong(inlines(nodes, inner, base: base))

        case .link(let destination, let title, _):
            return .link(.init(destination: destination, title: title, content: inlines(nodes, inner, base: base)))

        case .image(let source, let title, _):
            return .image(.init(source: source, title: title, description: inlines(nodes, inner, base: base)))

        default:
            return nil
        }
    }
}

extension CommonMark.Document {
    public init(blocks: [CommonMark.Block]) {
        var output = CommonMark.Parser.Output()
        output.append(blocks: blocks)
        self.init(output.array(from: 0))
    }
}

extension CommonMark.Document {
    public var plainText: String {
        Self.lines(blocks).joined(separator: "\n")
    }

    static func lines(_ blocks: [CommonMark.Block]) -> [String] {
        blocks.flatMap { block -> [String] in
            switch block {
            case .paragraph(let content):
                [visible(content)].filter { !$0.allSatisfy(\.isWhitespace) }

            case .heading(let heading):
                [visible(heading.content)].filter { !$0.allSatisfy(\.isWhitespace) }

            case .code(let code):
                code.text.split(separator: "\n").map(String.init)

            case .quote(let blocks):
                lines(blocks)

            case .list(let list):
                list.items.flatMap { lines($0.blocks) }

            case .thematicBreak, .html, .extension:
                []
            }
        }
    }

    static func visible(_ content: [CommonMark.Inline]) -> String {
        content.map { inline in
            switch inline {
            case .image: ""
            case .emphasis(let inner), .strong(let inner): visible(inner)
            case .link(let link): visible(link.content)
            default: inline.plainText
            }
        }
        .joined()
    }
}
