extension CommonMark {
    public indirect enum Block: Sendable, Hashable {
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

extension CommonMark.Block {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.paragraph(let a), .paragraph(let b)): a == b
        case (.heading(let a), .heading(let b)): a == b
        case (.thematicBreak, .thematicBreak): true
        case (.code(let a), .code(let b)): a == b
        case (.html(let a), .html(let b)): a == b
        case (.quote(let a), .quote(let b)): a == b
        case (.list(let a), .list(let b)): a == b
        case (.extension(let a), .extension(let b)): AnyHashable(a) == AnyHashable(b)
        default: false
        }
    }

    public func hash(into hasher: inout Hasher) {
        switch self {
        case .paragraph(let value):
            hasher.combine(0)
            hasher.combine(value)

        case .heading(let value):
            hasher.combine(1)
            hasher.combine(value)

        case .thematicBreak: hasher.combine(2)

        case .code(let value):
            hasher.combine(3)
            hasher.combine(value)

        case .html(let value):
            hasher.combine(4)
            hasher.combine(value)

        case .quote(let value):
            hasher.combine(5)
            hasher.combine(value)

        case .list(let value):
            hasher.combine(6)
            hasher.combine(value)

        case .extension(let value):
            hasher.combine(7)
            hasher.combine(AnyHashable(value))
        }
    }
}
