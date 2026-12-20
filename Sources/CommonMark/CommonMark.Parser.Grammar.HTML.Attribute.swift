import ASCII
import Parser

extension CommonMark.Parser.Grammar.HTML {
    struct Attribute: Parsing {}
}

extension CommonMark.Parser.Grammar.HTML.Attribute {
    typealias Input = CommonMark.Parser.Grammar.Input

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
        guard input.take(where: { Self.starts($0) }) != nil else { throw .mismatch }
        _ = input.run(minimum: 0, where: Self.continues)
        var value = input
        Grammar.HTML.whitespace(&value)
        guard value.take(.ascii.equalsSign) else { return }
        Grammar.HTML.whitespace(&value)
        try Self.value(&value)
        input = value
    }

    static func value(_ input: inout Input) throws(Failure) {
        if let quote = input.take(where: { $0 == .ascii.apostrophe || $0 == .ascii.quotationMark }) {
            while let byte = input.first {
                input.advance()
                if byte == quote { return }
            }
            throw .mismatch
        }
        guard input.run(minimum: 1, where: unquoted) != nil else { throw .mismatch }
    }
}
