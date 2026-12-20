import ASCII

extension CommonMark.Parser {
    struct References: Sendable {
        var definitions: [String: Definition] = [:]
    }
}

extension CommonMark.Parser.References {
    typealias Scan = CommonMark.Parser.Scan
    typealias Link = CommonMark.Parser.Link

    func definition(for label: Span<Byte>) -> Definition? {
        guard !definitions.isEmpty, let key = Link.normalized(label) else { return nil }
        return definitions[key]
    }

    mutating func define(from content: Span<Byte>) -> Int {
        var consumed = 0
        while let end = defineOne(content, at: consumed) {
            consumed = end
        }
        return consumed
    }

    mutating func defineOne(_ bytes: Span<Byte>, at start: Int) -> Int? {
        guard Scan.byte(bytes, start) == .ascii.leftSquareBracket,
            let label = CommonMark.Parser.Grammar.Link.Label().match(bytes, at: start),
            Scan.hasContent(bytes, label.output),
            Scan.byte(bytes, label.end) == .ascii.colon
        else { return nil }
        var index = Link.spacesWithOneLineEnd(bytes, from: label.end + 1)
        guard let destination = CommonMark.Parser.Grammar.Link.Destination().match(bytes, at: index) else { return nil }
        if destination.output.isEmpty, Scan.byte(bytes, index) != .ascii.lessThanSign { return nil }
        index = destination.end
        let beforeTitle = index
        index = Link.spacesWithOneLineEnd(bytes, from: index)
        var title: Range<Int>?
        if index != beforeTitle, let parsed = CommonMark.Parser.Grammar.Link.Title().match(bytes, at: index) {
            title = parsed.output
            index = parsed.end
        } else {
            index = beforeTitle
        }
        var end = lineEnd(bytes, from: index)
        if end == nil, title != nil {
            title = nil
            end = lineEnd(bytes, from: beforeTitle)
        }
        guard let end else { return nil }
        if let key = Link.normalized(bytes.extracting(label.output)), definitions[key] == nil {
            var text: String?
            if let title {
                text = CommonMark.Parser.Escape.unescape(bytes.extracting(title))
            }
            definitions[key] = Definition(
                destination: CommonMark.Parser.Escape.unescape(bytes.extracting(destination.output)),
                title: text
            )
        }
        return end
    }

    func lineEnd(_ bytes: Span<Byte>, from start: Int) -> Int? {
        var index = start
        while Scan.isSpaceOrTab(Scan.byte(bytes, index)) { index += 1 }
        if index >= bytes.count { return index }
        if bytes[index] == .ascii.lf { return index + 1 }
        return nil
    }
}
