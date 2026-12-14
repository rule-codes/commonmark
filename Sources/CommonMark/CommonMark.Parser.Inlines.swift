extension CommonMark.Parser {
    struct Inlines {
        let bytes: [UInt8]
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

        init(_ content: [UInt8], parser: CommonMark.Parser, references: References) {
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
    mutating func append(_ text: [UInt8]) -> Piece {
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
        var pending: [UInt8] = []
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
    func isSpecial(_ byte: UInt8) -> Bool {
        switch byte {
        case 0x0A, UInt8(ascii: "`"), UInt8(ascii: "\\"), UInt8(ascii: "&"), UInt8(ascii: "<"),
            UInt8(ascii: "*"), UInt8(ascii: "_"), UInt8(ascii: "["), UInt8(ascii: "]"), UInt8(ascii: "!"):
            return true

        case UInt8(ascii: "'"), UInt8(ascii: "\""), UInt8(ascii: "-"), UInt8(ascii: "."):
            return isSmart

        default:
            return rule(for: byte) != nil
        }
    }

    func rule(for byte: UInt8) -> (any CommonMark.Parser.Delimiter)? {
        parser.delimiters.first { $0.character == byte }
    }

    mutating func parseOne() {
        let byte = bytes[position]
        switch byte {
        case 0x0A:
            newline()

        case UInt8(ascii: "`"):
            codeSpan()

        case UInt8(ascii: "\\"):
            backslash()

        case UInt8(ascii: "&"):
            position += 1
            if let entity = CommonMark.Parser.Escape.reference(bytes, at: position - 1) {
                position += entity.length - 1
                append(entity.bytes)
            } else {
                append([byte])
            }

        case UInt8(ascii: "<"):
            angle()

        case UInt8(ascii: "*"), UInt8(ascii: "_"):
            delimiter(byte)

        case UInt8(ascii: "'") where isSmart, UInt8(ascii: "\"") where isSmart:
            delimiter(byte)

        case UInt8(ascii: "["):
            position += 1
            let piece = append([byte])
            push(Bracket(piece: piece, isImage: false, position: position, delimiter: top, quote: quotes))

        case UInt8(ascii: "!"):
            position += 1
            if Scan.byte(bytes, position) == UInt8(ascii: "[") {
                position += 1
                let piece = append(Array("![".utf8))
                push(Bracket(piece: piece, isImage: true, position: position, delimiter: top, quote: quotes))
            } else {
                append([byte])
            }

        case UInt8(ascii: "]"):
            closeBracket()

        case UInt8(ascii: "-") where isSmart:
            hyphens()

        case UInt8(ascii: ".") where isSmart:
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
        if Scan.byte(bytes, position) == 0x0A {
            while end > start, Scan.isWhitespace(bytes[end - 1]) { end -= 1 }
        }
        append(Array(bytes[start..<end]))
    }

    mutating func newline() {
        let breakPosition = position
        position += 1
        while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
        if breakPosition >= 2, bytes[breakPosition - 1] == 0x20, bytes[breakPosition - 2] == 0x20 {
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
        } else if next == 0x0A {
            position += 1
            while Scan.isSpaceOrTab(Scan.byte(bytes, position)) { position += 1 }
            append(.lineBreak)
        } else {
            append([UInt8(ascii: "\\")])
        }
    }

    mutating func codeSpan() {
        let start = position
        while Scan.byte(bytes, position) == UInt8(ascii: "`") { position += 1 }
        let length = position - start
        if let end = closingBackticks(length) {
            var code = Array(bytes[position..<(end - length)])
            for index in code.indices where code[index] == 0x0A {
                code[index] = 0x20
            }
            if code.count >= 2, code.first == 0x20, code.last == 0x20, code.contains(where: { $0 != 0x20 }) {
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
            while index < bytes.count, bytes[index] != UInt8(ascii: "`") { index += 1 }
            if index >= bytes.count { break }
            let start = index
            while index < bytes.count, bytes[index] == UInt8(ascii: "`") { index += 1 }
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
        if let end = CommonMark.Parser.HTML.inline(bytes, at: position) {
            append(.html(String(decoding: bytes[position..<end], as: UTF8.self)))
            position = end
            return
        }
        position += 1
        append([UInt8(ascii: "<")])
    }

    mutating func autolink() -> CommonMark.Inline? {
        let start = position + 1
        var index = start
        if Scan.isLetter(Scan.byte(bytes, index)) {
            index += 1
            while let byte = Scan.byte(bytes, index),
                Scan.isAlphanumeric(byte) || byte == UInt8(ascii: "+") || byte == UInt8(ascii: ".")
                    || byte == UInt8(ascii: "-")
            {
                index += 1
            }
            let scheme = index - start
            if scheme >= 2, scheme <= 32, Scan.byte(bytes, index) == UInt8(ascii: ":") {
                index += 1
                while let byte = Scan.byte(bytes, index), byte > 0x20, byte != UInt8(ascii: "<"),
                    byte != UInt8(ascii: ">")
                {
                    index += 1
                }
                if Scan.byte(bytes, index) == UInt8(ascii: ">") {
                    let uri = String(decoding: bytes[start..<index], as: UTF8.self)
                    position = index + 1
                    return .link(.init(destination: uri, title: nil, content: [.text(uri)]))
                }
            }
        }
        if let end = email(from: start) {
            let address = String(decoding: bytes[start..<end], as: UTF8.self)
            position = end + 1
            return .link(.init(destination: "mailto:" + address, title: nil, content: [.text(address)]))
        }
        return nil
    }

    func email(from start: Int) -> Int? {
        var index = start
        let local = Array("!#$%&'*+/=?^_`{|}~-.".utf8)
        while let byte = Scan.byte(bytes, index), Scan.isAlphanumeric(byte) || local.contains(byte) {
            index += 1
        }
        guard index > start, Scan.byte(bytes, index) == UInt8(ascii: "@") else { return nil }
        index += 1
        while true {
            guard Scan.isAlphanumeric(Scan.byte(bytes, index)) else { return nil }
            let labelStart = index
            while let byte = Scan.byte(bytes, index), Scan.isAlphanumeric(byte) || byte == UInt8(ascii: "-") {
                index += 1
            }
            guard index - labelStart <= 63, bytes[index - 1] != UInt8(ascii: "-") else { return nil }
            if Scan.byte(bytes, index) == UInt8(ascii: ".") {
                index += 1
                continue
            }
            return Scan.byte(bytes, index) == UInt8(ascii: ">") ? index : nil
        }
    }
}

extension CommonMark.Parser.Inlines {
    mutating func hyphens() {
        let start = position
        while Scan.byte(bytes, position) == UInt8(ascii: "-") { position += 1 }
        let count = position - start
        if count == 1 {
            append([UInt8(ascii: "-")])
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
        var text: [UInt8] = []
        for _ in 0..<em { text.append(contentsOf: Array("\u{2014}".utf8)) }
        for _ in 0..<en { text.append(contentsOf: Array("\u{2013}".utf8)) }
        append(text)
    }

    mutating func period() {
        position += 1
        guard Scan.byte(bytes, position) == UInt8(ascii: ".") else {
            append([UInt8(ascii: ".")])
            return
        }
        position += 1
        if Scan.byte(bytes, position) == UInt8(ascii: ".") {
            position += 1
            append(Array("\u{2026}".utf8))
        } else {
            append(Array("..".utf8))
        }
    }
}
