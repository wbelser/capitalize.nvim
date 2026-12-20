local M = {}

local function warn(message)
  vim.notify("capitalize.nvim: " .. message, vim.log.levels.WARN)
end

local function error_notify(message)
  vim.notify("capitalize.nvim: " .. message, vim.log.levels.ERROR)
end

local function info(message)
  vim.notify("capitalize.nvim: " .. message, vim.log.levels.INFO)
end

local function trim(value)
  value = value:gsub("^%s+", "")
  value = value:gsub("%s+$", "")
  return value
end

local function collapse(value)
  value = value:gsub("%s+", " ")
  return trim(value)
end

local function key(entry)
  return entry:lower()
end

function M.global_path()
  return vim.fn.stdpath("config") .. "/capitalize-allowlist.txt"
end

function M.project_path(buf)
  buf = buf or 0
  local name = vim.api.nvim_buf_get_name(buf)
  local directory

  if name == "" then
    directory = vim.fn.getcwd()
  else
    directory = vim.fn.fnamemodify(name, ":p:h")
  end

  local ok, root = pcall(vim.fn.systemlist, { "git", "-C", directory, "rev-parse", "--show-toplevel" })
  if ok and vim.v.shell_error == 0 and root[1] and root[1] ~= "" then
    directory = root[1]
  end

  return directory .. "/.capitalize-allowlist.txt"
end

function M.normalize(value)
  if not value or value:find("[\r\n]") then
    return nil
  end
  local entry = collapse(value)
  if entry == "" then
    return nil
  end
  return entry
end

function M.parse(lines)
  local entries = {}
  for _, line in ipairs(lines or {}) do
    local trimmed = trim(line)
    if trimmed ~= "" and trimmed:sub(1, 1) ~= "#" then
      local entry = collapse(trimmed)
      if entry ~= "" then
        table.insert(entries, entry)
      end
    end
  end
  return entries
end

function M.read_lines(path)
  if vim.fn.filereadable(path) ~= 1 then
    return {}
  end

  local ok, file = pcall(io.open, path, "r")
  if not ok or not file then
    warn("could not read " .. path)
    return {}
  end

  local lines = {}
  for line in file:lines() do
    table.insert(lines, line)
  end
  file:close()
  return lines
end

function M.load(buf)
  local entries = {}
  local index = {}

  local function merge(list)
    for _, entry in ipairs(list) do
      local entry_key = key(entry)
      if index[entry_key] then
        entries[index[entry_key]] = entry
      else
        index[entry_key] = #entries + 1
        table.insert(entries, entry)
      end
    end
  end

  merge(M.parse(M.read_lines(M.global_path())))
  merge(M.parse(M.read_lines(M.project_path(buf or 0))))

  return entries
end

function M.add(scope, term)
  if scope ~= "project" and scope ~= "global" then
    warn("usage: CapitalizeAddReserved project|global")
    return false
  end

  local entry = M.normalize(term)
  if not entry then
    warn("no single-line selection to add")
    return false
  end

  local path = scope == "global" and M.global_path() or M.project_path(0)
  for _, existing in ipairs(M.parse(M.read_lines(path))) do
    if key(existing) == key(entry) then
      info(("%q is already in the %s list"):format(entry, scope))
      return false
    end
  end

  local parent = vim.fn.fnamemodify(path, ":h")
  if vim.fn.isdirectory(parent) ~= 1 and vim.fn.mkdir(parent, "p") ~= 1 then
    error_notify("could not create directory " .. parent)
    return false
  end

  local ok, file = pcall(io.open, path, "a")
  if not ok or not file then
    error_notify("could not write " .. path)
    return false
  end

  local written = file:write(entry, "\n")
  file:close()
  if not written then
    error_notify("could not write " .. path)
    return false
  end

  info(("added %q to the %s list"):format(entry, scope))
  return true
end

return M
