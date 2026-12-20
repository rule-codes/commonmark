extension CommonMark.Parser.Container {
    public enum Kind: Sendable, Equatable {
        case document
        case quote
        case list
        case item
        case paragraph
        case heading
        case thematicBreak
        case code
        case html
        case `extension`
    }
}
