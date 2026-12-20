import ASCII
import Parser

extension CommonMark.Parser.Grammar.Autolink {
    struct Email: Parsing {}
}

extension CommonMark.Parser.Grammar.Autolink.Email {
    typealias Input = ArraySlice<Byte>

    typealias Output = ArraySlice<Byte>

    typealias Failure = CommonMark.Parser.Grammar.Error

    typealias Grammar = CommonMark.Parser.Grammar

    static let local = Set([Byte](utf8: "!#$%&'*+/=?^_`{|}~-."))

    func parse(_ input: inout Input) throws(Failure) -> Output {
        guard Grammar.literal("<").attempt(&input) != nil else { throw .mismatch }
        let whole = input
        guard Grammar.run(Cardinal.one..., { Grammar.Scan.isAlphanumeric($0) || Self.local.contains($0) }).attempt(&input) != nil,
            Grammar.literal("@").attempt(&input) != nil
        else { throw .mismatch }
        repeat {
            guard Grammar.Scan.isAlphanumeric(input.first),
                let label = Grammar.run(Cardinal.one...Cardinal(63), { Grammar.Scan.isAlphanumeric($0) || $0 == .ascii.hyphen }).attempt(&input),
                label.last != .ascii.hyphen
            else { throw .mismatch }
        } while Grammar.literal(".").attempt(&input) != nil
        let address = whole[whole.startIndex..<input.startIndex]
        guard Grammar.literal(">").attempt(&input) != nil else { throw .mismatch }
        return address
    }
}
