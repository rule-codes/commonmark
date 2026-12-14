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

extension Array where Element == CommonMark.Inline {
    public var plainText: String {
        var result = ""
        for inline in self {
            result += inline.plainText
        }
        return result
    }
}
