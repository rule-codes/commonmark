import ASCII

extension CommonMark.Parser {
    final class Piece {
        var text: [Byte]
        var node: CommonMark.Inline?
        var next: Piece?
        weak var previous: Piece?

        init(text: [Byte] = [], node: CommonMark.Inline? = nil) {
            self.text = text
            self.node = node
        }
    }
}

extension CommonMark.Parser.Piece {
    func insert(after piece: CommonMark.Parser.Piece) {
        next = piece.next
        previous = piece
        piece.next?.previous = self
        piece.next = self
    }

    func unlink() {
        previous?.next = next
        next?.previous = previous
        next = nil
        previous = nil
    }
}

extension CommonMark.Parser {
    final class Run {
        let character: Byte
        var count: Int
        let original: Int
        let canOpen: Bool
        let canClose: Bool
        let piece: Piece
        let rule: (any Delimiter)?
        var previous: Run?
        weak var next: Run?

        init(character: Byte, count: Int, canOpen: Bool, canClose: Bool, piece: Piece, rule: (any Delimiter)?) {
            self.character = character
            self.count = count
            self.original = count
            self.canOpen = canOpen
            self.canClose = canClose
            self.piece = piece
            self.rule = rule
        }
    }
}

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
