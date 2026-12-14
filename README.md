# commonmark

Use this package when you read Markdown as the CommonMark Spec, version 0.31.2 (https://spec.commonmark.org/0.31.2/), defines it. Parse with `CommonMark.Document(parsing:)` or `CommonMark.Parser.parse(_:)`; the result is a tree of `CommonMark.Block` and `CommonMark.Inline` values. An extension of the syntax, such as GitHub Flavored Markdown or DocC directives, adds block starts through `CommonMark.Parser.Start` and `CommonMark.Parser.Block`, inline delimiters through `CommonMark.Parser.Delimiter`, and its own nodes through `CommonMark.Block.Extension` and `CommonMark.Inline.Extension`. The product `CommonMark Test Support` writes a document as the HTML of the specification's examples. To render Markdown in a page, use markdown-html-render.

## Laws

- Every example of the CommonMark Spec 0.31.2 parses to a document that `CommonMark.HTML` writes as the example's HTML, byte for byte.
- With `punctuation: .smart`, quotes become curly quotes, runs of hyphens become en and em dashes and `...` becomes an ellipsis, as the examples of cmark's `smart_punct.txt` state. With `.literal`, the default, text keeps them.
- A line ends at LF, CR or CR LF. U+0000 becomes U+FFFD.
- An entity reference is decoded only with a name from WHATWG HTML's named character references that ends in `;`, or as a decimal or hexadecimal number; a number that is zero or no Unicode scalar becomes U+FFFD.
- A link reference definition is not in the tree. A reference link holds the destination and title of the first definition of its label; labels match after case folding and collapsing whitespace.
- Adjacent text is one `text` inline.
- The starts of extensions are tried, in order, before CommonMark's own block starts. A start may take the last line of the open paragraph; the paragraph's earlier lines stay a paragraph.
- A line for which an open extension block's `closes(_:)` is true closes that block and every block inside it, unless a code block or an HTML block is the innermost open block. The innermost such block is closed.
- A delimiter of an extension follows the flanking rules of `*`. A run its `accepts(run:)` refuses is text, and an opener and a closer pair when `pairs(opener:closer:)` gives the number of characters each gives up.

The test examples are taken from the CommonMark Spec and from cmark's `smart_punct.txt`, by John MacFarlane, under CC BY-SA 4.0.
