extension CommonMark.Parser {
    struct Piece {
        var kind: Kind
        var previous: Int?
        var next: Int?
    }
}
