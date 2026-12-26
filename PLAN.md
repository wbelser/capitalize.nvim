# PLAN.md

Implementation plan for `capitalize.nvim` v0.1, with v0.2 allowlist follow-up.

Status (2026-12-26): Phases 1-4, 6, and 8 are implemented in the repo and the
headless suite passes. The user has manually passed the full `docs/test.md`
checklist and accepted the v0.2 line. Phase 5 packaging/release items remain
open except where noted in `TODO.md` (`pkg.json`, `doc/capitalize.txt`, tag).

## Objective

Replace the current non-loading skeleton with a working, zero-configuration
Neovim 0.13+ plugin that fixes dictation-induced capitalization in a Visual
selection, and prepare the repository for GitHub distribution through the
built-in `vim.pack` system.

Build strictly against `DESIGN.md`. Deferred items in `AGENTS.md` and
`DESIGN.md` are documentation only for this release.

## Expected final file tree

```text
AGENTS.md
DESIGN.md
PLAN.md
TODO.md
LICENSE
README.md
pkg.json
plugin/capitalize.lua
lua/capitalize/init.lua
lua/capitalize/text.lua
lua/capitalize/selection.lua
lua/capitalize/allowlist.lua
doc/capitalize.txt
tests/run.lua
```

Remove the old `lua/init.lua` after moving its responsibilities into the new
module. Do not leave two competing entrypoints.

## Phase 1 — Restructure the module

Steps:

1. Create `lua/capitalize/`.
2. Replace `lua/init.lua` with `lua/capitalize/init.lua`.
3. Delete `lua/init.lua`.
4. In `lua/capitalize/init.lua`, require `capitalize.text` and
   `capitalize.selection`, and expose:
   - `M.transform(text, previous)`,
   - `M.fix_region(region)`,
   - `M.fix_visual()`,
   - `M.fix_range(opts)`.
5. Verify with:

```sh
nvim --headless --clean --cmd 'set rtp^=.' -c 'lua assert(require("capitalize"))' -c 'qa!'
```

Acceptance:

- `require("capitalize")` succeeds.
- No code calls `require("init")`.
- `lua/init.lua` no longer exists.

## Phase 2 — Implement the pure transform core

Create `lua/capitalize/text.lua`. It must contain all capitalization rules and
must not call any `vim.*` API.

Required behavior:

- Signature: `M.transform(text, previous) -> transformed_text`.
- Determine the first token's direction from `previous`:
  - empty/start-of-buffer → uppercase,
  - blank-line paragraph break before the selection → uppercase,
  - true `.`, `!`, `?` sentence ending before the selection → uppercase,
  - otherwise → lowercase.
- Ignore trailing closing quotes/brackets when inspecting `previous`.
- Do not treat built-in abbreviations as sentence endings:
  `Mr.`, `Mrs.`, `Ms.`, `Dr.`, `Prof.`, `Sr.`, `Jr.`, `St.`, `Mt.`, `vs.`,
  `etc.`, `e.g.`, `i.e.`, `cf.`.
- For each token in `text`:
  - protected → unchanged,
  - sentence/paragraph start → first char uppercase, remainder lowercase,
  - otherwise → whole token lowercase.
- Protected tokens:
  - `I`,
  - `I'm`, `I've`, `I'll`, `I'd`,
  - all-uppercase tokens with two or more letters,
  - uppercase possessives such as `NASA's`.
- Treat a blank line as a paragraph boundary.
- Treat `.`, `!`, `?`, and ellipses as sentence boundaries when followed by
  optional closing quotes/brackets and whitespace.
- Preserve all non-word text exactly.
- Keep the future allowlist seam isolated in one helper; do not expose an
  option or implement the allowlist now.

Acceptance fixtures:

```text
("hello. this Is A Test.", "")          -> "Hello. This is a test."
("and then It Happened", "He paused. ") -> "And then it happened"
("this Is Fine", "He said, ")           -> "this is fine"
("NASA and OK and i am Here.", "")      -> "NASA and OK and I am here."
("i'm Here", "")                        -> "I'm here."
("he said Mr. Smith Went Home.", "")    -> "He said Mr. Smith went home."
("this is e.g. a Test.", "")            -> "This is e.g. a test."
("first Line\n\nsecond Line", "")       -> "First line\n\nSecond line"
```

## Phase 3 — Implement the selection adapter

Create `lua/capitalize/selection.lua`.

Use one internal region shape everywhere:

