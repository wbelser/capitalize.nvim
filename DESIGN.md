# DESIGN.md

Design specification for `capitalize.nvim` v0.1.

## Vision

After using a speech-to-text dictation app, the user wants to select a sentence
or paragraph in Neovim, press `<leader>cc`, and have capitalization corrected in
that selection only.

Example:

```text
before: he said Mr. Smith Went Home. this Is A Test.
after:  He said Mr. Smith went home. This is a test.
```

Success means the user gets a predictable one-keystroke cleanup with no setup,
no external dependencies, and no changes outside the selected region.

## Non-goals for v0.1

- Grammar, spelling, punctuation insertion, or wording changes.
- Proper-noun detection beyond the simple protection rules below.
- Global/project allowlists for names.
- Blockwise Visual selections.
- Normal-mode "current paragraph" inference.
- Configuration via `setup()`.
- CI.
- External NLP, Treesitter, or language-server dependencies.
- Full Unicode word semantics for non-Latin scripts.

## Current implementation audit

The current skeleton has the right broad shape but is not functional:

- `lua/init.lua` defines a transform, config table, and `M.fix_capitalization()`.
- `plugin/capitalize.lua` maps `<leader>cc` in Visual mode and defines
  `:FixCapitalization`.
- It preserves `i` / `I` and all-uppercase words.
- It uppercases the first word based on text before the selection.
- It uppercases letters after `.`, `!`, or `?` plus whitespace.

Problems:

1. `require("capitalize")` fails because the module is at `lua/init.lua`.
2. Visual mappings that call the function directly can use stale Visual marks.
3. The Ex command ignores its supplied range.
4. Mid-sentence capitals are never lowercased.
5. `end_col + 1` is unsafe for multibyte characters.
6. Blockwise mode is not handled.
7. Paragraph detection is fragile.
8. Abbreviations such as `e.g.` are treated as sentence endings.
9. There is no packaging metadata, README, help doc, or test suite.

The v0.1 implementation replaces the skeleton rather than patching these
problems in place.

## Scope decisions

| Area | Decision |
| --- | --- |
| Mid-sentence capitals | Lowercase unless protected |
| Protected tokens | `I`, `I'-contractions`, all-uppercase tokens with 2+ letters |
| Proper nouns | Future work; may be lowercased in v0.1 |
| Invocation | Visual charwise, Visual linewise, Ex command with range |
| Configuration | Zero config in v0.1; full options documented as future work |
| Sentence boundaries | `.`, `!`, `?` plus whitespace, excluding known abbreviations |
| Verification | Headless tests only; no CI |
| Architecture | Pure transform core plus thin Neovim adapter |

## Behavior specification

### Invocation

Visual mode:

- `v` + motion + `<leader>cc` operates on the charwise selection.
- `V` + motion + `<leader>cc` operates on whole lines.
- `<C-v>` + `<leader>cc` is rejected with a warning.
- Reverse selections are normalized before transformation.
- Visual mode is exited before the buffer is edited.

Ex command:

- `:'<,'>FixCapitalization` uses the supplied line range.
- `:1,5FixCapitalization` uses the supplied line range.
- `:FixCapitalization` with no range warns and makes no edit.
- A Visual mapping does not rely on Ex range parsing; it captures the active
  Visual positions directly.

### Transform input and output

The adapter extracts:

- `selected`: the exact selected text.
- `previous`: buffer text from the start of the buffer to the selection start.

The transform returns replacement text for the selection only. It preserves:

- punctuation,
- whitespace and indentation,
- line breaks,
- text before and after the selection.

The adapter writes the result with a single `nvim_buf_set_text()` call and only
when the result differs from the original selection.

### Capitalization algorithm

The transform scans the selection token by token.

For each word token:

- If the token is protected, emit it unchanged.
- Otherwise, if the token begins a sentence or paragraph, uppercase the first
  character and lowercase the rest.
- Otherwise, lowercase the whole token.

The first token of the selection uses `previous` to decide whether it begins a
sentence:

- start of buffer → uppercase,
- blank-line paragraph break immediately before the selection → uppercase,
- true sentence ending immediately before the selection → uppercase,
- anything else → lowercase.

Inside the selection:

- a blank line starts a new paragraph,
- `.`, `!`, or `?` followed by whitespace starts a new sentence,
- optional closing quote/bracket characters may appear after the punctuation,
- ellipses such as `...` count as sentence terminators,
- known abbreviations do not start a new sentence.

Word tokens are ASCII-letter tokens with internal apostrophes or hyphens. The
initial release intentionally does not try to transform non-ASCII word tokens.
Code, URLs, identifiers, and mixed technical casing are outside the prose use
case.

