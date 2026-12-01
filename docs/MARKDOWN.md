# Markdown rendering

[简体中文](MARKDOWN.zh.md) · **English**

Thought bodies support Markdown. It is enabled by default and can be turned off
under **Settings → Reading → Markdown rendering**.

The syntax is based on **CommonMark 0.31.2**, plus **GFM 0.29** tables, task
lists, strikethrough and extended autolinks. There is one additional
`==highlight==` extension.

## Supported syntax

| Syntax | Sample | Result |
| --- | --- | --- |
| ATX heading | `# H1` ~ `###### H6` | Larger type + bold; trailing `##` closing sequence |
| Setext heading | text followed by `===` / `---` | H1 / H2 |
| Bold | `**text**` / `__text__` | Bold |
| Italic | `*text*` / `_text_` | Italic (intraword underscores stay literal) |
| Bold italic | `***text***` | Emphasis wrapping strong (CommonMark order) |
| Strikethrough | `~~text~~` | Strikethrough (GFM) |
| Highlight | `==text==` | Amber background (extension) |
| Inline code | `` `code` `` / ``` ``a ` b`` ``` | Monospace + background; multiple backticks and edge-space rules |
| Link | `[text](https://…)` | Underlined link in the theme color |
| Reference link | `[text][label]`, `[label][]`, `[label]` | Uses `[label]: /url "title"` |
| Autolink | `<https://…>`, bare `https://…`, `www.…`, email | GFM extended autolinks |
| Image | `![alt](https://…)` | Shows a `🖼 alt` placeholder (no remote loading) |
| Bullet list | `- item` / `* item` / `+ item` | Dots; nesting and loose/tight lists |
| Ordered list | `1. item` / `1) item` | Numbers; keeps the starting number |
| Task list | `- [ ] todo` / `- [x] done` | Checkboxes (GFM) |
| Block quote | `> quote` | Left rule + muted color; lazy continuation |
| Indented code | 4 leading spaces or a tab | Monospace, preserves indentation |
| Fenced code | `~~~lang` … `~~~` | Monospace + background + language label; closes on an equal or longer fence |
| Table | `\| A \| B \|` + `\| :--- \| ---: \|` | Bold header, alignment, horizontal scroll; `\|` escape |
| Thematic break | `---` / `***` / `___` | Thin rule |
| Entity | `&amp;`, `&#65;`, `&#x1F600;` | Full HTML5 named and numeric entities |
| Hard break | two trailing spaces, or trailing `\` | Forced line break inside a paragraph |
| Escape | `\*`, `\|`, `` \` `` | ASCII punctuation only |

Ordinary line breaks inside a paragraph are preserved, which suits journaling.
(CommonMark folds soft breaks into spaces; this is a deliberate deviation.)
HTML comments (`<!-- … -->`) and tags are never executed: comments are hidden
and tags are displayed as literal text.

## Security

- Raw HTML is never rendered or executed. `<script>` or `<img onerror>` is
  shown as text.
- Remote images are not loaded; image syntax becomes a placeholder, avoiding
  tracking pixels and unexpected network requests.
- Only `http`, `https` and `mailto` links are tappable. `javascript:`, `data:`
  and other schemes stay plain text.
- On desktop, a failed link open falls back to copying it to the clipboard.

## Editor

Above the body field is a Markdown toolbar: heading, bold, italic,
strikethrough, highlight, inline code, list, quote and link. With a selection,
the button wraps it; with no selection, it inserts a selected placeholder.

The **Preview / Edit** toggle renders the current text live.

## Performance

- `Markdown.parse` scans the source once and caches the result by source text
  (LRU, 256 entries).
- Rebuilding the same thought in lists, search or tags does not re-parse it.
- Headings and paragraphs become a single `Text.rich`; only code blocks, tables
  and list items create extra widgets.
- Emphasis uses CommonMark's delimiter-stack algorithm, matching in order
  without backtracking.
- Link gesture recognizers are reused by URL and disposed with the widget.
- Search terms are split again inside inline nodes, so hits inside bold/italic
  text still highlight.
- Trash, yearly review and other summaries use `MdDocument.plainText` to strip
  markers.

## Conformance

The official CommonMark 0.31.2 and GFM 0.29 examples are compared at the
plain-text level (`tool/md_conformance.dart`, comparing visible text after
stripping tags and decoding entities):

| Spec | Overall | Excluding HTML sections |
| --- | --- | --- |
| CommonMark 0.31.2 | 577 / 652 (88%) | 569 / 588 (97%) |
| GFM 0.29 | 597 / 672 (89%) | 589 / 608 (97%) |

Low HTML scores are intentional: the app never renders raw HTML while the spec
expects HTML tags, so visible text differs by design. Outside HTML, the
remaining differences are mainly:

- deeply nested lists where a four-space indented line is treated as paragraph
  continuation;
- full Unicode case folding for link labels (currently `ß → ss`);
- a few edge cases mixing multi-line link labels/destinations with raw HTML.

## Deliberate deviations and limits

- Raw HTML is displayed literally, not executed; HTML comments are hidden.
- Remote images are not loaded and appear as placeholders.
- Soft line breaks stay as line breaks instead of becoming spaces.
- `==highlight==` is an app extension, not CommonMark/GFM.
- GFM `www.` autolinks use the `http://` prefix from spec 0.29 (GitHub's web
  client now uses `https://`).
- Code blocks have no syntax highlighting or copy button yet.
- Footnotes, heading anchors and definition lists are not implemented.

## Related files

- `lib/markdown/markdown.dart`: AST, block/inline parsing, definitions,
  emphasis algorithm, cache
- `lib/markdown/entities.dart`: HTML5 named entity table (generated from the
  Python standard library)
- `lib/markdown/markdown_view.dart`: `MarkdownView` / `MarkdownInlineText`
- `lib/data/url_open.dart`: opens external links on desktop, copies on failure
- `tool/md_conformance.dart`: plain-text conformance statistics against
  CommonMark/GFM examples
- `test/markdown_test.dart`: parsing, caching, rendering, highlighting and
  security tests

### Running the conformance check

```sh
curl -o /tmp/spec.txt https://spec.commonmark.org/0.31.2/spec.txt
dart run tool/md_conformance.dart /tmp/spec.txt

# GFM:
curl -o /tmp/gfm.txt https://raw.githubusercontent.com/github/cmark-gfm/master/test/spec.txt
dart run tool/md_conformance.dart /tmp/gfm.txt --verbose
```
