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
        if let last = brackets.indices.last {
            brackets[last].hasBracketAfter = true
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
                code = Array(code.dropFirst().dropLast())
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

extension CommonMark.Parser.Inlines {
    typealias Unicode = CommonMark.Parser.Unicode

    mutating func delimiter(_ character: Byte) {
        let start = position
        let before = Unicode.scalar(bytes, before: start)
        let isQuote = character == .ascii.apostrophe || character == .ascii.quotationMark
        if isQuote {
            position += 1
        } else {
            while Scan.byte(bytes, position) == character { position += 1 }
        }
        let count = position - start
        let after = Unicode.scalar(bytes, at: position)
        let left =
            !Unicode.isWhitespace(after)
            && (!Unicode.isPunctuation(after) || Unicode.isWhitespace(before) || Unicode.isPunctuation(before))
        let right =
            !Unicode.isWhitespace(before)
            && (!Unicode.isPunctuation(before) || Unicode.isWhitespace(after) || Unicode.isPunctuation(after))
        let canOpen: Bool
        let canClose: Bool
        if character == .ascii.underscore {
            canOpen = left && (!right || Unicode.isPunctuation(before))
            canClose = right && (!left || Unicode.isPunctuation(after))
        } else if isQuote {
            canOpen = left && !right && before != "]" && before != ")"
            canClose = right
        } else {
            canOpen = left
            canClose = right
        }
        let text: [Byte] =
            if character == .ascii.apostrophe {
                [Byte](utf8: "\u{2019}")
            } else if character == .ascii.quotationMark {
                [Byte](utf8: canClose ? "\u{201D}" : "\u{201C}")
            } else {
                Array(bytes[start..<position])
            }
        let piece = append(text)
        let rule = character == .ascii.asterisk || character == .ascii.underscore || isQuote ? nil : rule(for: character)
        if let rule, !rule.accepts(run: count) {
            return
        }
        guard canOpen || canClose else { return }
        let run = Run(character: character, count: count, canOpen: canOpen, canClose: canClose, piece: piece)
        run.rule = rule
        if isQuote {
            run.previous = quotes
            quotes?.next = run
            quotes = run
            return
        }
        run.previous = top
        top?.next = run
        top = run
    }

    mutating func remove(_ run: Run) {
        run.previous?.next = run.next
        if let next = run.next {
            next.previous = run.previous
        } else {
            top = run.previous
        }
    }

    mutating func processEmphasis(bottom: Run?) {
        var openersBottom: [Bottom: Run] = [:]
        var closer = top
        while let current = closer, current.previous !== bottom {
            closer = current.previous
        }
        while let current = closer {
            guard current.canClose else {
                closer = current.next
                continue
            }
            let isEmphasis = current.character == .ascii.asterisk || current.character == .ascii.underscore
            let key =
                isEmphasis
                ? Bottom(character: current.character, canOpen: current.canOpen, remainder: current.original % 3)
                : Bottom(character: current.character, canOpen: false, remainder: 0)
            var opener = current.previous
            var found = false
            var used = 0
            while let candidate = opener, candidate !== bottom, candidate !== openersBottom[key] {
                if candidate.character == current.character, candidate.canOpen {
                    if isEmphasis {
                        let odd =
                            (current.canOpen || candidate.canClose) && current.original % 3 != 0
                            && (candidate.original + current.original) % 3 == 0
                        if !odd {
                            found = true
                            used = current.count >= 2 && candidate.count >= 2 ? 2 : 1
                            break
                        }
                    } else if let rule = current.rule, let pairs = rule.pairs(opener: candidate.count, closer: current.count) {
                        found = true
                        used = pairs
                        break
                    }
                }
                opener = candidate.previous
            }
            closer = if found, let opener { match(opener: opener, closer: current, used: used) } else { current.next }
            if !found {
                if let previous = current.previous {
                    openersBottom[key] = previous
                } else {
                    openersBottom.removeValue(forKey: key)
                }
                if !current.canOpen {
                    remove(current)
                }
            }
        }
        while let current = top, current !== bottom {
            remove(current)
        }
    }

    mutating func match(opener: Run, closer: Run, used: Int) -> Run? {
        opener.count -= used
        closer.count -= used
        opener.piece.text.removeLast(used)
        closer.piece.text.removeLast(used)
        let content = collect(after: opener.piece, before: closer.piece)
        let node: CommonMark.Inline
        if let rule = closer.rule {
            node = rule.node(content, characters: used)
        } else {
            node = used == 1 ? .emphasis(content) : .strong(content)
        }
        _ = replace(after: opener.piece, before: closer.piece, with: node)
        var between = closer.previous
        while let run = between, run !== opener {
            between = run.previous
            remove(run)
        }
        if opener.count == 0 {
            remove(opener.piece)
            remove(opener)
        }
        if closer.count == 0 {
            let next = closer.next
            remove(closer.piece)
            remove(closer)
            return next
        }
        return closer
    }

    mutating func removeQuote(_ run: Run) {
        run.previous?.next = run.next
        if let next = run.next {
            next.previous = run.previous
        } else {
            quotes = run.previous
        }
    }

    mutating func processQuotes(bottom: Run?) {
        var openersBottom: [Byte: Run] = [:]
        var closer = quotes
        while let current = closer, current.previous !== bottom {
            closer = current.previous
        }
        while let current = closer {
            closer = current.next
            guard current.canClose else { continue }
            let isSingle = current.character == .ascii.apostrophe
            var opener = current.previous
            while let candidate = opener, candidate !== bottom, candidate !== openersBottom[current.character] {
                if candidate.canOpen, candidate.character == current.character { break }
                opener = candidate.previous
            }
            if let candidate = opener, candidate === bottom || candidate === openersBottom[current.character] {
                opener = nil
            }
            current.piece.text = [Byte](utf8: isSingle ? "\u{2019}" : "\u{201D}")
            if let opener {
                opener.piece.text = [Byte](utf8: isSingle ? "\u{2018}" : "\u{201C}")
                var between = current.previous
                while let run = between, run !== opener {
                    between = run.previous
                    removeQuote(run)
                }
                removeQuote(opener)
                removeQuote(current)
            } else {
                openersBottom[current.character] = current.previous
                if !current.canOpen {
                    removeQuote(current)
                }
            }
        }
        while let current = quotes, current !== bottom {
            removeQuote(current)
        }
    }
}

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
