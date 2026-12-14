extension CommonMark.Inline {
    public protocol Extension: Sendable {
        var plainText: String { get }
    }
}
