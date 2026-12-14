public import WHATWG_HTML

extension CommonMark.HTML {
    public enum Element: Sendable, Hashable {
        case paragraph(WHATWG.HTML.Paragraph.Element)
        case heading(Heading)
        case thematicBreak(WHATWG.HTML.ThematicBreak.Element)
        case preformattedText(WHATWG.HTML.PreformattedText.Element)
        case code(WHATWG.HTML.Code.Element, class: WHATWG.HTML.Class.Attribute?)
        case blockQuote(WHATWG.HTML.BlockQuote.Element)
        case unorderedList(WHATWG.HTML.UnorderedList.Element)
        case orderedList(WHATWG.HTML.OrderedList.Element)
        case listItem(WHATWG.HTML.ListItem.Element)
        case emphasis(WHATWG.HTML.Emphasis.Element)
        case strongImportance(WHATWG.HTML.StrongImportance.Element)
        case anchor(WHATWG.HTML.Anchor.Element, title: WHATWG.HTML.Title.Attribute?)
        case image(WHATWG.HTML.Image.Element, title: WHATWG.HTML.Title.Attribute?)
        case lineBreak(WHATWG.HTML.BR.Element)
    }
}