### Protected tokens

The following are protected from lowercasing:

- standalone `I`,
- `I'm`, `I've`, `I'll`, `I'd`,
- all-uppercase tokens of two or more letters, such as `NASA`, `OK`, `USA`,
- the uppercase part of possessives such as `NASA's`.

`A` as a standalone article is not protected and becomes `a` mid-sentence.

### Abbreviations

These endings are ignored as sentence boundaries, case-insensitively:

```text
Mr. Mrs. Ms. Dr. Prof. Sr. Jr. St. Mt. vs. etc. e.g. i.e. cf.
```

The list is built into `text.lua` for v0.1. Users cannot extend it yet.

### Examples

```text
input:  hello. this Is A Test.
output: Hello. This is a test.

input:  and then It Happened
prev:   He paused.
output: And then it happened

input:  this Is Fine
prev:   He said,
output: this is fine

input:  NASA and OK and i am Here.
output: NASA and OK and I am here.

input:  he said Mr. Smith Went Home.
output: He said Mr. Smith went home.

input:  this is e.g. a Test.
output: This is e.g. a test.

input:  first Line

        second Line
output: First line

        Second line
```

## Architecture

```text
lua/capitalize/init.lua      public API; orchestration
lua/capitalize/text.lua      pure capitalization transform and rules
lua/capitalize/selection.lua Visual/Ex region resolution and buffer edits
plugin/capitalize.lua        keymap + user command only
pkg.json                     vim.pack manifest
README.md                    installation and usage
doc/capitalize.txt           Vim help
tests/run.lua                headless test runner and fixtures
LICENSE                      unchanged
```

Module responsibilities:

- `text.lua`
  - `transform(selected_text, previous_text) -> new_text`
  - no Neovim API calls,
  - no buffer access,
  - easy to test directly.

- `selection.lua`
  - converts Visual state or Ex range to a normalized region,
  - handles multibyte-safe end columns,
  - extracts `selected` and `previous`,
  - writes the transformed result once.

- `init.lua`
  - exposes `M.transform`, `M.fix_region`, `M.fix_visual`, and `M.fix_range`,
  - coordinates between `text.lua` and `selection.lua`.

- `plugin/capitalize.lua`
  - creates the default `<leader>cc` Visual mapping,
  - creates `:FixCapitalization` with `range = true`,
  - contains no transformation logic.

## Error handling

- No usable Visual selection: warn, no edit.
- Blockwise Visual mode: warn that it is unsupported, no edit.
- `:FixCapitalization` without a range: warn, no edit.
- Empty selection: no-op.
- Unchanged transform result: no-op.
- Unmodifiable buffer or failed API write: report error with `vim.notify()`.
- Unexpected adapter errors are reported; no partial transform is written.

## Packaging for GitHub and `vim.pack`

- Repository: `https://github.com/wbelser/capitalize.nvim`
- Default branch: `main`
- First release tag: `v0.1.0`
- `pkg.json`:

```json
{
  "name": "capitalize.nvim",
  "description": "Fix dictation-induced capitalization in a Visual selection",
  "version": "0.1.0",
  "engines": {
    "nvim": ">=0.13.0"
  }
}
```

README installation snippet:

```lua
vim.pack.add({
  "https://github.com/wbelser/capitalize.nvim",
})
```

Optional pinned form to document:

```lua
vim.pack.add({
  {
    src = "https://github.com/wbelser/capitalize.nvim",
    version = vim.version.range("0.1"),
  },
})
```

## Testing strategy

Headless tests only. No CI.

Run with:

```sh
nvim --headless --clean -u NONE -l tests/run.lua
```

Required coverage:

- pure transform examples above,
- protected tokens and `I'` contractions,
- abbreviation exceptions,
- paragraph breaks before and inside a selection,
- sentence endings after closing quotes,
- Visual charwise forward and reverse capture,
- Visual linewise capture,
- Ex range capture,
- no-range command warning path,
- blockwise rejection,
- multibyte-safe end-column conversion,
- unchanged/no-op result.

## Future work

Documented but deferred:

1. Proper-noun allowlist with global and project-local lists.
2. Visual command to add the selected name to either allowlist.
3. Precedence rules between global, project-local, and built-in protection.
4. `setup()` with mapping, abbreviation, protection, and boundary options.
5. CI against Neovim 0.13.
6. Blockwise Visual support.
7. Normal-mode current-paragraph command.
8. Better Unicode-aware tokenization.
9. Optional Treesitter/NLP analysis only if the simple heuristic is insufficient.
