import ASCII

extension CommonMark.Parser {
    enum HTML {}
}

extension CommonMark.Parser.HTML {
    typealias Scan = CommonMark.Parser.Scan

    static func blockEnds(_ type: Int, _ bytes: Span<Byte>, from start: Int) -> Bool {
        let line = min(start, bytes.count)..<bytes.count
        switch type {
        case 1:
            return Scan.contains(bytes, line, "</script>", ignoringCase: true)
                || Scan.contains(bytes, line, "</pre>", ignoringCase: true)
                || Scan.contains(bytes, line, "</style>", ignoringCase: true)
                || Scan.contains(bytes, line, "</textarea>", ignoringCase: true)

        case 2: return Scan.contains(bytes, line, "-->", ignoringCase: false)
        case 3: return Scan.contains(bytes, line, "?>", ignoringCase: false)
        case 4: return Scan.contains(bytes, line, ">", ignoringCase: false)
        case 5: return Scan.contains(bytes, line, "]]>", ignoringCase: false)
        default: return false
        }
    }
}
