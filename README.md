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

To pin to the `0.1` line:

```lua
vim.pack.add({
  {
    src = "https://github.com/wbelser/capitalize.nvim",
    version = vim.version.range("0.1"),
  },
})
```

Restart Neovim after installing.

## Usage

- Characterwise Visual: select with `v` and press `<leader>cc`.
- Linewise Visual: select with `V` and press `<leader>cc`.
- Ex command: use a range, such as `:'<,'>FixCapitalization` after a Visual selection or `:1,5FixCapitalization`.

`:FixCapitalization` without a range warns and makes no edit. `<C-v>` blockwise selections are unsupported and produce a warning.

## Behavior

`capitalize.nvim` lowercases unprotected mid-sentence capitals, capitalizes sentence and paragraph starts, and leaves text outside the selection untouched. Punctuation, whitespace, indentation, and line breaks are preserved. Sentence boundaries are `.`, `!`, and `?` followed by whitespace, with common abbreviations such as `Mr.`, `e.g.`, and `i.e.` ignored.

Protected tokens include:

- standalone `I` and contractions such as `I'm`, `I've`, `I'll`, and `I'd`
- all-uppercase tokens of two or more letters, such as `NASA`, `OK`, and `USA`, including possessives like `NASA's`
- title abbreviations such as `Mr.`, `Mrs.`, `Ms.`, `Dr.`, and `Prof.`

No `setup()` call is required; v0.1 uses fixed defaults.

## Limitations and future work

Proper nouns are not detected in v0.1, so names outside the protected patterns may be lowercased. Word rules are ASCII-oriented and do not cover full Unicode or non-Latin sentence semantics.

A proper-noun allowlist (global and project-local), a command to add the current Visual selection to it, and a fuller `setup()` configuration surface are future work; see [DESIGN.md](DESIGN.md).

## License

GPLv3. See [LICENSE](LICENSE).
