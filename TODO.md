# TODO.md

Task tracker for `capitalize.nvim` v0.1.

Legend:

- `[ ]` not started
- `[x]` complete and verified

## v0.1 implementation

### Module restructure

- [ ] Create `lua/capitalize/`.
- [ ] Add `lua/capitalize/init.lua` with public API.
- [ ] Remove old `lua/init.lua`.
- [ ] Verify `require("capitalize")` succeeds from the repo root.

### Pure transform core

- [ ] Add `lua/capitalize/text.lua`.
- [ ] Determine first-token direction from preceding context.
- [ ] Lowercase unprotected mid-sentence capitals.
- [ ] Uppercase sentence and paragraph starts.
- [ ] Preserve `I`, `I'` contractions, and all-caps tokens.
- [ ] Ignore built-in abbreviations as sentence endings.
- [ ] Preserve punctuation, whitespace, indentation, and line endings.
- [ ] Keep future allowlist seam internal; do not implement it now.

### Selection adapter

- [ ] Add `lua/capitalize/selection.lua`.
- [ ] Capture active Visual selection from `getpos("v")` and `getpos(".")`.
- [ ] Normalize reversed charwise selections.
- [ ] Support linewise Visual selections.
- [ ] Reject blockwise Visual mode with a warning.
- [ ] Convert Ex ranges from `opts.line1` / `opts.line2`.
- [ ] Convert inclusive Visual end columns to exclusive API end columns with
      UTF-8-safe byte indexing.
- [ ] Extract selected text and preceding context.
- [ ] Write transformed text with one `nvim_buf_set_text()` call.
- [ ] No-op on empty selection or unchanged result.
- [ ] Warn on `:FixCapitalization` with no range.
- [ ] Report unmodifiable buffers and write errors via `vim.notify()`.

### Plugin entrypoint

- [ ] Rewrite `plugin/capitalize.lua`.
- [ ] Add `<leader>cc` Visual mapping calling `fix_visual()`.
- [ ] Add `:FixCapitalization` with `range = true` calling `fix_range(opts)`.
- [ ] Do not add `setup()` or configuration globals.

### Packaging and documentation

- [ ] Add `pkg.json` with name, description, version `0.1.0`, and
      `engines.nvim: ">=0.13.0"`.
- [ ] Add `README.md` with `vim.pack.add` installation.
- [ ] Document optional pinned install with `vim.version.range("0.1")`.
- [ ] Document `<leader>cc`, `:FixCapitalization`, and protected tokens.
- [ ] Document v0.1 limitation: proper nouns may be lowercased.
- [ ] Add `doc/capitalize.txt` help tags.
- [ ] Keep `LICENSE` unchanged.

### Tests

- [ ] Add `tests/run.lua`.
- [ ] Add pure transform fixtures:
  - [ ] `hello. this Is A Test.` → `Hello. This is a test.`
  - [ ] preceding sentence start → uppercase first word
  - [ ] preceding mid-sentence context → lowercase first word
  - [ ] `NASA`, `OK`, `I`, `I'm`, `NASA's` protected
  - [ ] standalone `A` lowercases mid-sentence
  - [ ] `Mr.`, `etc.`, `e.g.`, `i.e.` not sentence endings
  - [ ] `!`, `?`, ellipses, and closing quotes as boundaries
  - [ ] blank lines before/inside selection start paragraphs
- [ ] Add buffer integration tests:
  - [ ] charwise Visual selection
  - [ ] reversed charwise Visual selection
  - [ ] linewise Visual selection
  - [ ] Ex line range
  - [ ] no-range warning path
  - [ ] blockwise rejection
  - [ ] multibyte end-column handling
  - [ ] unchanged result is a no-op
- [ ] Verify `nvim --headless --clean -u NONE -l tests/run.lua` exits 0.

### Final verification

- [ ] Confirm Neovim 0.13+ behavior.
- [ ] Load through a scratch `vim.pack.add` config and verify mapping/command.
- [ ] Run `:checkhealth vim.pack` with no manifest errors.
- [ ] Confirm headless tests pass with no network or plugin dependencies.
- [ ] Update this tracker.
- [ ] Prepare `v0.1.0` release notes only; do not tag unless asked.

## v0.2 reserved-word allowlist — next implementation phase

Validated design is in `DESIGN.md`; implementation steps are in `PLAN.md`.

### Allowlist module

- [ ] Add `lua/capitalize/allowlist.lua`.
- [ ] Implement global path `stdpath("config")/capitalize-allowlist.txt`.
- [ ] Implement project path at Git root, with cwd fallback.
- [ ] Parse one word/phrase per line.
- [ ] Ignore blank lines and lines whose first nonspace character is `#`.
- [ ] Trim and collapse internal whitespace on read and on add.
- [ ] Merge global and project entries with project-over-global precedence.
- [ ] Keep built-in protections fixed and separate from the allowlist.
- [ ] Reject case-insensitive duplicates when adding.
- [ ] Create missing files and parent directories on add.
- [ ] Warn on unreadable files; error on unwritable files.
- [ ] Never write list files during the normal fix flow.

### Transform integration

- [ ] Change `text.transform(text, previous, reserved_entries)`.
- [ ] Keep the third argument optional.
- [ ] Match words and phrases case-insensitively with word boundaries.
- [ ] Do not cross line breaks for phrase matches.
- [ ] Restore stored casing when a reserved entry matches.
- [ ] Keep `text.lua` free of `vim.*` calls.
- [ ] Pass loaded entries from `selection.fix_region()` to the transform.
- [ ] Confirm no-list behavior is identical to v0.1.

### Add workflow

- [ ] Add `<leader>cp` for project-list additions.
- [ ] Add `<leader>cg` for global-list additions.
- [ ] Add `:CapitalizeAddReserved project|global` with `range = true`.
- [ ] Capture the active Visual selection for add commands.
- [ ] Reject empty, multi-line, and blockwise selections.
- [ ] Print usage and make no edit for invalid or missing scope.

### Docs and verification

- [ ] Update `README.md` with mappings, command, file paths, format, and
      precedence.
- [ ] Add headless tests for no-list behavior, word and phrase protection,
      casing restoration, comments, blank lines, precedence, file creation,
      duplicates, multi-line rejection, blockwise rejection, invalid scope,
      and unreadable/unwritable paths.
- [ ] Verify all v0.1 fixtures still pass unchanged.
- [ ] Release in a later minor version.

## Deferred: full configuration

Do not implement in v0.1.

- [ ] Add `require("capitalize").setup(opts)`.
- [ ] Option to enable/disable the default mapping.
- [ ] Option to choose the mapping key.
- [ ] Option to override the abbreviation list.
- [ ] Option to override protected tokens.
- [ ] Option to override boundary punctuation.
- [ ] Option to configure allowlist paths once allowlists exist.
- [ ] Validate options and document all defaults.

## Deferred: other enhancements

- [ ] GitHub Actions CI against Neovim 0.13.
- [ ] Blockwise Visual support.
- [ ] Normal-mode current-paragraph command.
- [ ] Better Unicode-aware word tokenization.
- [ ] Non-Latin sentence rules.
- [ ] Optional Treesitter/NLP-backed analysis only if the simple heuristic is
      insufficient.
