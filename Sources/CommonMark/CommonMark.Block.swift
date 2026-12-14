extension CommonMark {
    public indirect enum Block: Sendable {
        case paragraph([CommonMark.Inline])
        case heading(Heading)
        case thematicBreak
        case code(Code)
        case html(String)
        case quote([CommonMark.Block])
        case list(List)
        case `extension`(any Extension)
    }
}
