public import Text

extension CommonMark {
    public struct Document: Sendable, Hashable {
        public let nodes: [CommonMark.Node]
        public let extents: [CommonMark.Extent]
        public let lines: Text.Line.Map?

        public init(_ nodes: [CommonMark.Node], extents: [CommonMark.Extent] = [], lines: Text.Line.Map? = nil) {
            precondition(extents.isEmpty || extents.count == nodes.count, "A located document has one extent for each node.")
            self.nodes = nodes
            self.extents = extents
            self.lines = lines
        }
    }
}

extension CommonMark.Document {
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.nodes == rhs.nodes }

    public func hash(into hasher: inout Hasher) { hasher.combine(nodes) }
}

extension CommonMark.Document {
    public var blocks: [CommonMark.Block] {
        Self.blocks(nodes, 0..<nodes.count, base: 0)
    }

    public var located: CommonMark.Located<[CommonMark.Block]> {
        CommonMark.Located(blocks, extents: Self.extents(nodes, extents, 0..<extents.count, base: 0))
    }
}

extension CommonMark.Document {
    static func extents(
        _ nodes: [CommonMark.Node],
        _ extents: [CommonMark.Extent],
        _ range: Range<Int>,
        base: Int
    ) -> [CommonMark.Extent] {
        var result: [CommonMark.Extent] = []
        result.reserveCapacity(children(nodes, range, base: base))
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index - base].end(at: index, within: range.upperBound)
            var extent = extents[index - base]
            if end > index + 1 {
                extent.children = Self.extents(nodes, extents, index + 1..<end, base: base)
            }
            result.append(extent)
            index = end
        }
        return result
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
        var nodes = nodes
        for index in nodes.indices {
            guard case .link(let destination, let title, let end) = nodes[index] else { continue }
            nodes[index] = .link(destination: try transform(destination), title: title, end: end)
        }
        return Self(nodes, extents: extents, lines: lines)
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
        var result = ""
        lines(0..<nodes.count, into: &result)
        return result
    }

    func lines(_ range: Range<Int>, into result: inout String) {
        var index = range.lowerBound
        while index < range.upperBound {
            let end = nodes[index].end(at: index, within: range.upperBound)
            switch nodes[index] {
            case .paragraph, .heading:
                line((index + 1)..<end, into: &result)

            case .code(_, let text):
                for line in text.split(separator: "\n") {
                    if !result.isEmpty { result.append("\n") }
                    result.append(contentsOf: line)
                }

            case .quote, .list, .item:
                lines((index + 1)..<end, into: &result)

            default:
                break
            }
            index = end
        }
    }

    func line(_ range: Range<Int>, into result: inout String) {
        let length = result.utf8.count
        if length > 0 { result.append("\n") }
        let start = result.utf8.count
        visible(range, into: &result)
        let content = result[result.utf8.index(result.startIndex, offsetBy: start)...]
        if content.allSatisfy(\.isWhitespace) {
            result.removeSubrange(result.utf8.index(result.startIndex, offsetBy: length)...)
        }
    }

    func visible(_ range: Range<Int>, into result: inout String) {
        var index = range.lowerBound
        while index < range.upperBound {
            switch nodes[index] {
            case .text(let text), .span(let text), .raw(let text): result.append(text)
            case .softBreak, .lineBreak: result.append(" ")
            case .inline(let node): result.append(node.plainText)

            case .image:
                index = nodes[index].end(at: index, within: range.upperBound)
                continue

            default: break
            }
            index += 1
        }
    }
}
