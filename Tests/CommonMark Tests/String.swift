extension String {
    var trimmed: String {
        String(drop { $0.isWhitespace }.trailingTrimmed)
    }
}
