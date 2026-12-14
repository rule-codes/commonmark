extension CommonMark {
    public indirect enum Inline: Sendable {
        case text(String)
        case code(String)
        case emphasis([CommonMark.Inline])
        case strong([CommonMark.Inline])
        case link(Link)
        case image(Image)
        case html(String)
        case softBreak
        case lineBreak
        case `extension`(any Extension)
    }
}
