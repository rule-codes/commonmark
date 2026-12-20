extension CommonMark.Inline {
    public protocol Extension: Sendable, Hashable {
        var plainText: String { get }
    }
}
