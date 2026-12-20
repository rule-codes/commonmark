extension CommonMark.HTML {
    public struct Fragment: Sendable {
        let nodes: [Node]
        public let startIndex: Int
        public let endIndex: Int

        public init(_ nodes: [CommonMark.HTML.Node]) {
            self.init(nodes, range: 0..<nodes.count)
        }

        init(_ nodes: [Node], range: Range<Int>) {
            self.nodes = nodes
            self.startIndex = range.lowerBound
            self.endIndex = range.upperBound
        }
    }
}

extension CommonMark.HTML.Fragment: Swift.Collection {
    public func index(after index: Int) -> Int {
        if case .element(_, let end) = nodes[index] { return end }
        return index + 1
    }

    public subscript(position: Int) -> Item {
        switch nodes[position] {
        case .element(let element, let end):
            .element(element, Self(nodes, range: position + 1..<end))

        case .text(let text):
            .text(text)

        case .raw(let html):
            .raw(html)

        case .block(let node):
            .block(node)

        case .inline(let node):
            .inline(node)
        }
    }
}
