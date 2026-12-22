import ASCII

extension CommonMark.Parser {
    struct Run {
        let character: Byte
        var count: Int
        let original: Int
        let canOpen: Bool
        let canClose: Bool
        let piece: Int
        var rule: (any CommonMark.Extension.Delimiter)?
        var previous: Int?
        var next: Int?

        init(character: Byte, count: Int, canOpen: Bool, canClose: Bool, piece: Int) {
            self.character = character
            self.count = count
            self.original = count
            self.canOpen = canOpen
            self.canClose = canClose
            self.piece = piece
        }
    }
}