```lua
{
  start_row = <0-based>,
  start_col = <0-based byte>,
  end_row   = <0-based end-exclusive>,
  end_col   = <0-based end-exclusive byte>,
  mode      = "char" | "line",
}
```

Steps:

1. Implement Visual capture from the **active** selection:
   - use `vim.fn.getpos("v")` for the Visual anchor,
   - use `vim.fn.getpos(".")` for the cursor end,
   - use `vim.fn.visualmode()` for mode detection,
   - normalize reversed charwise selections by ordering the two positions,
   - reject blockwise mode with a warning,
   - convert the inclusive Visual end column to an exclusive API column by
     advancing one UTF-8 codepoint, never with `+ 1`.
2. Implement linewise Visual capture as full lines from the lower row to the
   higher row.
3. Implement Ex range capture from `opts.line1` and `opts.line2`, inclusive
   line numbers, converted to a 0-based end-exclusive line region.
4. Implement `fix_region(region)`:
   - extract selected text with `nvim_buf_get_text`,
   - extract `previous` from buffer start to the region start,
   - call `text.transform`,
   - write once with `nvim_buf_set_text` only if changed,
   - leave the cursor at the end of the changed region.
5. Check modifiability and report failures with `vim.notify()`.

Acceptance:

- Reverse charwise Visual selections behave like forward selections.
- A selection ending on a multibyte character is not split.
- Blockwise Visual mode makes no edit.
- Ex ranges replace exactly the requested lines.
- `:FixCapitalization` without a range makes no edit.

## Phase 4 — Wire the plugin entrypoint

Rewrite `plugin/capitalize.lua`.

Required content responsibilities:

- `require("capitalize")`.
- Visual mapping:

```lua
vim.keymap.set("v", "<leader>cc", function()
  require("capitalize").fix_visual()
end, { desc = "Fix capitalization" })
```

- User command:

```lua
vim.api.nvim_create_user_command("FixCapitalization", function(opts)
  require("capitalize").fix_range(opts)
end, { range = true, desc = "Fix capitalization in selection" })
```

Implementation notes:

- `fix_visual()` must capture Visual state before exiting Visual mode.
- Do not implement `fix_visual()` by reading stale `'<` and `'>` marks.
- Do not add `setup()`.
- Keep mapping and command creation idempotent across reloads if practical.

Acceptance:

- `v` selection + `<leader>cc` works.
- `V` selection + `<leader>cc` works.
- `:'<,'>FixCapitalization` works.
- `:1,5FixCapitalization` works.
- `:FixCapitalization` warns and makes no edit.

## Phase 5 — Add GitHub and `vim.pack` packaging

Add `pkg.json` exactly as:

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

Add `README.md` covering:

- one-line description,
- requirements: Neovim 0.13+ and Git,
- installation with `vim.pack.add`,
- optional pinned install with `vim.version.range("0.1")`,
- usage: `v`, `V`, `<leader>cc`, `:FixCapitalization`,
- behavior summary and protected-token list,
- limitation that proper nouns may be lowercased in v0.1,
- link to `DESIGN.md` for future work.

Add `doc/capitalize.txt` with Vim help tags for the plugin, mapping, and
command. Keep it short.

Acceptance:

- README installation snippet matches the GitHub URL.
- `pkg.json` parses as JSON.
- Manifest name is `capitalize.nvim`.
- Manifest engine is `>=0.13.0`.
- LICENSE is unchanged.

## Phase 6 — Add headless tests

Create `tests/run.lua`.

Runner requirements:

- add the repository root to `runtimepath` using the test file location,
- require `capitalize.text` and `capitalize.selection`,
- use a tiny assert helper,
- print one line per test,
- exit non-zero on failure with `:cq 1`,
- exit cleanly with `:qa!` on success.

Test groups:

1. Pure transform fixtures from Phase 2.
2. Protected tokens:
   - `I`, `I'm`, `NASA`, `OK`, `NASA's`,
   - standalone `A` lowercases mid-sentence.
3. Boundaries:
   - `.`, `!`, `?`, ellipses,
   - closing quote/bracket after punctuation,
   - abbreviation exceptions,
   - blank-line paragraph breaks before and inside text.
4. Buffer integration:
   - charwise Selection,
   - reversed charwise selection,
   - linewise selection,
   - Ex-style line range,
   - no-range path,
   - blockwise rejection,
   - multibyte end-column handling,
   - no-op when unchanged.

Run with:

```sh
nvim --headless --clean -u NONE -l tests/run.lua
```

