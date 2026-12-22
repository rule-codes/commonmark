extension CommonMark.Parser {
    struct Opening {
        let block: any Block
        let length: Int?
        let paragraph: CommonMark.Extension.Paragraph
    }
}
