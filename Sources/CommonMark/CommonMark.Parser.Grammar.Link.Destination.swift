import ASCII
import Parser

extension CommonMark.Parser.Grammar.Link {
    struct Destination: Parsing {}
}

extension CommonMark.Parser.Grammar.Link.Destination {
    typealias Input = CommonMark.Parser.Grammar.Input

    typealias Output = Range<Int>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    func parse(_ input: inout Input) throws(Failure) -> Output {
        if input.take(.ascii.lessThanSign) {
            return try angled(&input)
        }
        return try bare(&input)
    }

    func angled(_ input: inout Input) throws(Failure) -> Output {
        let start = input.index
        while let byte = input.first {
            switch byte {
            case .ascii.greaterThanSign:
                let raw = start..<input.index
                input.advance()
                return raw

            case .ascii.backslash:
                input.advance(by: 2)

            case .ascii.lf, .ascii.cr, .ascii.lessThanSign:
                throw .mismatch

            default:
                input.advance()
            }
        }
        throw .mismatch
    }

    func bare(_ input: inout Input) throws(Failure) -> Output {
        let start = input.index
        var depth = 0
        while let byte = input.first {
            if byte == .ascii.backslash, Grammar.Scan.isPunctuation(input.second) {
                input.advance(by: 2)
            } else if byte == .ascii.leftParenthesis {
                depth += 1
                input.advance()
                guard depth <= 32 else { throw .mismatch }
            } else if byte == .ascii.rightParenthesis {
                if depth == 0 { break }
                depth -= 1
                input.advance()
            } else if Grammar.Scan.isControlOrSpace(byte) {
                guard input.index != start else { throw .mismatch }
                break
            } else {
                input.advance()
            }
        }
        guard !input.isEmpty, depth == 0 else { throw .mismatch }
        return start..<input.index
    }
}
