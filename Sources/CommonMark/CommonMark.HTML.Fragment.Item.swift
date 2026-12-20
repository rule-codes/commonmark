extension CommonMark.HTML.Fragment {
    public enum Item: Sendable {
        case element(CommonMark.HTML.Element, CommonMark.HTML.Fragment)
        case text(String)
        case raw(String)
        case block(any CommonMark.Block.Extension)
        case inline(any CommonMark.Inline.Extension)
    }
}
