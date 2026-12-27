extension CommonMark.HTML {
    struct Builder {
        var nodes: [Node] = []

        init(_ source: [CommonMark.Node]) {
            var capacity = source.count
            for node in source {
                switch node {
                case .code: capacity &+= 2
                case .span, .lineBreak: capacity &+= 1
                default: break
                }
            }
            nodes.reserveCapacity(capacity)
        }
    }
}

extension CommonMark.HTML.Builder {
    mutating func open(_ element: CommonMark.HTML.Element, _ content: (inout Self) -> Void) {
        let index = nodes.count
        leaf(element)
        content(&self)
        nodes[index] = .element(element, end: nodes.count)
    }

    mutating func leaf(_ element: CommonMark.HTML.Element) {
        nodes.append(.element(element, end: nodes.count &+ 1))
    }

    mutating func append(_ node: CommonMark.HTML.Node) {
        nodes.append(node)
    }
}
