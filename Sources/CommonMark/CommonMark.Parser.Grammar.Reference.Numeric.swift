import ASCII
import Cursor
import Parser

extension CommonMark.Parser.Grammar.Reference {
    struct Numeric: Parsing {}
}

extension CommonMark.Parser.Grammar.Reference.Numeric {
    typealias Input = ArraySlice<Byte>

    typealias Output = [Byte]

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard Grammar.literal("&#").attempt(&input) != nil else { throw .mismatch }
        let value: UInt32? =
            if Grammar.byte({ $0 == .ascii.x || $0 == .ascii.X }).attempt(&input) != nil {
                ASCII.Hexadecimal.Parser<Input, UInt32>(count: .atMost(6)).attempt(&input)
            } else {
                ASCII.Decimal.Parser<Input, UInt32>(count: .atMost(7)).attempt(&input)
            }
        guard let value, Grammar.literal(";").attempt(&input) != nil else { throw .mismatch }
        let scalar: Unicode.Scalar = if value != 0, let valid = Unicode.Scalar(value) { valid } else { "\u{FFFD}" }
        return [Byte](utf8: String(Character(scalar)))
    }
}
