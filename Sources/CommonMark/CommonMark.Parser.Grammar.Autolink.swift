import ASCII
import Parser

extension CommonMark.Parser.Grammar {
    struct Autolink: Parsing {}
}

extension CommonMark.Parser.Grammar.Autolink {
    typealias Input = ArraySlice<Byte>

    typealias Output = ArraySlice<Byte>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard (try? Grammar.literal("<").parse(&input)) != nil else { throw .mismatch }
        let whole = input
        guard (try? Grammar.byte({ Grammar.Scan.isLetter($0) }).parse(&input)) != nil,
            (try? Grammar.run(Cardinal.one...Cardinal(31), Self.scheme).parse(&input)) != nil,
            (try? Grammar.literal(":").parse(&input)) != nil,
            (try? Grammar.run(Cardinal.zero..., Self.uri).parse(&input)) != nil
        else { throw .mismatch }
        let uri = whole[whole.startIndex..<input.startIndex]
        guard (try? Grammar.literal(">").parse(&input)) != nil else { throw .mismatch }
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
