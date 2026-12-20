import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Autolink: Parsing {}
}

extension CommonMark.Parser.Grammar.Autolink {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard input.take(.ascii.lessThanSign) else { throw .mismatch }
        let start = input.index
        guard input.take(where: { Grammar.Scan.isLetter($0) }) != nil,
            input.run(minimum: 1, maximum: 31, where: Self.scheme) != nil,
            input.take(.ascii.colon),
            input.run(minimum: 0, where: Self.uri) != nil
        else { throw .mismatch }
        let uri = start..<input.index
        guard input.take(.ascii.greaterThanSign) else { throw .mismatch }
        return uri
    }

    static func scheme(_ byte: Byte) -> Bool {
        Grammar.Scan.isAlphanumeric(byte) || byte == .ascii.plusSign || byte == .ascii.period || byte == .ascii.hyphen
    }

    static func uri(_ byte: Byte) -> Bool {
        (!Grammar.Scan.isControlOrSpace(byte) || byte == .ascii.del) && byte != .ascii.lessThanSign
            && byte != .ascii.greaterThanSign
    }
}
