extension CommonMark.Parser.Node {
    enum Kind {
        case document
        case quote
        case list(Marker)
        case item(Marker)
        case paragraph
        case heading(level: Int, isSetext: Bool)
        case thematicBreak
        case code(Fence?)
        case html(Int)
        case `extension`(any CommonMark.Parser.Block)
    }
}
