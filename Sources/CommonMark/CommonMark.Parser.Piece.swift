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
