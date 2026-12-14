import ASCII

extension CommonMark.Parser {
    struct Inlines {
        let bytes: [Byte]
        let parser: CommonMark.Parser
        let references: References
        var position = 0
        let head = Piece()
        var tail: Piece
        var top: Run?
        var quotes: Run?
        var brackets: [Bracket] = []
        var backticks: [Int: Int] = [:]
        var scannedBackticks = false

        init(_ content: [Byte], parser: CommonMark.Parser, references: References) {
            var end = content.count
            while end > 0, Scan.isWhitespace(content[end - 1]) { end -= 1 }
            self.bytes = Array(content[..<end])
            self.parser = parser
            self.references = references
            self.tail = head
        }
    }
}

extension CommonMark.Parser.Inlines {
    typealias Scan = CommonMark.Parser.Scan
    typealias Link = CommonMark.Parser.Link
    typealias Piece = CommonMark.Parser.Piece
    typealias Run = CommonMark.Parser.Run

    var isSmart: Bool { parser.punctuation == .smart }

    mutating func parse() -> [CommonMark.Inline] {
        while position < bytes.count {
            parseOne()
        }
        processQuotes(bottom: nil)
        processEmphasis(bottom: nil)
        return collect(after: head, before: nil)
    }

    @discardableResult
    mutating func append(_ text: [Byte]) -> Piece {
        let piece = Piece(text: text)
        piece.insert(after: tail)
        tail = piece
        return piece
    }

    mutating func append(_ node: CommonMark.Inline) {
        let piece = Piece(node: node)
        piece.insert(after: tail)
        tail = piece
    }

    func collect(after start: Piece, before end: Piece?) -> [CommonMark.Inline] {
        var result: [CommonMark.Inline] = []
        var pending: [Byte] = []
        var current = start.next
        while let piece = current, piece !== end {
            if let node = piece.node {
                if !pending.isEmpty {
                    result.append(.text(String(decoding: pending, as: UTF8.self)))
                    pending.removeAll()
                }
                result.append(node)
            } else {
                pending.append(contentsOf: piece.text)
            }
            current = piece.next
        }
        if !pending.isEmpty {
            result.append(.text(String(decoding: pending, as: UTF8.self)))
        }
        return result
    }

    mutating func replace(after start: Piece, before end: Piece?, with node: CommonMark.Inline) -> Piece {
        var current = start.next
        while let piece = current, piece !== end {
            current = piece.next
            piece.unlink()
        }
        let piece = Piece(node: node)
        piece.insert(after: start)
        if end == nil {
            tail = piece
        }
        return piece
    }

    mutating func remove(_ piece: Piece) {
        if tail === piece, let previous = piece.previous {
            tail = previous
        }
        piece.unlink()
    }
}

extension CommonMark.Parser.Inlines {
    func isSpecial(_ byte: Byte) -> Bool {
        switch byte {
        case .ascii.lf, .ascii.backtick, .ascii.backslash, .ascii.ampersand, .ascii.lessThanSign,
            .ascii.asterisk, .ascii.underscore, .ascii.leftSquareBracket, .ascii.rightSquareBracket, .ascii.exclamationMark:
            return true

        case .ascii.apostrophe, .ascii.quotationMark, .ascii.hyphen, .ascii.period:
            return isSmart

        default:
            return rule(for: byte) != nil
        }
    }

    func rule(for byte: Byte) -> (any CommonMark.Parser.Delimiter)? {
        parser.delimiters.first { $0.character == byte }
    }

    mutating func parseOne() {
        let byte = bytes[position]
        switch byte {
        case .ascii.lf:
            newline()

        case .ascii.backtick:
            codeSpan()

        case .ascii.backslash:
            backslash()

        case .ascii.ampersand:
            position += 1
            if let entity = CommonMark.Parser.Escape.reference(bytes, at: position - 1) {
                position = entity.end
                append(entity.output)
            } else {
                append([byte])
            }

        case .ascii.lessThanSign:
            angle()

        case .ascii.asterisk, .ascii.underscore:
            delimiter(byte)

        case .ascii.apostrophe where isSmart, .ascii.quotationMark where isSmart:
            delimiter(byte)

        case .ascii.leftSquareBracket:
            position += 1
            let piece = append([byte])
            push(Bracket(piece: piece, isImage: false, position: position, delimiter: top, quote: quotes))

        case .ascii.exclamationMark:
            position += 1
            if Scan.byte(bytes, position) == .ascii.leftSquareBracket {
                position += 1
                let piece = append([Byte](utf8: "!["))
                push(Bracket(piece: piece, isImage: true, position: position, delimiter: top, quote: quotes))
            } else {
                append([byte])
            }

        case .ascii.rightSquareBracket:
            closeBracket()

        case .ascii.hyphen where isSmart:
            hyphens()

        case .ascii.period where isSmart:
            period()

        default:
            if rule(for: byte) != nil {
                delimiter(byte)
            } else {
                text()
            }
        }
    }

