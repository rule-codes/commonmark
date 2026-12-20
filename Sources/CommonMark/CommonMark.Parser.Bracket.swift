import ASCII

extension CommonMark.Parser {
    struct Bracket {
        let piece: Piece
        let isImage: Bool
        let position: Int
        let delimiter: Run?
        let quote: Run?
        var isActive = true
        var hasBracketAfter = false
    }
}
