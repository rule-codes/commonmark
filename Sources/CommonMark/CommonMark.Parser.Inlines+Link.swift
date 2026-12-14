import ASCII

extension CommonMark.Parser.Inlines {
    mutating func closeBracket() {
        position += 1
        let initial = position
        guard let opener = brackets.last else {
            append([.ascii.rightSquareBracket])
            return
        }
        guard opener.isActive else {
            brackets.removeLast()
            append([.ascii.rightSquareBracket])
            return
        }
        var destination: String?
        var title: String?
        if Scan.byte(bytes, position) == .ascii.leftParenthesis,
            case let start = Link.spaces(bytes, from: position + 1),
            let parsed = CommonMark.Parser.Grammar.Link.Destination().match(bytes, at: start)
        {
            let titleStart = Link.spaces(bytes, from: parsed.end)
            var titleEnd = titleStart
            var raw: ArraySlice<Byte>?
            if titleStart != parsed.end, let candidate = CommonMark.Parser.Grammar.Link.Title().match(bytes, at: titleStart) {
                raw = candidate.output
                titleEnd = candidate.end
            }
            let end = Link.spaces(bytes, from: titleEnd)
            if Scan.byte(bytes, end) == .ascii.rightParenthesis {
                position = end + 1
                destination = String(decoding: CommonMark.Parser.Escape.unescape(parsed.output), as: UTF8.self)
                title = raw.map { String(decoding: CommonMark.Parser.Escape.unescape($0), as: UTF8.self) }
            }
        }
        if destination == nil {
            var label: ArraySlice<Byte>?
            if let parsed = CommonMark.Parser.Grammar.Link.Label().match(bytes, at: position) {
                position = parsed.end
                if !Scan.trimmed(Array(parsed.output)).isEmpty {
                    label = parsed.output
                }
            } else {
                position = initial
            }
            if label == nil, !opener.hasBracketAfter {
                label = bytes[opener.position..<(initial - 1)]
            }
            if let label, let definition = references.definition(for: label) {
                destination = definition.destination
                title = definition.title
            }
        }
        guard let destination else {
            brackets.removeLast()
            position = initial
            append([.ascii.rightSquareBracket])
            return
        }
        processQuotes(bottom: opener.quote)
        processEmphasis(bottom: opener.delimiter)
        let content = collect(after: opener.piece, before: nil)
        let node: CommonMark.Inline =
            opener.isImage
            ? .image(.init(source: destination, title: title, description: content))
            : .link(.init(destination: destination, title: title, content: content))
        let piece = replace(after: opener.piece, before: nil, with: node)
        remove(opener.piece)
        tail = piece
        brackets.removeLast()
        if !opener.isImage {
            for index in brackets.indices where !brackets[index].isImage {
                brackets[index].isActive = false
            }
        }
    }
}
