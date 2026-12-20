# Manual testing guide

This is a hands-on checklist for verifying `capitalize.nvim` in a real Neovim
session. The automated suite remains the source of truth for regressions:

```sh
nvim --headless --clean -u NONE -l tests/run.lua
```

Work through the sections in order. For each test, put the **Input** text in a
scratch buffer, select it, run the command, and compare the result with
**Expected**. Use `u` to undo before the next test.

## Before you start

1. Update the plugin to the latest `main` and restart Neovim. The `3D` tests
   below require the alphanumeric-token fix.
2. Confirm the mappings exist:

   ```vim
   :vmap <leader>cc
   ```

3. Find the two allowlist files:

   ```vim
   :lua print(require("capitalize.allowlist").global_path())
   :lua print(require("capitalize.allowlist").project_path(0))
   ```

   The project path is `.capitalize-allowlist.txt` at the Git root, or in the
   current directory outside Git. To keep tests isolated, use a scratch
   directory outside a Git repository.

4. Start with both allowlist files empty. Remove test entries when finished.

## How to add a reserved word or phrase

### From Visual mode (recommended for exact selections)

1. Select only the word or phrase, such as `3D` or `New York`.
2. Press `<leader>cp` for the project list or `<leader>cg` for the global list.
3. Expect a notification such as `added "3D" to the project list`.
4. Open the corresponding file and confirm the entry is on its own line.

### From an Ex command

Use a line that contains only the term you want to store:

```vim
:'<,'>CapitalizeAddReserved project
```

or:

```vim
:1CapitalizeAddReserved global
```

The Ex form uses the line range, so a line containing extra prose will be
stored as the whole trimmed line. Use the Visual mappings when you need an
exact word or phrase.

Adding `Smith`, `smith`, or `SMITH` more than once should report that the entry
is already present and should not add a duplicate line.

## Basic capitalization

### 1. Simple sentence

Input:

```text
hello. this Is A Test.
```

Select with `v$`, press `<leader>cc`. Expected:

```text
Hello. This is a test.
```

### 2. Built-in protected tokens

Input:

```text
i'm Here and NASA was OK.
```

Select the whole line, press `<leader>cc`. Expected:

```text
I'm here and NASA was OK.
```

`I'm`, `NASA`, and `OK` are protected automatically.

### 3. Title abbreviation

Input:

```text
he said Mr. Smith Went Home.
```

Expected:

```text
He said Mr. Smith went home.
```

`Mr.` is not treated as a sentence ending, and `Smith` is treated as part of
the name for this step.

### 4. Abbreviation inside a sentence

Input:

```text
this is e.g. a Test.
```

Expected:

```text
This is e.g. a test.
```

### 5. Paragraph boundary

Input:

```text
first Line

second Line
```

Select both lines with `Vj`, press `<leader>cc`. Expected:

```text
First line

Second line
```

## Allowlist checks

Start with empty lists for the first test, then add entries as directed.

### 6. `3D` without an allowlist entry

Input:

```text
students in my 3D class all found...
```

Expected:

```text
Students in my 3d class all found...
```

This confirms the normal mid-sentence lowercase rule.

### 7. `3D` with an allowlist entry

Add `3D` to either list, then run the same input:

```text
students in my 3D class all found...
```

Expected:

```text
Students in my 3D class all found...
```

This is the regression test for the original problem.

### 8. Multi-word reserved phrase

Add `3D class`, then run:

```text
we use 3D class software today.
```

Expected:

```text
We use 3D class software today.
```

### 9. Names and product casing

Add `New York`, `Smith`, and `NeoVim`, then run:

```text
we flew to new york and met smith.
```

Expected:

```text
We flew to New York and met Smith.
```

Then run:

```text
neovim is Nice but NASA is fine.
```

Expected:

```text
NeoVim is nice but NASA is fine.
```

### 10. Project overrides global

Put `Smith` in the global list and `SMITH` in the project list, then run:

```text
i met smith today.
```

Expected:

```text
I met SMITH today.
```

Built-in protections are stronger than the allowlist. For example, an
allowlist entry `Nasa` will not override built-in `NASA` protection.

## Selection and command checks

### 11. Linewise Visual

Input:

```text
first Line.
second Line.
```

Select with `Vj`, press `<leader>cc`. Expected:

```text
First line.
Second line.
```

### 12. Ex line range

With the same input, run:

```vim
:1,2FixCapitalization
```

Expected:

```text
First line.
Second line.
```

### 13. No range

Run:

```vim
:FixCapitalization
```

Expect a warning: `FixCapitalization requires a line range`. The buffer must
not change.

### 14. Blockwise Visual

Select a block with `<C-v>`, press `<leader>cc`. Expect a warning: `blockwise
visual selection is not supported`. The buffer must not change.

## Troubleshooting

- If `3D` still becomes `3d`, confirm the plugin was updated after the
  alphanumeric-token fix and restart Neovim.
- Check the exact allowlist path with the `:lua print(...)` commands above.
- Confirm the entry is spelled `3D`, not `3d`, and that there is no conflicting
  duplicate in the other list.
- Inspect what the plugin actually loaded:

  ```vim
  :lua print(vim.inspect(require("capitalize.allowlist").load(0)))
  ```

- If the first word is unexpectedly lowercase, the selection began
  mid-sentence. The transform uses the text before the selection to decide the
  first word's casing.
- If a proper noun is still lowercased, add the exact word or phrase to an
  allowlist. Proper nouns are not detected automatically.
- If an Ex add command stored more than you expected, use a line containing
  only the term, or use `<leader>cp` / `<leader>cg` from a Visual selection.
