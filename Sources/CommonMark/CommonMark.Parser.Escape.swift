import WHATWG_HTML
import WHATWG_HTML_Tokenizer

extension CommonMark.Parser {
    enum Escape {}
}

extension CommonMark.Parser.Escape {
    typealias Scan = CommonMark.Parser.Scan

    static func unescape(_ bytes: ArraySlice<UInt8>) -> [UInt8] {
        let source = Array(bytes)
        var result: [UInt8] = []
        result.reserveCapacity(source.count)
        var index = 0
        while index < source.count {
            let byte = source[index]
            if byte == UInt8(ascii: "\\"), Scan.isPunctuation(Scan.byte(source, index + 1)) {
                result.append(source[index + 1])
                index += 2
            } else if byte == UInt8(ascii: "&"), let entity = reference(source, at: index) {
                result.append(contentsOf: entity.bytes)
                index += entity.length
            } else {
                result.append(byte)
                index += 1
            }
        }
        return result
    }

    static func reference(_ bytes: [UInt8], at start: Int) -> (bytes: [UInt8], length: Int)? {
        guard Scan.byte(bytes, start) == UInt8(ascii: "&") else { return nil }
        var index = start + 1
        if Scan.byte(bytes, index) == UInt8(ascii: "#") {
            index += 1
            var value = 0
            var digits = 0
            if Scan.byte(bytes, index) == UInt8(ascii: "x") || Scan.byte(bytes, index) == UInt8(ascii: "X") {
                index += 1
                while let next = Scan.byte(bytes, index), Scan.isHexadecimal(next), digits < 7 {
                    value = value * 16 + hexadecimal(next)
                    index += 1
                    digits += 1
                }
                guard digits >= 1, digits <= 6 else { return nil }
            } else {
                while let next = Scan.byte(bytes, index), Scan.isDigit(next), digits < 8 {
                    value = value * 10 + Int(next - 0x30)
                    index += 1
                    digits += 1
                }
                guard digits >= 1, digits <= 7 else { return nil }
            }
            guard Scan.byte(bytes, index) == UInt8(ascii: ";") else { return nil }
            return (encode(value), index + 1 - start)
        }
        while Scan.isAlphanumeric(Scan.byte(bytes, index)), index - start <= 32 {
            index += 1
        }
        guard index > start + 1, Scan.byte(bytes, index) == UInt8(ascii: ";") else { return nil }
        let name = String(decoding: bytes[(start + 1)...index], as: UTF8.self)
        guard let characters = WHATWG.HTML.Tokenizer.Reference.characters(named: name) else { return nil }
        return (Array(characters.utf8), index + 1 - start)
    }

    static func hexadecimal(_ byte: UInt8) -> Int {
        switch byte {
        case 0x30...0x39: Int(byte - 0x30)
        case 0x41...0x46: Int(byte - 0x41 + 10)
        default: Int(byte - 0x61 + 10)
        }
    }

    static func encode(_ value: Int) -> [UInt8] {
        let scalar: Unicode.Scalar
        if value == 0 {
            scalar = "\u{FFFD}"
        } else if let valid = Unicode.Scalar(UInt32(clamping: value)) {
            scalar = valid
        } else {
            scalar = "\u{FFFD}"
        }
        return Array(String(Character(scalar)).utf8)
    }
}
