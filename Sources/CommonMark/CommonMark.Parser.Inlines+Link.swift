extension CommonMark.Parser.Inlines {
    mutating func closeBracket() {
        position += 1
        let initial = position
        guard let opener = brackets.last else {
            append([UInt8(ascii: "]")])
            return
        }
        guard opener.isActive else {
            brackets.removeLast()
            append([UInt8(ascii: "]")])
            return
        }
        var destination: String?
        var title: String?
        if Scan.byte(bytes, position) == UInt8(ascii: "("),
            case let start = Link.spaces(bytes, from: position + 1),
            let parsed = Link.destination(bytes, at: start)
        {
            let titleStart = Link.spaces(bytes, from: parsed.end)
            var titleEnd = titleStart
            var raw: ArraySlice<UInt8>?
            if titleStart != parsed.end, let candidate = Link.title(bytes, at: titleStart) {
                raw = candidate.raw
                titleEnd = candidate.end
            }
            let end = Link.spaces(bytes, from: titleEnd)
            if Scan.byte(bytes, end) == UInt8(ascii: ")") {
                position = end + 1
                destination = String(decoding: CommonMark.Parser.Escape.unescape(parsed.raw), as: UTF8.self)
                title = raw.map { String(decoding: CommonMark.Parser.Escape.unescape($0), as: UTF8.self) }
            }
        }
        if destination == nil {
            var label: ArraySlice<UInt8>?
            if let parsed = Link.label(bytes, at: position) {
                position = parsed.end
                if !Scan.trimmed(Array(parsed.raw)).isEmpty {
                    label = parsed.raw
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
            append([UInt8(ascii: "]")])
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
