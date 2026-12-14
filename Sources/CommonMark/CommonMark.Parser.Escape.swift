import ASCII
import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.Parser {
    enum Escape {}
}

extension CommonMark.Parser.Escape {
    typealias Scan = CommonMark.Parser.Scan

    static func unescape(_ bytes: ArraySlice<Byte>) -> [Byte] {
        let source = Array(bytes)
        var result: [Byte] = []
        result.reserveCapacity(source.count)
        var index = 0
        while index < source.count {
            let byte = source[index]
            if byte == .ascii.backslash, Scan.isPunctuation(Scan.byte(source, index + 1)) {
                result.append(source[index + 1])
                index += 2
            } else if byte == .ascii.ampersand, let entity = reference(source, at: index) {
                result.append(contentsOf: entity.bytes)
                index += entity.length
            } else {
                result.append(byte)
                index += 1
            }
        }
        return result
    }

    static func reference(_ bytes: [Byte], at start: Int) -> (bytes: [Byte], length: Int)? {
        guard Scan.byte(bytes, start) == .ascii.ampersand else { return nil }
        var index = start + 1
        if Scan.byte(bytes, index) == .ascii.numberSign {
            index += 1
            var value = 0
            var digits = 0
            if Scan.byte(bytes, index) == .ascii.x || Scan.byte(bytes, index) == .ascii.X {
                index += 1
                while let next = Scan.byte(bytes, index), Scan.isHexadecimal(next), digits < 7 {
                    value = value * 16 + hexadecimal(next)
                    index += 1
                    digits += 1
                }
                guard digits >= 1, digits <= 6 else { return nil }
            } else {
                while let next = Scan.byte(bytes, index), Scan.isDigit(next), digits < 8 {
                    value = value * 10 + Int(Scan.code(next).flatMap(ASCII.Decimal.value) ?? 0)
                    index += 1
                    digits += 1
                }
                guard digits >= 1, digits <= 7 else { return nil }
            }
            guard Scan.byte(bytes, index) == .ascii.semicolon else { return nil }
            return (encode(value), index + 1 - start)
        }
        while Scan.isAlphanumeric(Scan.byte(bytes, index)), index - start <= 32 {
            index += 1
        }
        guard index > start + 1, Scan.byte(bytes, index) == .ascii.semicolon else { return nil }
        let name = String(decoding: bytes[(start + 1)...index], as: UTF8.self)
        guard let characters = WHATWG.HTML.Tokenizer.Reference.characters(named: name) else { return nil }
        return ([Byte](utf8: characters), index + 1 - start)
    }

    static func hexadecimal(_ byte: Byte) -> Int {
        Int(Scan.code(byte).flatMap(ASCII.Hexadecimal.value) ?? 0)
    }

    static func encode(_ value: Int) -> [Byte] {
        let scalar: Unicode.Scalar =
            if value != 0, let valid = Unicode.Scalar(UInt32(clamping: value)) { valid } else { "\u{FFFD}" }
        return [Byte](utf8: String(Character(scalar)))
    }
}
