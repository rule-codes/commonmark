extension CommonMark.Parser {
    struct Piece {
        var kind: Kind
        var lower = 0
        var upper = 0
        var previous: Int?
        var next: Int?
    }
}
