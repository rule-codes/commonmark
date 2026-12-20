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

extension CommonMark.Inline {
    public var plainText: String {
        switch self {
        case .text(let text), .code(let text), .html(let text): text
        case .emphasis(let content), .strong(let content): content.plainText
        case .link(let link): link.content.plainText
        case .image(let image): image.description.plainText
        case .softBreak, .lineBreak: " "
        case .extension(let node): node.plainText
        }
    }
}
