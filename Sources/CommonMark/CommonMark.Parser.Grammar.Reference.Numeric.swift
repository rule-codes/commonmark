import ASCII
import Parser

extension CommonMark.Parser.Grammar.Reference {
    struct Numeric: Parsing {}
}

extension CommonMark.Parser.Grammar.Reference.Numeric {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = String

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard input.take("&#") else { throw .mismatch }
        let value: Int? =
            if input.take(where: { $0 == .ascii.x || $0 == .ascii.X }) != nil {
                Grammar.hexadecimal(&input, maximum: 6)
            } else {
                Grammar.decimal(&input, maximum: 7)
            }
        guard let value, input.take(.ascii.semicolon) else { throw .mismatch }
        let scalar: Unicode.Scalar = if value != 0, let valid = Unicode.Scalar(UInt32(clamping: value)) { valid } else { "\u{FFFD}" }
        return String(Character(scalar))
    }
}
