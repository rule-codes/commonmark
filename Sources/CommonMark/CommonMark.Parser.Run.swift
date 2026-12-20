import ASCII

extension CommonMark.Parser {
    final class Run {
        let character: Byte
        var count: Int
        let original: Int
        let canOpen: Bool
        let canClose: Bool
        let piece: Piece
        var rule: (any Delimiter)?
        var previous: Run?
        weak var next: Run?

        init(character: Byte, count: Int, canOpen: Bool, canClose: Bool, piece: Piece) {
            self.character = character
            self.count = count
            self.original = count
            self.canOpen = canOpen
            self.canClose = canClose
            self.piece = piece
        }
    }
}
