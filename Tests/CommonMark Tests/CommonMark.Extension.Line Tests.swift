import ASCII
import CommonMark
import Testing
import Text

@Suite
struct `CommonMark.Extension.Line Tests` {
    typealias Line = CommonMark.Extension.Line
    typealias Passage = CommonMark.Extension.Passage

    static let bytes = [Byte](utf8: "abcde")

    static func line(at start: UInt) -> Line {
        Line(bytes.span, at: Text.Position(_unchecked: Ordinal(start)))
    }

    static func offsets(_ range: Text.Range?) -> Range<Int>? {
        range.map { CommonMark.Extent($0).offsets }
    }

    @Test
    func `a part of a line has its bytes and its place`() {
        let line = Self.line(at: 10)
        guard let part = line.part(1..<4) else {
            Issue.record("The part lies in the line.")
            return
        }
        #expect(part.bytes.count == 3)
        #expect(part.bytes[0] == Self.bytes[1])
        #expect(Self.offsets(part.range(of: 0..<3)) == 11..<14)
        #expect(Self.offsets(Self.line(at: 10).range(of: 5..<5)) == 15..<15)
    }

    @Test(arguments: [-1..<2, 0..<6, 6..<6, Int.min..<Int.max])
    func `a part that reaches outside the line is none`(_ part: Range<Int>) {
        #expect(Self.line(at: 10).range(of: part) == nil)
        #expect(Self.line(at: 10).part(part)?.bytes.count == nil)
    }

    @Test(arguments: [UInt.max, UInt(Int.max), UInt(Int.max / 2 - 4)])
    func `a line that starts past every text has no place`(_ start: UInt) {
        #expect(Self.line(at: start).range(of: 0..<1) == nil)
        var passage = Passage()
        passage.append(Self.line(at: start))
        #expect(passage.bytes == Self.bytes)
        #expect(passage.range == nil)
    }

    @Test
    func `a line may start at the last place a text can have`() {
        let last = Int.max / 2 - 5
        var passage = Passage()
        passage.append(Self.line(at: UInt(last)))
        passage.breakLine()
        #expect(Self.offsets(passage.range) == last..<last + 6)
    }

    @Test
    func `a passage that starts with a line break has the place of its first line`() {
        var passage = Passage()
        if let part = Self.line(at: 10).part(2..<2) { passage.append(part) }
        #expect(Self.offsets(passage.range) == 12..<12)
        passage.breakLine()
        #expect(Self.offsets(passage.range) == 12..<13)
    }

    @Test
    func `a passage goes on at the place of a line break it added`() {
        var passage = Passage()
        if let part = Self.line(at: 10).part(0..<2) { passage.append(part) }
        passage.breakLine()
        if let part = Self.line(at: 10).part(2..<4) { passage.append(part) }
        #expect(Self.offsets(passage.range) == 10..<14)
    }

    @Test
    func `a passage has a place while its lines follow each other`() {
        var passage = Passage()
        if let part = Self.line(at: 10).part(3..<5) { passage.append(part) }
        if let part = Self.line(at: 10).part(0..<2) { passage.append(part) }
        #expect(passage.bytes == [Byte](utf8: "deab"))
        #expect(passage.range == nil)
        passage.append(Self.line(at: 20))
        #expect(passage.range == nil)
    }

    @Test
    func `a passage that holds a line without a place has none`() {
        var before = Passage()
        before.append(Line(Self.bytes.span))
        before.append(Self.line(at: 0))
        #expect(before.range == nil)
        var after = Passage()
        after.append(Self.line(at: 0))
        after.append(Line(Self.bytes.span))
        #expect(after.range == nil)
    }
}
