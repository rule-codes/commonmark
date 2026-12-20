extension CommonMark {
    public indirect enum Inline: Sendable, Hashable {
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

extension CommonMark.Inline {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.text(let a), .text(let b)): a == b
        case (.code(let a), .code(let b)): a == b
        case (.emphasis(let a), .emphasis(let b)): a == b
        case (.strong(let a), .strong(let b)): a == b
        case (.link(let a), .link(let b)): a == b
        case (.image(let a), .image(let b)): a == b
        case (.html(let a), .html(let b)): a == b
        case (.softBreak, .softBreak): true
        case (.lineBreak, .lineBreak): true
        case (.extension(let a), .extension(let b)): AnyHashable(a) == AnyHashable(b)
        default: false
        }
    }

    public func hash(into hasher: inout Hasher) {
        switch self {
        case .text(let value):
            hasher.combine(0)
            hasher.combine(value)

        case .code(let value):
            hasher.combine(1)
            hasher.combine(value)

        case .emphasis(let value):
            hasher.combine(2)
            hasher.combine(value)

        case .strong(let value):
            hasher.combine(3)
            hasher.combine(value)

        case .link(let value):
            hasher.combine(4)
            hasher.combine(value)

        case .image(let value):
            hasher.combine(5)
            hasher.combine(value)

        case .html(let value):
            hasher.combine(6)
            hasher.combine(value)

        case .softBreak: hasher.combine(7)
        case .lineBreak: hasher.combine(8)

        case .extension(let value):
            hasher.combine(9)
            hasher.combine(AnyHashable(value))
        }
    }
}
