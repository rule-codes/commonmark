import ASCII

extension CommonMark.Parser.Inlines {
    struct Bottom: Equatable {
        let character: Byte
        let canOpen: Bool
        let remainder: Int
    }
}
