import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Attribute: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Attribute {
    typealias Input = ArraySlice<Byte>

    typealias Output = Void

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    static func starts(_ byte: Byte?) -> Bool {
        guard let byte else { return false }
        return Grammar.Scan.isLetter(byte) || byte == .ascii.underscore || byte == .ascii.colon
    }

    static func continues(_ byte: Byte) -> Bool {
        Grammar.Scan.isAlphanumeric(byte) || byte == .ascii.underscore || byte == .ascii.period
            || byte == .ascii.colon || byte == .ascii.hyphen
    }

    static func unquoted(_ byte: Byte) -> Bool {
        (!Grammar.Scan.isControlOrSpace(byte) || byte == .ascii.del)
            && byte != .ascii.quotationMark && byte != .ascii.apostrophe && byte != .ascii.equalsSign
            && byte != .ascii.lessThanSign && byte != .ascii.greaterThanSign && byte != .ascii.backtick
    }

    func parse(_ input: inout Input) throws(Failure) {
        guard (try? Grammar.byte(Self.starts).parse(&input)) != nil else { throw .mismatch }
        _ = try? Grammar.run(Cardinal.zero..., Self.continues).parse(&input)
        var value = input
        Grammar.HTML.whitespace(&value)
        guard (try? Grammar.literal("=").parse(&value)) != nil else { return }
        Grammar.HTML.whitespace(&value)
        try Self.value(&value)
        input = value
    }

    static func value(_ input: inout Input) throws(Failure) {
        if let quote = try? Grammar.byte({ $0 == .ascii.apostrophe || $0 == .ascii.quotationMark }).parse(&input) {
            guard (try? Grammar.through(String(UnicodeScalar(quote.bitPattern))).parse(&input)) != nil else { throw .mismatch }
            return
        }
        guard (try? Grammar.run(Cardinal.one..., unquoted).parse(&input)) != nil else { throw .mismatch }
    }
}
