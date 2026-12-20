# AGENTS.md

Guidance for agents working on `capitalize.nvim`.

## Purpose

This repository will become a small Neovim plugin that fixes dictation-induced
capitalization inside a Visual selection. The user selects a sentence or
paragraph and presses `<leader>cc`; the plugin corrects capitalization in the
selected text without changing wording or punctuation.

This file records the current state, validated product decisions, implementation
conventions, and deferred work. Read `DESIGN.md` for the behavior spec and
`PLAN.md` / `TODO.md` for execution order.

## Current repository snapshot

As of 2026-12-20 the repo contains only:

- `LICENSE` — GPLv3, retained as-is.
- `lua/init.lua` — 140-line skeleton transform.
- `plugin/capitalize.lua` — 9-line skeleton mapping and user command.
- Git remote: `https://github.com/wbelser/capitalize.nvim`
- Branch: `main`
- Installed Neovim used during design: `NVIM v0.13.0`

There is no README, help doc, `pkg.json`, test suite, CI, or release tag yet.

The skeleton is not a correct implementation. Known defects include:

- `plugin/capitalize.lua` calls `require("capitalize")`, but the code is at
  `lua/init.lua`; Neovim reports `module 'capitalize' not found`.
- The Visual mapping calls the function directly while still in Visual mode,
  so it can read stale `<` and `>` marks rather than the active selection.
- `:FixCapitalization` ignores its Ex range.
- Blockwise Visual mode is unsupported.
- End columns are advanced with `+ 1`, which can split multibyte characters.
- The transform does not lowercase stray mid-sentence capitals, which is the
  main dictation problem.
- Paragraph handling and abbreviation handling are incomplete.
- There is no GitHub packaging metadata for Neovim 0.13's built-in `vim.pack`.

Do not preserve these defects for compatibility. They are the reason for the
restructure described in `PLAN.md`.

## Validated product decisions

These decisions came from direct design review and should be treated as settled
for v0.1:

1. Default rule: lowercase mid-sentence capitals unless the word is protected.
2. Protected in v0.1: standalone `I`, `I`-contractions such as `I'm`, and
   all-uppercase tokens of two or more letters such as `NASA` or `OK`.
3. Proper-noun allowlist is desired but explicitly deferred. It should be
   documented as future work, including global and project-local lists and a
   function that adds the current Visual selection to a list. Do not implement
   it in v0.1.
4. Invocation in v0.1: Visual charwise, Visual linewise, and Ex command with a
   range. Blockwise Visual and normal-mode current-paragraph inference are out
   of scope.
5. Sentence boundaries: `.`, `!`, and `?` followed by whitespace, except a
   small built-in abbreviation set (`Mr.`, `Mrs.`, `Ms.`, `Dr.`, `Prof.`,
   `Sr.`, `Jr.`, `St.`, `Mt.`, `vs.`, `etc.`, `e.g.`, `i.e.`, `cf.`).
6. v0.1 is zero configuration: fixed defaults, default `<leader>cc` mapping,
   and `:FixCapitalization`. No `setup()` call.
7. A fuller option set must be documented as future work, not implemented.
8. Verification is headless tests only. No CI in v0.1.
9. Architecture: pure transform core plus thin Neovim adapter.

## Implementation conventions

- Target LuaJIT / Lua 5.1 compatible Lua as used by Neovim 0.13.
- No third-party plugin or runtime dependencies.
- Keep all capitalization rules in `lua/capitalize/text.lua`. It must not call
  `vim.*` APIs so it can be tested directly.
- Keep editor-specific work in `lua/capitalize/selection.lua` and
  `lua/capitalize/init.lua`.
- Internal regions are 0-based, end-exclusive: `{ start_row, start_col,
  end_row, end_col, mode }`.
- Convert Visual marks and Ex line ranges once, at the adapter boundary. Never
  advance a byte column with `+ 1`; advance one UTF-8 codepoint when converting
  an inclusive Visual end to an exclusive API end.
- Do not read `'<` / `'>` from a Visual mapping. Capture the active selection
  with `getpos("v")` and `getpos(".")` before leaving Visual mode.
- The Ex command must honor `opts.line1` / `opts.line2` and must warn when no
  range is supplied.
- Use two-space indentation, LF line endings, and no trailing whitespace in
  new Lua files.
- Do not commit, push, or create tags unless explicitly asked. Release prep may
  describe the `v0.1.0` tag but should leave execution to the user.

## Validation checklist for agents

Before handing work back, confirm:

- `require("capitalize")` succeeds from the repo root.
- `<leader>cc` works in both `v` and `V` modes.
- `:'<,'>FixCapitalization` and `:1,5FixCapitalization` work.
- `:FixCapitalization` without a range produces a warning and makes no edit.
- Blockwise Visual mode produces a warning and makes no edit.
- `nvim --headless --clean -u NONE -l tests/run.lua` passes.
- README documents `vim.pack.add`.
- `pkg.json` declares `engines.nvim: ">=0.13.0"`.
- `TODO.md` accurately reflects completed and deferred items.

## Future Steps

The following are intentionally not part of v0.1 but must remain visible in the
design and planning documents:

1. Proper-noun allowlist:
   - global list,
   - project-local list,
   - a function that adds the current Visual selection to either list,
   - clear precedence rules between global and local entries.
2. Full configuration surface via `setup()`:
   - mapping enable/disable and key choice,
   - abbreviation overrides,
   - protected-token overrides,
   - boundary punctuation overrides,
   - allowlist paths once the allowlist exists.
3. Automated CI with GitHub Actions against Neovim 0.13.
4. Blockwise Visual support.
5. Normal-mode current-paragraph command.
6. Better Unicode-aware word tokenization and non-Latin sentence rules.
7. Optional Treesitter/NLP-backed analysis, only if the simple heuristic proves
   insufficient.

These items are future steps. Do not silently implement them while delivering
v0.1.
