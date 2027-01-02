public import CommonMark

extension CommonMark.Inline {
    public enum Laws {}
}

extension CommonMark.Inline.Laws {

    public static func equality<Node: CommonMark.Inline.Extension>(_ lhs: Node, _ rhs: Node) -> Bool {
        let equal = lhs == rhs
        return lhs == lhs && rhs == rhs && equal == (rhs == lhs)
            && equal == (document(lhs) == document(rhs))
            && (!equal || lhs.hashValue == rhs.hashValue)
    }

    public static func text<Node: CommonMark.Inline.Extension>(of lhs: Node, followsEqualityWith rhs: Node) -> Bool {
        lhs != rhs || lhs.plainText == rhs.plainText
    }

    private static func document(_ node: some CommonMark.Inline.Extension) -> CommonMark.Document {
        CommonMark.Document(blocks: [.paragraph([.extension(node)])])
    }
}
