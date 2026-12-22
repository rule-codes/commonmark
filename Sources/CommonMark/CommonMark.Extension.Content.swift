public import ASCII

extension CommonMark.Extension {
    public enum Content: Sendable, Equatable {
        case none
        case lines
        case text
        case blocks(closing: Byte)
    }
}

extension CommonMark.Extension.Content {
    var acceptsLines: Bool { self == .lines || self == .text }

    var isInterruptible: Bool { self == .text }

    var closing: Byte? {
        if case .blocks(let closing) = self { return closing }
        return nil
    }
}

extension CommonMark.Extension.Content: Swift.Hashable {}
