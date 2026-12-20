import ASCII
import Parser

extension CommonMark.Parser {
    enum Grammar {}
}

extension CommonMark.Parser.Grammar {
    typealias Input = ArraySlice<Byte>

    typealias Scan = CommonMark.Parser.Scan

    static func literal(_ text: String) -> Swift.Slice<[Byte]>.Parser<Input> {
        [Byte](utf8: text).parser(for: Input.self)
    }

    static func starts(_ input: Input, with text: String) -> Bool {
        var probe = input
        return literal(text).attempt(&probe) != nil
    }

    static func run<Bounds: Cardinal.Range>(
        _ bounds: Bounds,
        _ predicate: @escaping (Byte) -> Bool
    ) -> Parser.Witness<Input, Input, Repetition<Bounds, Void>.Error> {
        Repetition(bounds, operation: Predicate<Byte> { predicate($0) }).parser(for: Input.self)
    }

    static func byte(_ predicate: @escaping (Byte) -> Bool) -> Predicate<Byte>.Parser<Input> {
        .init(Predicate { predicate($0) })
    }

    static func through(_ terminator: String) -> Search<[Byte]>.Selection.Parser<Input> {
        Search([Byte](utf8: terminator)).selecting(.end).parser(for: Input.self)
    }

    static func spacesOrTabs(_ input: inout Input) {
        input = input.drop { Scan.isSpaceOrTab($0) }
    }

    static func isLineEnd(_ input: Input) -> Bool {
        Scan.isLineEnd(input.first)
    }
}

extension Parsing where Input == ArraySlice<Byte>, Output: Copyable & Escapable {
    func match(_ bytes: [Byte], at start: Int) -> (output: Output, end: Int)? {
        guard start <= bytes.count else { return nil }
        var input = bytes[start...]
        do {
            let output = try parse(&input)
            return (output, input.startIndex)
        } catch {
            return nil
        }
    }
}

extension Parsing where Input == ArraySlice<Byte>, Output: Copyable & Escapable {
    func attempt(_ input: inout Input) -> Output? {
        do {
            return try parse(&input)
        } catch {
            return nil
        }
    }
}
