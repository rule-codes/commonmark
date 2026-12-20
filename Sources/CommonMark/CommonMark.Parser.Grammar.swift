import ASCII
import Parser

extension CommonMark.Parser {
    enum Grammar {}
}

extension CommonMark.Parser.Grammar {
    typealias Scan = CommonMark.Parser.Scan

    static func decimal(_ input: inout Input, maximum digits: Int) -> Int? {
        var probe = input
        guard let range = probe.run(minimum: 1, maximum: digits, where: { Scan.isDigit($0) }) else { return nil }
        var value = 0
        for index in range {
            value = value * 10 + Int(input.bytes[index].bitPattern &- 0x30)
        }
        input = probe
        return value
    }

    static func hexadecimal(_ input: inout Input, maximum digits: Int) -> Int? {
        var probe = input
        guard let range = probe.run(minimum: 1, maximum: digits, where: { Scan.isHexadecimal($0) }) else { return nil }
        var value = 0
        for index in range {
            let byte = input.bytes[index].bitPattern
            let digit: UInt8 =
                switch byte {
                case 0x30...0x39: byte &- 0x30
                case 0x41...0x46: byte &- 0x37
                default: byte &- 0x57
                }
            value = value * 16 + Int(digit)
        }
        input = probe
        return value
    }
}

extension Parsing where Input == CommonMark.Parser.Grammar.Input, Output: Copyable & Escapable {
    func match(_ bytes: Span<Byte>, at start: Int) -> (output: Output, end: Int)? {
        guard start <= bytes.count else { return nil }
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
