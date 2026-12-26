# TODO.md

Task tracker for `capitalize.nvim`.

Legend:

- `[ ]` not started
- `[x]` complete and verified

## v0.1 implementation

### Module restructure

- [x] Create `lua/capitalize/`.
- [x] Add `lua/capitalize/init.lua` with public API.
- [x] Remove old `lua/init.lua`.
- [x] Verify `require("capitalize")` succeeds from the repo root.

### Pure transform core

- [x] Add `lua/capitalize/text.lua`.
- [x] Determine first-token direction from preceding context.
- [x] Lowercase unprotected mid-sentence capitals.
- [x] Uppercase sentence and paragraph starts.
- [x] Preserve `I`, `I'` contractions, and all-caps tokens.
- [x] Ignore built-in abbreviations as sentence endings.
- [x] Preserve punctuation, whitespace, indentation, and line endings.
- [x] Keep future allowlist seam internal; do not implement it now.

### Selection adapter

- [x] Add `lua/capitalize/selection.lua`.
- [x] Capture active Visual selection from `getpos("v")` and `getpos(".")`.
- [x] Normalize reversed charwise selections.
- [x] Support linewise Visual selections.
- [x] Reject blockwise Visual mode with a warning.
- [x] Convert Ex ranges from `opts.line1` / `opts.line2`.
- [x] Convert inclusive Visual end columns to exclusive API end columns with
      UTF-8-safe byte indexing.
- [x] Extract selected text and preceding context.
- [x] Write transformed text with one `nvim_buf_set_text()` call.
- [x] No-op on empty selection or unchanged result.
- [x] Warn on `:FixCapitalization` with no range.
- [x] Report unmodifiable buffers and write errors via `vim.notify()`.

### Plugin entrypoint

- [x] Rewrite `plugin/capitalize.lua`.
- [x] Add `<leader>cc` Visual mapping calling `fix_visual()`.
- [x] Add `:FixCapitalization` with `range = true` calling `fix_range(opts)`.
- [x] Do not add `setup()` or configuration globals.

### Packaging and documentation

- [ ] Add `pkg.json` with name, description, version `0.1.0`, and
      `engines.nvim: ">=0.13.0"`.
- [x] Add `README.md` with `vim.pack.add` installation.
- [x] Document optional pinned install with `vim.version.range("0.1")`.
- [x] Document `<leader>cc`, `:FixCapitalization`, and protected tokens.
- [x] Document v0.1 limitation: proper nouns may be lowercased.
- [ ] Add `doc/capitalize.txt` help tags.
- [x] Keep `LICENSE` unchanged.

### Tests

- [x] Add `tests/run.lua`.
- [x] Add pure transform fixtures:
  - [x] `hello. this Is A Test.` → `Hello. This is a test.`
  - [x] preceding sentence start → uppercase first word
  - [x] preceding mid-sentence context → lowercase first word
  - [x] `NASA`, `OK`, `I`, `I'm`, `NASA's` protected
  - [x] standalone `A` lowercases mid-sentence
  - [x] `Mr.`, `etc.`, `e.g.`, `i.e.` not sentence endings
  - [x] `!`, `?`, ellipses, and closing quotes as boundaries
  - [x] blank lines before/inside selection start paragraphs
- [x] Add buffer integration tests:
  - [x] charwise Visual selection
  - [x] reversed charwise Visual selection
  - [x] linewise Visual selection
  - [x] Ex line range
  - [x] no-range warning path
  - [x] blockwise rejection
  - [x] multibyte end-column handling
  - [x] unchanged result is a no-op
- [x] Verify `nvim --headless --clean -u NONE -l tests/run.lua` exits 0.

### Final verification

- [x] Confirm Neovim 0.13+ behavior.
- [ ] Load through a scratch `vim.pack.add` config and verify mapping/command.
- [ ] Run `:checkhealth vim.pack` with no manifest errors.
- [x] Confirm headless tests pass with no network or plugin dependencies.
- [x] Update this tracker.
- [ ] Prepare `v0.1.0` release notes only; do not tag unless asked.

## v0.2 reserved-word allowlist — implemented

Validated design is in `DESIGN.md`; implementation steps are in `PLAN.md`.

### Allowlist module

- [x] Add `lua/capitalize/allowlist.lua`.
- [x] Implement global path `stdpath("config")/capitalize-allowlist.txt`.
- [x] Implement project path at Git root, with cwd fallback.
- [x] Parse one word/phrase per line.
- [x] Ignore blank lines and lines whose first nonspace character is `#`.
- [x] Trim and collapse internal whitespace on read and on add.
- [x] Merge global and project entries with project-over-global precedence.
- [x] Keep built-in protections fixed and separate from the allowlist.
- [x] Reject case-insensitive duplicates when adding.
- [x] Create missing files and parent directories on add.
- [x] Warn on unreadable files; error on unwritable files.
- [x] Never write list files during the normal fix flow.

### Transform integration

- [x] Change `text.transform(text, previous, reserved_entries)`.
- [x] Keep the third argument optional.
- [x] Match words and phrases case-insensitively with word boundaries.
- [x] Do not cross line breaks for phrase matches.
- [x] Restore stored casing when a reserved entry matches.
- [x] Keep `text.lua` free of `vim.*` calls.
- [x] Pass loaded entries from `selection.fix_region()` to the transform.
- [x] Confirm no-list behavior is identical to v0.1.

### Add workflow

- [x] Add `<leader>cp` for project-list additions.
- [x] Add `<leader>cg` for global-list additions.
- [x] Add `:CapitalizeAddReserved project|global` with `range = true`.
- [x] Capture the active Visual selection for add commands.
- [x] Reject empty, multi-line, and blockwise selections.
- [x] Print usage and make no edit for invalid or missing scope.

### Docs and verification

- [x] Update `README.md` with mappings, command, file paths, format, and
      precedence.
- [x] Add headless tests for no-list behavior, word and phrase protection,
      casing restoration, comments, blank lines, precedence, file creation,
      duplicates, multi-line rejection, blockwise rejection, invalid scope,
      and unreadable/unwritable paths.
- [x] Verify all v0.1 fixtures still pass unchanged.
- [ ] Release in a later minor version.

## Manual test guide and alphanumeric tokens — implemented

- [x] Add `docs/test.md` with manual before/after examples.
- [x] Document allowlist setup, mappings, Ex commands, and troubleshooting.
- [x] Accept alphanumeric-first tokens such as `3D`, `4K`, `2nd`, and `iPhone`.
- [x] Keep pure numbers as no-ops that still consume sentence-start state.
- [x] Add headless fixtures for `3D`, `3D class`, `4K`, `iPhone`, and `2026`.
- [x] Clarify that unselected preceding text controls first-word casing; add
      clean scratch-buffer instructions in `docs/test.md`.
- [x] Correct paragraph-selection keystroke to `Vjj` / `VG` and expand
      troubleshooting in `docs/test.md`.
- [x] Add regression coverage in `tests/run.lua` for preceding-label context,
      protected mid-sentence allowlist tokens, `v$`/`Vjj` keystrokes, and Ex
      ranges with a preceding `Input:` line.
- [x] Verify `nvim --headless --clean -u NONE -l tests/run.lua` still passes.
- [x] User completed the full `docs/test.md` manual checklist; all tests
      passed (v0.2 line accepted).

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
