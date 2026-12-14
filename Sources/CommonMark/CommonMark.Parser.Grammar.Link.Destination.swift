import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Destination: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Destination {
    typealias Input = ArraySlice<Byte>

    typealias Output = ArraySlice<Byte>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        if (try? Grammar.literal("<").parse(&input)) != nil {
            return try angled(&input)
        }
        return try bare(&input)
    }

    func angled(_ input: inout Input) throws(Failure) -> Output {
        let whole = input
        let start = input.startIndex
        while let byte = input.first {
            switch byte {
            case .ascii.greaterThanSign:
                let raw = whole[start..<input.startIndex]
                input = input.dropFirst()
                return raw

            case .ascii.backslash:
                input = input.dropFirst(2)

            case .ascii.lf, .ascii.cr, .ascii.lessThanSign:
                throw .mismatch

            default:
                input = input.dropFirst()
            }
        }
        throw .mismatch
    }

    func bare(_ input: inout Input) throws(Failure) -> Output {
        let whole = input
        let start = input.startIndex
        var depth = 0
        while let byte = input.first {
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.dropFirst().first) {
                input = input.dropFirst(2)
            } else if byte == .ascii.leftParenthesis {
                depth += 1
                input = input.dropFirst()
                guard depth <= 32 else { throw .mismatch }
            } else if byte == .ascii.rightParenthesis {
                if depth == 0 { break }
                depth -= 1
                input = input.dropFirst()
            } else if Grammar.Scan.isControlOrSpace(byte) {
                guard input.startIndex != start else { throw .mismatch }
                break
            } else {
                input = input.dropFirst()
            }
        }
        guard !input.isEmpty, depth == 0 else { throw .mismatch }
        return whole[start..<input.startIndex]
    }
}