    typealias Bracket = CommonMark.Parser.Bracket

    mutating func push(_ bracket: Bracket) {
        if !brackets.isEmpty {
            brackets[brackets.count - 1].hasBracketAfter = true
        }
        brackets.append(bracket)
    }

    mutating func text() {
        let start = position
        position += 1
        while position < bytes.count, !isSpecial(bytes[position]) {
            position += 1
        }
        var end = position
        if Scan.byte(bytes, position) == .ascii.lf {
            while end > start, Scan.isWhitespace(bytes[end - 1]) { end -= 1 }
        }
        append(Array(bytes[start..<end]))
    }

    mutating func newline() {
        let breakPosition = position
        position += 1
        while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
        if breakPosition >= 2, bytes[breakPosition - 1] == .ascii.space, bytes[breakPosition - 2] == .ascii.space {
            append(.lineBreak)
        } else {
            append(.softBreak)
        }
    }

    mutating func backslash() {
        position += 1
        let next = Scan.byte(bytes, position)
        if let next, Scan.isPunctuation(next) {
            position += 1
            append([next])
        } else if next == .ascii.lf {
            position += 1
            while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
            append(.lineBreak)
        } else {
            append([.ascii.backslash])
        }
    }

    mutating func codeSpan() {
        let start = position
        while Scan.byte(bytes, position) == .ascii.backtick { position += 1 }
        let length = position - start
        if let end = closingBackticks(length) {
            var code = Array(bytes[position..<(end - length)])
            for index in code.indices where code[index] == .ascii.lf {
                code[index] = .ascii.space
            }
            if code.count >= 2, code.first == .ascii.space, code.last == .ascii.space, code.contains(where: { $0 != .ascii.space }) {
                code = Array(code[1..<(code.count - 1)])
            }
            position = end
            append(.code(String(decoding: code, as: UTF8.self)))
        } else {
            append(Array(bytes[start..<position]))
        }
    }

    mutating func closingBackticks(_ length: Int) -> Int? {
        if scannedBackticks, (backticks[length] ?? -1) <= position {
            return nil
        }
        var index = position
        while index < bytes.count {
            while index < bytes.count, bytes[index] != .ascii.backtick { index += 1 }
            if index >= bytes.count { break }
            let start = index
            while index < bytes.count, bytes[index] == .ascii.backtick { index += 1 }
            let count = index - start
            backticks[count] = start
            if count == length {
                return index
            }
        }
        scannedBackticks = true
        return nil
    }
}

extension CommonMark.Parser.Inlines {
    mutating func angle() {
        if let link = autolink() {
            append(link)
            return
        }
        if let end = CommonMark.Parser.Grammar.HTML.Inline().match(bytes, at: position)?.end {
            append(.html(String(decoding: bytes[position..<end], as: UTF8.self)))
            position = end
            return
        }
        position += 1
        append([.ascii.lessThanSign])
    }

    mutating func autolink() -> CommonMark.Inline? {
        if let uri = CommonMark.Parser.Grammar.Autolink().match(bytes, at: position) {
            let destination = String(decoding: uri.output, as: UTF8.self)
            position = uri.end
            return .link(.init(destination: destination, title: nil, content: [.text(destination)]))
        }
        if let email = CommonMark.Parser.Grammar.Autolink.Email().match(bytes, at: position) {
            let address = String(decoding: email.output, as: UTF8.self)
            position = email.end
            return .link(.init(destination: "mailto:" + address, title: nil, content: [.text(address)]))
        }
        return nil
    }
}

extension CommonMark.Parser.Inlines {
    mutating func hyphens() {
        let start = position
        while Scan.byte(bytes, position) == .ascii.hyphen { position += 1 }
        let count = position - start
        if count == 1 {
            append([.ascii.hyphen])
            return
        }
        var en = 0
        var em = 0
        if count % 3 == 0 {
            em = count / 3
        } else if count % 2 == 0 {
            en = count / 2
        } else if count % 3 == 2 {
            en = 1
            em = (count - 2) / 3
        } else {
            en = 2
            em = (count - 4) / 3
        }
        var text: [Byte] = []
        for _ in 0..<em { text.append(contentsOf: [Byte](utf8: "\u{2014}")) }
        for _ in 0..<en { text.append(contentsOf: [Byte](utf8: "\u{2013}")) }
        append(text)
    }

    mutating func period() {
        position += 1
        guard Scan.byte(bytes, position) == .ascii.period else {
            append([.ascii.period])
            return
        }
        position += 1
        if Scan.byte(bytes, position) == .ascii.period {
            position += 1
            append([Byte](utf8: "\u{2026}"))
        } else {
            append([Byte](utf8: ".."))
        }
    }
}
