extension CommonMark.HTML {
    public enum Node: Sendable {
        case element(CommonMark.HTML.Element, end: Int)
        case text(String)
        case raw(String)
        case block(any CommonMark.Block.Extension)
        case inline(any CommonMark.Inline.Extension)
    }
}
