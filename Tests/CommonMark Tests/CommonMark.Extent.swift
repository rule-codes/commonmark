import CommonMark
import Text

extension CommonMark.Extent {
    var offsets: Range<Int> {
        Int(bitPattern: range.start)..<Int(bitPattern: range.end)
    }

    func text(in source: String) -> String {
        String(decoding: Array(source.utf8)[offsets], as: UTF8.self)
    }

    static func isOrdered(_ extents: [Self], in outer: Range<Int>) -> Bool {
        var start = outer.lowerBound
        for extent in extents {
            guard extent.offsets.lowerBound >= start, extent.offsets.upperBound <= outer.upperBound,
                isOrdered(extent.children, in: extent.offsets)
            else { return false }
            start = extent.offsets.upperBound
        }
        return true
    }
}

extension CommonMark.Document {
    static func texts(_ source: String, _ parser: CommonMark.Parser = CommonMark.Parser()) -> [String] {
        parser.located(source).extents.map { $0.text(in: source) }
    }
}
