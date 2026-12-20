extension CommonMark.Parser {
    struct Bracket {
        let piece: Int
        let isImage: Bool
        let position: Int
        let delimiter: Int?
        let quote: Int?
        var isActive = true
        var hasBracketAfter = false
    }
}
