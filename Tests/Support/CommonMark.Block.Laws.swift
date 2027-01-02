public import CommonMark

extension CommonMark.Block {
    public enum Laws {}
}

extension CommonMark.Block.Laws {

    public static func equality<Node: CommonMark.Block.Extension>(_ lhs: Node, _ rhs: Node) -> Bool {
        let equal = lhs == rhs
        return lhs == lhs && rhs == rhs && equal == (rhs == lhs)
            && equal == (document(lhs) == document(rhs))
            && (!equal || lhs.hashValue == rhs.hashValue)
    }

    private static func document(_ node: some CommonMark.Block.Extension) -> CommonMark.Document {
        CommonMark.Document(blocks: [.extension(node)])
    }
}
