extension CommonMark.Parser.Piece {
    enum Kind {
        case head
        case text(start: Int, end: Int)
        case string(String)
        case leaf(CommonMark.Node)
        case open(CommonMark.Node)
        case close
        case inline(CommonMark.Located<CommonMark.Inline>)
    }
}
