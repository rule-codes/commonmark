import ASCII
import Parser

extension CommonMark.Parser.Grammar.Autolink {
    struct Email: Parsing {}
}

extension CommonMark.Parser.Grammar.Autolink.Email {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    static func local(_ byte: Byte) -> Bool {
        switch byte {
        case .ascii.exclamationMark, .ascii.numberSign, .ascii.dollarSign, .ascii.percentSign, .ascii.ampersand,
            .ascii.apostrophe, .ascii.asterisk, .ascii.plusSign, .ascii.slash, .ascii.equalsSign, .ascii.questionMark,
            .ascii.circumflexAccent, .ascii.underscore, .ascii.backtick, .ascii.leftCurlyBracket, .ascii.verticalLine,
            .ascii.rightCurlyBracket, .ascii.tilde, .ascii.hyphen, .ascii.period:
            true

        default:
            Grammar.Scan.isAlphanumeric(byte)
        }
    }

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard input.take(.ascii.lessThanSign), case let start = input.index,
            input.run(minimum: 1, where: Self.local) != nil, input.take(.ascii.commercialAt)
        else { throw .mismatch }
        repeat {
            guard Grammar.Scan.isAlphanumeric(input.first),
                let label = input.run(minimum: 1, maximum: 63, where: { Grammar.Scan.isAlphanumeric($0) || $0 == .ascii.hyphen }),
                Grammar.Scan.byte(input.bytes, label.upperBound &- 1) != .ascii.hyphen
            else { throw .mismatch }
        } while input.take(.ascii.period)
        let address = input.range(from: start)
        guard input.take(.ascii.greaterThanSign) else { throw .mismatch }
        return address
    }
}