Acceptance:

- Command exits 0.
- No test depends on plugins, network access, or user config.
- Tests pass from a clean Neovim 0.13 instance.

## Phase 7 — Final verification and release preparation

Steps:

1. Run the headless test command.
2. Confirm `nvim --version` reports 0.13 or newer.
3. Manually load the repo through `vim.pack.add` in a scratch config and verify
   that `<leader>cc` and `:FixCapitalization` exist after restart.
4. Run `:checkhealth vim.pack` and confirm no plugin-specific manifest errors.
5. Update `TODO.md` to mark completed v0.1 items.
6. Prepare release notes for `v0.1.0`, but do not create or push the tag unless
   the user explicitly asks.

Acceptance:

- All checklist items in `TODO.md` for v0.1 are complete.
- No deferred feature was implemented.
- Working tree is ready for user review.

Status (2026-12-26): steps 1, 2, and 5 are complete/satisfied for current
scope. The full `docs/test.md` manual checklist also passed (user-confirmed).
Steps 3 and 4 (`vim.pack.add` scratch-load and `:checkhealth vim.pack`) are not
recorded as completed in this session. `pkg.json`, `doc/capitalize.txt`, and the
release tag remain absent/not created.

## Phase 8 — Reserved-word allowlist (v0.2)

Implement only after v0.1 verification is accepted. This phase adds the
validated allowlist without changing default behavior when no lists exist.

### Step 1 — Add `lua/capitalize/allowlist.lua`

Responsibilities:

- `global_path()` → `vim.fn.stdpath("config") .. "/capitalize-allowlist.txt"`.
- `project_path(buf)` → `.capitalize-allowlist.txt` at the Git root; fall back
  to the current working directory outside Git.
- `read_lines(path)` → empty array when the file is missing or unreadable;
  warn on unreadable files.
- `parse(lines)` → entries array; trim, collapse internal whitespace to one
  space, ignore blank lines and lines whose first nonspace character is `#`.
- `load(buf)` → global entries merged with project entries; project entries
  override global entries on case-insensitive keys; built-in protections stay
  fixed.
- `normalize(selection)` → single-line trimmed/collapsed string, or `nil`.
- `add(scope, term)` → create parent directories and file if needed, reject
  duplicates case-insensitively, append the normalized term, notify success or
  duplicate.

No list file writes during the normal fix flow.

### Step 2 — Extend the pure transform

- Change `text.transform(text, previous, reserved_entries)`.
- Third argument is optional; default is no entries.
- Match entries case-insensitively as whole words or phrases with word
  boundaries; phrase matching uses single spaces and does not cross line
  breaks.
- When a match is found, emit the stored casing and skip normal casing rules
  for those tokens.
- Keep `text.lua` free of `vim.*` calls.

### Step 3 — Wire loading and add commands

- In `selection.fix_region()`, call `allowlist.load(buf)` and pass its entries
  to `text.transform()`.
- In `plugin/capitalize.lua`, add:
  - `<leader>cp` → `require("capitalize").add_reserved("project")`,
  - `<leader>cg` → `require("capitalize").add_reserved("global")`,
  - `:CapitalizeAddReserved project|global` with `range = true`.
- `add_reserved()` captures the active Visual selection using the same active
  Visual logic as `fix_visual()`, rejects empty/multi-line/blockwise selections,
  and calls `allowlist.add()`.
- Invalid or missing scope prints usage and makes no edit.

### Step 4 — Update docs and tests

- Update `README.md` with the two new mappings, the Ex command, file locations,
  file format, and precedence.
- Add headless tests for:
  - no-list behavior unchanged,
  - single-word and multi-word protection,
  - case-insensitive matching with stored casing restored,
  - comments and blank lines,
  - project-over-global precedence,
  - add-command file creation,
  - duplicate rejection,
  - multi-line and blockwise rejection,
  - invalid scope handling,
  - unreadable/unwritable paths.

Acceptance:

```sh
nvim --headless --clean -u NONE -l tests/run.lua
```

All v0.1 fixtures still pass unchanged.

## Definition of done

The plugin is done when:

- the module loads with `require("capitalize")`,
- the v0.1 Visual and Ex workflows still work as specified,
- the core dictation cases are corrected,
- reserved words and phrases can be protected through global and project lists,
- errors are explicit and non-destructive,
- headless tests pass,
- GitHub/`vim.pack` metadata and docs are present,
- deferred work remains documented but unimplemented.
