import ASCII

extension CommonMark.Parser.References {
    struct Definition: Sendable {
        let destination: String
        let title: String?
    }
}
