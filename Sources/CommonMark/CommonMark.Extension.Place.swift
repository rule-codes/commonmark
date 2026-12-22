extension CommonMark.Extension {
    public enum Place: Sendable, Equatable {
        case document
        case quote
        case list
        case item(isEmpty: Bool)
        case own
        case `extension`
    }
}

extension CommonMark.Extension.Place: Swift.Hashable {}
