# capitalize.nvim

Fix dictation-induced capitalization in Neovim without changing wording or punctuation. Select a sentence or paragraph and press `<leader>cc`, or run `:FixCapitalization` over an Ex range.

```text
before: he said Mr. Smith Went Home. this Is A Test.
after:  He said Mr. Smith went home. This is a test.
```

## Requirements

- Neovim 0.13 or newer (for the built-in `vim.pack`)
- Git
- No third-party plugin dependencies

## Installation

Add the repository with `vim.pack`:

```lua
vim.pack.add({
  "https://github.com/wbelser/capitalize.nvim",
})
```

To pin to the `0.2` line:

```lua
vim.pack.add({
  {
    src = "https://github.com/wbelser/capitalize.nvim",
    version = vim.version.range("0.2"),
  },
})
```

Restart Neovim after installing.

## Usage

- Characterwise Visual: select with `v` and press `<leader>cc`.
- Linewise Visual: select with `V` and press `<leader>cc`.
- Ex command: use a range, such as `:'<,'>FixCapitalization` after a Visual selection or `:1,5FixCapitalization`.

`:FixCapitalization` without a range warns and makes no edit. `<C-v>` blockwise selections are unsupported and produce a warning.

## Reserved words (v0.2)

Use an allowlist for proper nouns or product names that should keep their stored casing:

- In Visual mode, press `<leader>cp` to add the selection to the project list, or `<leader>cg` to add it to the global list.
- Run `:CapitalizeAddReserved project` or `:CapitalizeAddReserved global` (a Visual range is supported, e.g. `:'<,'>CapitalizeAddReserved project`).

Allowlist files are plain text, one word or phrase per line. Blank lines and `#` comments are ignored. Entries are trimmed and internal whitespace is collapsed on read/add.

- Global list: `stdpath("config")/capitalize-allowlist.txt`
- Project list: `.capitalize-allowlist.txt` at the Git repository root (or the current working directory outside Git)

Matching is case-insensitive over whole words or phrases, and the stored casing is restored in transformed text. When the same key exists in both lists, the project entry overrides the global entry. Built-in protections (`I`, `I`-contractions, all-caps tokens such as `NASA`, and title abbreviations such as `Dr.`) remain fixed and win over allowlist casing.

## Behavior

`capitalize.nvim` lowercases unprotected mid-sentence capitals, capitalizes sentence and paragraph starts, and leaves text outside the selection untouched. Punctuation, whitespace, indentation, and line breaks are preserved. Sentence boundaries are `.`, `!`, and `?` followed by whitespace, with common abbreviations such as `Mr.`, `e.g.`, and `i.e.` ignored.

Unselected text before the selection determines whether the first selected word begins a sentence. If it ends with a blank line or a sentence terminator, the first word is capitalized; otherwise the selection is treated as mid-sentence and the first word is lowercased unless it is protected (`I`, `I`-contractions, all-caps tokens, title abbreviations, or an allowlist entry). For consistent manual testing, put the example text alone in a scratch buffer.

Protected tokens include:

- standalone `I` and contractions such as `I'm`, `I've`, `I'll`, and `I'd`
- all-uppercase tokens of two or more letters, such as `NASA`, `OK`, and `USA`, including possessives like `NASA's`
- title abbreviations such as `Mr.`, `Mrs.`, `Ms.`, `Dr.`, and `Prof.`
- reserved words/phrases from the allowlist (see above), matched case-insensitively with their stored casing restored

No `setup()` call is required; the plugin uses fixed defaults.

For a step-by-step manual checklist with copyable examples and expected output,
see [docs/test.md](docs/test.md).

## Limitations and future work

Proper nouns are not detected automatically, but you can preserve them with the v0.2 allowlist. Word rules are ASCII-oriented and do not cover full Unicode or non-Latin sentence semantics.

A fuller `setup()` configuration surface (mapping/command options, abbreviation/protection overrides, allowlist path overrides) is future work; see [DESIGN.md](DESIGN.md).

## License

GPLv3. See [LICENSE](LICENSE).
