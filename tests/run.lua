local source = debug.getinfo(1, "S").source:gsub("^@", "")
local root = vim.fn.fnamemodify(source, ":h:h")
vim.opt.rtp:prepend(root)

vim.g.mapleader = ","
vim.cmd.source(root .. "/plugin/capitalize.lua")

local cap = require("capitalize")
local allowlist = require("capitalize.allowlist")
local transform = require("capitalize.text").transform

local base = "/tmp/opencode/capitalize-v02-tests-" .. vim.fn.getpid()
vim.fn.mkdir(base, "p")
local global_path = base .. "/global.txt"
local project_path = base .. "/project.txt"

allowlist.global_path = function()
  return global_path
end
allowlist.project_path = function()
  return project_path
end

local failures = 0

local function check(name, actual, expected)
  if not vim.deep_equal(actual, expected) then
    failures = failures + 1
    vim.print(("FAIL %s\n  expected: %s\n  actual:   %s"):format(
      name, vim.inspect(expected), vim.inspect(actual)))
  end
end

local function write(path, contents)
  if not contents then
    vim.fn.delete(path)
    return
  end
  local file = assert(io.open(path, "w"))
  file:write(contents)
  file:close()
end

local function read(path)
  if vim.fn.filereadable(path) ~= 1 then
    return nil
  end
  local file = assert(io.open(path, "r"))
  local contents = file:read("*a")
  file:close()
  return contents
end

local function reset(lines)
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
end

local function current()
  return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end

local function feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
end

local function begin_visual(keys, start_pos, end_pos)
  vim.api.nvim_win_set_cursor(0, start_pos)
  feed(keys)
  vim.api.nvim_win_set_cursor(0, end_pos)
end

local function whole_line()
  return {
    start_row = 0,
    start_col = 0,
    end_row = 0,
    end_col = #current()[1],
    mode = "char",
  }
end

-- Pure transform: v0.1 fixtures.
local fixtures = {
  { text = "hello. this Is A Test.", expected = "Hello. This is a test." },
  { text = "and then It Happened", previous = "He paused. ", expected = "And then it happened" },
  { text = "this Is Fine", previous = "He said, ", expected = "this is fine" },
  { text = "NASA and OK and i am Here.", expected = "NASA and OK and I am here." },
  { text = "i'm Here", expected = "I'm here" },
  { text = "he said Mr. Smith Went Home.", expected = "He said Mr. Smith went home." },
  { text = "this is e.g. a Test.", expected = "This is e.g. a test." },
  { text = "first Line\n\nsecond Line", expected = "First line\n\nSecond line" },
  { text = 'hello." this Is Fine.', expected = 'Hello." This is fine.' },
  { text = "wait... this Is Fine.", expected = "Wait... This is fine." },
  { text = "this Is Fine? yes! OK.", expected = "This is fine? Yes! OK." },
  { text = "mr. smith Went Home.", expected = "Mr. Smith went home." },
  { text = "i've Been Here.", expected = "I've been here." },
  { text = "NASA's Team Won.", expected = "NASA's team won." },
  { text = "A Test.", expected = "A test." },
  { text = "and A Test.", previous = "He said, ", expected = "and a test." },
  { text = "he said etc. this Is Fine.", expected = "He said etc. this is fine." },
  { text = "first Line\nnext Line", expected = "First line\nnext line" },
  { text = "this Is Fine", previous = "first.\n\n", expected = "This is fine" },
  { text = "this Is Fine", previous = "He said e.g. ", expected = "this is fine" },
  { text = "this Is Fine", previous = 'He said "hello." ', expected = "This is fine" },
  { text = "123 !!!", expected = "123 !!!" },
  { text = "", expected = "" },
  { text = "this is e.g. a Test.", previous = "Input:\n", expected = "this is e.g. a test." },
  { text = "first line\n\nsecond Line", previous = "```text\n", expected = "first line\n\nSecond line" },
  { text = "this is e.g. a Test.", previous = "Input:\n\n", expected = "This is e.g. a test." },
}

for index, case in ipairs(fixtures) do
  check(("v0.1 transform %d"):format(index), transform(case.text, case.previous or ""), case.expected)
end

-- Pure transform: v0.2 reserved entries.
local reserved_fixtures = {
  {
    text = "i met smith and SMITH.",
    entries = { "Smith" },
    expected = "I met Smith and SMITH.",
  },
  {
    text = "we went to new york today.",
    entries = { "New York" },
    expected = "We went to New York today.",
  },
  {
    text = "we went to new   york today.",
    entries = { "New York" },
    expected = "We went to New   York today.",
  },
  {
    text = "new\nyork went.",
    entries = { "New York" },
    expected = "New\nyork went.",
  },
  {
    text = "and i am here.",
    entries = { "i" },
    expected = "And I am here.",
  },
  {
    text = "NASA went home.",
    entries = { "Nasa" },
    expected = "NASA went home.",
  },
  {
    text = "he said mr. smith went.",
    entries = { "MR" },
    expected = "He said Mr. Smith went.",
  },
  {
    text = "he said Mr. smith went.",
    entries = { "SMITH" },
    expected = "He said Mr. SMITH went.",
  },
  {
    text = "new york was cold.",
    previous = "He paused. ",
    entries = { "New York" },
    expected = "New York was cold.",
  },
  {
    text = "students in my 3D class all found...",
    entries = { "3D" },
    expected = "Students in my 3D class all found...",
  },
  {
    text = "students in my 3D class all found...",
    expected = "Students in my 3d class all found...",
  },
  {
    text = "we use 3D class software today.",
    entries = { "3D class" },
    expected = "We use 3D class software today.",
  },
  {
    text = "the 4K display and iPhone app are new.",
    entries = { "4K", "iPhone" },
    expected = "The 4K display and iPhone app are new.",
  },
  {
    text = "2026 was a Good Year.",
    expected = "2026 was a good year.",
  },
  { text = "i met smith today.", expected = "I met smith today." },
  {
    text = "i'm Here and NASA was OK and smith.",
    previous = "Input: ",
    entries = { "Smith" },
    expected = "I'm here and NASA was OK and Smith.",
  },
}

