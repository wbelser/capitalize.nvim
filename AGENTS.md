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

As of 2026-12-26 the repo contains:

- `LICENSE` — GPLv3, retained as-is.
- `AGENTS.md`, `DESIGN.md`, `PLAN.md`, `TODO.md` — agent handoff docs.
- `README.md` — GitHub landing page.
- `lua/capitalize/init.lua` — public API.
- `lua/capitalize/text.lua` — pure capitalization transform.
- `lua/capitalize/selection.lua` — Visual/Ex region adapter and buffer edits.
- `lua/capitalize/allowlist.lua` — global/project allowlist read, merge, and add logic.
- `plugin/capitalize.lua` — mapping and command entrypoint.
- `tests/run.lua` — headless test runner for transform and buffer integration cases.
- `docs/test.md` — human-facing manual testing guide with before/after examples.
- Git remote: `https://github.com/wbelser/capitalize.nvim`
- Branch: `main`
- Installed Neovim used during design: `NVIM v0.13.0`

The original skeleton defects were fixed in Phase 1 through Phase 3. The v0.2
reserved-word allowlist is implemented (global/project plain-text lists, Visual
add mappings, `:CapitalizeAddReserved`, case-insensitive matching with stored
casing restored, and project-over-global precedence). The in-repo headless test
suite exists and passes with `nvim --headless --clean -u NONE -l tests/run.lua`.
The user has run the full `docs/test.md` manual checklist and confirmed every
test passed; the v0.2 line is considered good to go.

Still absent from the repo: `pkg.json`, `doc/capitalize.txt`, CI, and release
tags.

Do not reintroduce the old stale-mark, ignored-range, or `+ 1` byte-column
bugs. The current adapter captures active Visual state with `mode()` and
`getpos()`, honors Ex ranges, and advances end columns by UTF-8 codepoint.

## Validated product decisions

These decisions came from direct design review and should be treated as settled
for v0.1:

1. Default rule: lowercase mid-sentence capitals unless the word is protected.
2. Protected in v0.1: standalone `I`, `I`-contractions such as `I'm`, and
   all-uppercase tokens of two or more letters such as `NASA` or `OK`.
3. Proper-noun allowlist is validated for v0.2 with global and project-local
   plain-text lists, Visual add commands, and project-over-global precedence.
   Do not implement it in v0.1.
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

## Validated v0.2 decisions

These decisions are settled for the reserved-word allowlist:

1. Storage: plain-text files, one word or phrase per line, `#` comments.
2. Global path: `stdpath("config")/capitalize-allowlist.txt`.
3. Project path: `.capitalize-allowlist.txt` at the Git root, falling back to
   the current working directory outside Git.
4. Add workflow: `<leader>cp` for project, `<leader>cg` for global, plus
   `:CapitalizeAddReserved project|global`.
5. Normalization: trim, collapse internal whitespace to one space, preserve
   selected casing, reject multi-line selections.
6. Matching: case-insensitive whole word or phrase matching, with stored casing
   written back into the transformed text.
7. Precedence: built-in protections stay fixed; project entries override
   global entries when the same key appears in both.
8. `text.transform()` gains an optional reserved-entries argument so `text.lua`
   remains free of `vim.*` calls. No `setup()` is added for v0.2.

## Validated verification-guide decisions

These decisions came from the `3D` testing issue and should stay stable:

1. `docs/test.md` is the human-facing manual checklist; `tests/run.lua` remains
   the authoritative regression suite.
2. Tokenization accepts alphanumeric-first tokens so allowlist entries such as
   `3D`, `4K`, `2nd`, and `iPhone` match as whole words.
3. Pure numbers remain harmless no-ops and still consume sentence-start state.
4. Without an allowlist entry, mid-sentence `3D` follows the normal rule and
   becomes `3d`; with an entry, stored casing is restored.
5. Ex add commands use the supplied line range; the Visual mappings are the
   exact-selection path for adding a word or phrase.
6. The manual guide does not add a new `setup()` surface or CI.
7. Manual tests must account for preceding unselected text: a mid-sentence
   selection lowercases the first word unless protected. `docs/test.md` calls
   this out explicitly and uses clean scratch-buffer instructions.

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
- `docs/test.md` provides current manual before/after examples.
- README documents `vim.pack.add`.
- `pkg.json` declares `engines.nvim: ">=0.13.0"`.
- `TODO.md` accurately reflects completed and deferred items.

## Future Steps

The verification-guide decisions above are already implemented; do not regress
them. The first item below is the validated next build phase. The rest remain
later.

1. Full configuration surface via `setup()` — next build phase:
   - mapping enable/disable and key choice,
   - abbreviation overrides,
   - protected-token overrides,
   - boundary punctuation overrides,
   - allowlist path overrides.
2. Automated CI with GitHub Actions against Neovim 0.13.
3. Blockwise Visual support.
4. Normal-mode current-paragraph command.
5. Better Unicode-aware word tokenization and non-Latin sentence rules.
6. Optional Treesitter/NLP-backed analysis, only if the simple heuristic proves
   insufficient.

Do not silently implement items 2–6 while delivering the next phase.
