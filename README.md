# commonmark

Use this package when you read Markdown as the CommonMark Spec 0.31.2 defines it, into a tree of CommonMark.Block and CommonMark.Inline values, or when you add syntax to Markdown: block starts, inline delimiters and nodes of your own.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/commonmark", branch: "main")`
- `.product(name: "CommonMark", package: "commonmark")`

## Products

- `CommonMark` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Laws

- Every example of the CommonMark Spec 0.31.2 parses to a document that `CommonMark.HTML` writes as the example's HTML, byte for byte.
- With `punctuation: .smart`, quotes become curly quotes, runs of hyphens become en and em dashes and `...` becomes an ellipsis, as the examples of cmark's `smart_punct.txt` state. With `.literal`, the default, text keeps them.
- A line ends at LF, CR or CR LF. U+0000 becomes U+FFFD.
- An entity reference is decoded only with a name from WHATWG HTML's named character references that ends in `;`, or as a decimal or hexadecimal number; a number that is zero or no Unicode scalar becomes U+FFFD.
- A link reference definition is not in the tree. A reference link holds the destination and title of the first definition of its label; labels match after case folding and collapsing whitespace.
- Adjacent text is one `text` inline.
- The starts of extensions are tried, in order, before CommonMark's own block starts. A start may take the last line of the open paragraph; the paragraph's earlier lines stay a paragraph. `Container.isEmpty` is true while the container a start sees holds no block yet, as a list item does on the line of its marker.
- A line for which an open extension block's `closes(_:)` is true closes that block and every block inside it, unless a code block or an HTML block is the innermost open block. The innermost such block is closed.
- A delimiter of an extension follows the flanking rules of `*`. A run its `accepts(run:)` refuses is text, and an opener and a closer pair when `pairs(opener:closer:)` gives the number of characters each gives up.
- `CommonMark.Document.destinations` gives the destination of each link in document order, repeats included, and `map(destinations:)` gives a copy with each of them replaced. Autolinks, reference links and links in an image's description count. The source of an image, a link in raw HTML and a link in an extension's node do not: the first is not a link, and the other two are not read.
