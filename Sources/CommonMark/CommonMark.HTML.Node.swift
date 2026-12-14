extension CommonMark.HTML {
    public indirect enum Node: Sendable {
        case element(CommonMark.HTML.Element, [CommonMark.HTML.Node])
        case text(String)
        case raw(String)
        case block(any CommonMark.Block.Extension)
        case inline(any CommonMark.Inline.Extension)
    }
}
