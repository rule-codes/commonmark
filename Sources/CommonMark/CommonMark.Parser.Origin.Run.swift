extension CommonMark.Parser.Origin {
    struct Run: Sendable, Hashable {
        let offset: Int
        let source: Int
    }
}
