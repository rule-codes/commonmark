import ASCII
import Parser

extension CommonMark.Parser {
    enum Grammar {}
}

extension CommonMark.Parser.Grammar {
    typealias Scan = CommonMark.Parser.Scan

    static func decimal(_ input: inout Input, maximum digits: Int) -> Int? {
        number(&input, maximum: digits, radix: 10, where: { Scan.isDigit($0) })
    }

    static func hexadecimal(_ input: inout Input, maximum digits: Int) -> Int? {
        number(&input, maximum: digits, radix: 16, where: { Scan.isHexadecimal($0) })
    }

    static func number(_ input: inout Input, maximum digits: Int, radix: Int, where isDigit: (Byte) -> Bool) -> Int? {
        guard let range = input.run(minimum: 1, maximum: digits, where: isDigit) else { return nil }
        var value = 0
        let bytes = Scan.part(input.bytes, range)
        for index in bytes.indices {
            value = value &* radix &+ digit(bytes[index])
        }
        return value
    }

    static func digit(_ byte: Byte) -> Int {
        switch byte.bitPattern {
        case 0x30...0x39: Int(byte.bitPattern &- 0x30)
        case 0x41...0x46: Int(byte.bitPattern &- 0x37)
        default: Int(byte.bitPattern &- 0x57)
        }
    }
}

extension Parsing where Input == CommonMark.Parser.Grammar.Input, Output: Copyable & Escapable {
    func match(_ bytes: Span<Byte>, at start: Int) -> (output: Output, end: Int)? {
        var input = CommonMark.Parser.Grammar.Input(bytes, at: start)
        do {
            let output = try parse(&input)
            return (output, input.index)
        } catch {
            return nil
        }
    }

    func attempt(_ input: inout Input) -> Output? {
        var probe = input
        do {
            let output = try parse(&probe)
            input = probe
            return output
        } catch {
            return nil
        }
    }
}
