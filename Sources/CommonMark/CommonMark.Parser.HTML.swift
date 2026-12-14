import ASCII
import Parser

extension CommonMark.Parser {
    enum HTML {}
}

extension CommonMark.Parser.HTML {
    typealias Grammar = CommonMark.Parser.Grammar

    static let closings = ["</script>", "</pre>", "</style>", "</textarea>"]

    static func blockEnds(_ type: Int, _ bytes: [Byte], from start: Int) -> Bool {
        let line = bytes[min(start, bytes.count)...]
        switch type {
        case 1:
            let lowered = ArraySlice(line.map(Grammar.Scan.lowercased))
            return closings.contains { contains($0, in: lowered) }

        case 2: return contains("-->", in: line)
        case 3: return contains("?>", in: line)
        case 4: return contains(">", in: line)
        case 5: return contains("]]>", in: line)
        default: return false
        }
    }

    static func contains(_ terminator: String, in line: Grammar.Input) -> Bool {
        var input = line
        return (try? Grammar.through(terminator).parse(&input)) != nil
    }
}
