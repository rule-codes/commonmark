extension Array {
    mutating func reserve(for children: CommonMark.Node.Children, in nodes: [CommonMark.Node]) {
        reserveCapacity(children.count(in: nodes))
    }
}

extension Array where Element == CommonMark.Node {
    @inline(__always)
    func node(_ child: CommonMark.Node.Child, base: Int = 0) -> CommonMark.Node {
        self[child.index &- base]
    }
}