for index, case in ipairs(reserved_fixtures) do
  check(
    ("v0.2 transform %d"):format(index),
    transform(case.text, case.previous or "", case.entries),
    case.expected
  )
end

write(global_path, nil)
write(project_path, nil)

-- v0.1 selection and command behavior still works with no allowlists.
reset({ "hello. this Is A Test." })
begin_visual("v", { 1, 0 }, { 1, 21 })
cap.fix_visual()
check("charwise visual", current(), { "Hello. This is a test." })

reset({ "hello. this Is A Test." })
begin_visual("v", { 1, 21 }, { 1, 0 })
cap.fix_visual()
check("reverse charwise visual", current(), { "Hello. This is a test." })

reset({ "first Line.", "second Line." })
begin_visual("V", { 1, 0 }, { 2, 0 })
cap.fix_visual()
check("linewise visual", current(), { "First line.", "Second line." })

reset({ "and It Happened.", "and It Happened." })
vim.cmd("1,2FixCapitalization")
check("ex range", current(), { "And it happened.", "And it happened." })

reset({ "hello. this Is A Test." })
vim.cmd("FixCapitalization")
check("no range warning", current(), { "hello. this Is A Test." })

reset({ "hello. this Is A Test.", "another Line." })
begin_visual("<C-v>", { 1, 0 }, { 2, 4 })
cap.fix_visual()
check("blockwise rejection", current(), { "hello. this Is A Test.", "another Line." })

reset({ "café. this Is Fine." })
cap.fix_region(whole_line())
check("multibyte end column", current(), { "Café. This is fine." })

reset({ "Hello. This is fine." })
check("no-op changed flag", cap.fix_region(whole_line()), false)
check("no-op buffer", current(), { "Hello. This is fine." })

reset({ "He paused.", "and It Happened." })
cap.fix_range({ range = 2, line1 = 2, line2 = 2 })
check("single line range", current(), { "He paused.", "And it happened." })

-- Manual guide selections: v$ on one line and Vjj over a paragraph.
reset({ "this is e.g. a Test." })
feed("v$,cc")
check("guide v$ single line", current(), { "This is e.g. a test." })

reset({ "first Line", "", "second Line" })
feed("Vjj,cc")
check("guide Vjj paragraph", current(), { "First line", "", "Second line" })

-- Unselected text above the selection still controls the first word's casing.
reset({ "Input:", "this is e.g. a Test." })
vim.cmd("2FixCapitalization")
check("unselected preceding label", current(), { "Input:", "this is e.g. a test." })

reset({ "Input:", "first line", "", "second Line" })
vim.cmd("2,4FixCapitalization")
check("unselected preceding label with paragraph", current(), { "Input:", "first line", "", "Second line" })

-- Allowlist loading and precedence.
write(global_path, "Smith\n# comment\n\nNew York\n")
write(project_path, nil)
reset({ "he met smith in new york." })
cap.fix_region(whole_line())
check("global allowlist", current(), { "He met Smith in New York." })

write(global_path, "Smith\n")
write(project_path, "# project\nSMITH\n")
reset({ "he met smith today." })
cap.fix_region(whole_line())
check("project precedence", current(), { "He met SMITH today." })

write(global_path, "3D\n")
write(project_path, nil)
reset({ "students in my 3D class all found..." })
cap.fix_region(whole_line())
check("3D allowlist integration", current(), { "Students in my 3D class all found..." })

-- Add workflow from Visual mappings and Ex command.
write(global_path, nil)
write(project_path, nil)
reset({ " NeoVim " })
begin_visual("v", { 1, 1 }, { 1, 7 })
feed(",cp")
check("project add mapping", read(project_path), "NeoVim\n")

begin_visual("v", { 1, 1 }, { 1, 7 })
feed(",cp")
check("duplicate add", read(project_path), "NeoVim\n")

write(global_path, nil)
reset({ "GitHub" })
begin_visual("v", { 1, 0 }, { 1, 6 })
feed(",cg")
check("global add mapping", read(global_path), "GitHub\n")

reset({ "NeoVim" })
vim.cmd("1CapitalizeAddReserved global")
check("global add command", read(global_path), "GitHub\nNeoVim\n")

local before_invalid = read(global_path)
vim.cmd("CapitalizeAddReserved bogus")
check("invalid scope", read(global_path), before_invalid)

reset({ "first Line.", "second Line." })
begin_visual("V", { 1, 0 }, { 2, 0 })
feed(",cp")
check("multi-line add rejected", read(project_path), "NeoVim\n")

reset({ "NeoVim", "Vim" })
begin_visual("<C-v>", { 1, 0 }, { 2, 2 })
feed(",cp")
check("blockwise add rejected", read(project_path), "NeoVim\n")

-- Unreadable and unwritable paths are non-destructive.
check("unreadable path ignored", allowlist.read_lines(base), {})
allowlist.global_path = function()
  return base
end
check("load with unreadable path", allowlist.load(0), { "NeoVim" })

local directory_path = base .. "/directory"
vim.fn.mkdir(directory_path, "p")
allowlist.global_path = function()
  return directory_path
end
check("unwritable add rejected", allowlist.add("global", "Term"), false)

vim.fn.delete(base, "rf")

if failures > 0 then
  vim.print(("%d tests failed"):format(failures))
  vim.cmd("cq 1")
else
  vim.print("all tests passed")
  vim.cmd("qa!")
end
