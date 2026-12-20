local text = require("capitalize.text")
local allowlist = require("capitalize.allowlist")

local M = {}

local function warn(message)
  vim.notify("capitalize.nvim: " .. message, vim.log.levels.WARN)
end

local function error_notify(message)
  vim.notify("capitalize.nvim: " .. message, vim.log.levels.ERROR)
end

local function get_line(buf, row)
  local lines = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)
  return lines[1] or ""
end

local function exclusive_end_col(buf, row, byte_col)
  local line = get_line(buf, row)
  if byte_col >= #line then
    return #line
  end

  local utf_index = vim.str_utfindex(line, byte_col)
  return vim.str_byteindex(line, utf_index + 1)
end

local function line_region(buf, first_line, last_line)
  local count = vim.api.nvim_buf_line_count(buf)
  if not first_line or not last_line or first_line < 1 or last_line < first_line or last_line > count then
    warn("invalid line range")
    return nil
  end

  return {
    start_row = first_line - 1,
    start_col = 0,
    end_row = last_line - 1,
    end_col = #get_line(buf, last_line - 1),
    mode = "line",
  }
end

local function capture_visual(buf, quiet)
  local notify = quiet and function() end or warn

  -- While the mapping is running we are still in Visual mode. mode() reflects
  -- the active mode; visualmode() only reports the previous Visual mode.
  local mode = vim.fn.mode()
  local anchor = vim.fn.getpos("v")
  local cursor = vim.fn.getpos(".")

  if mode == "\22" then
    notify("blockwise visual selection is not supported")
    return nil
  end

  if mode ~= "v" and mode ~= "V" then
    notify("no visual selection found")
    return nil
  end

  if anchor[2] == 0 or cursor[2] == 0 then
    notify("no visual selection found")
    return nil
  end

  if mode == "V" then
    local first = math.min(anchor[2], cursor[2])
    local last = math.max(anchor[2], cursor[2])
    return line_region(buf, first, last)
  end

  local start_pos = anchor
  local end_pos = cursor
  if anchor[2] > cursor[2] or (anchor[2] == cursor[2] and anchor[3] > cursor[3]) then
    start_pos, end_pos = cursor, anchor
  end

  local end_row = end_pos[2] - 1
  return {
    start_row = start_pos[2] - 1,
    start_col = start_pos[3] - 1,
    end_row = end_row,
    end_col = exclusive_end_col(buf, end_row, end_pos[3] - 1),
    mode = "char",
  }
end

local function leave_visual_mode()
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "x", false)
end

function M.capture_visual_text(quiet)
  local buf = vim.api.nvim_get_current_buf()
  local region = capture_visual(buf, quiet)
  if not region then
    return nil
  end
  leave_visual_mode()
  if region.end_row ~= region.start_row then
    if not quiet then
      warn("multi-line selection cannot be saved")
    end
    return nil
  end

  local lines = vim.api.nvim_buf_get_text(
    buf,
    region.start_row,
    region.start_col,
    region.end_row,
    region.end_col,
    {}
  )
  if #lines == 0 then
    if not quiet then
      warn("no visual selection found")
    end
    return nil
  end
  return lines[1]
end

function M.capture_range_text(opts)
  if not opts or not opts.range or opts.range == 0 then
    warn("CapitalizeAddReserved requires a selection or line range")
    return nil
  end
  if not opts.line1 or not opts.line2 or opts.line1 ~= opts.line2 then
    warn("multi-line selection cannot be saved")
    return nil
  end

  local buf = vim.api.nvim_get_current_buf()
  local line = get_line(buf, opts.line1 - 1)
  if line == "" then
    warn("no selection to add")
    return nil
  end
  return line
end

function M.fix_region(region)
  if not region then
    warn("no region to transform")
    return false
  end

  local buf = vim.api.nvim_get_current_buf()
  if not vim.bo[buf].modifiable then
    error_notify("buffer is not modifiable")
    return false
  end

  local selected_lines = vim.api.nvim_buf_get_text(
    buf,
    region.start_row,
    region.start_col,
    region.end_row,
    region.end_col,
    {}
  )
  if #selected_lines == 0 then
    return false
  end

  local previous_lines = vim.api.nvim_buf_get_text(buf, 0, 0, region.start_row, region.start_col, {})
  local original = table.concat(selected_lines, "\n")
  local previous = table.concat(previous_lines, "\n")
  local reserved = allowlist.load(buf)
  local result = text.transform(original, previous, reserved)
  if result == original then
    return false
  end

  local replacement = vim.split(result, "\n", { plain = true })
  local ok, err = pcall(vim.api.nvim_buf_set_text, buf,
    region.start_row, region.start_col,
    region.end_row, region.end_col,
    replacement)
  if not ok then
    error_notify("failed to update buffer: " .. tostring(err))
    return false
  end

  local cursor_row = region.start_row + #replacement - 1
  if cursor_row >= 0 and cursor_row < vim.api.nvim_buf_line_count(buf) then
    local cursor_line = get_line(buf, cursor_row)
    local cursor_col = math.max(#cursor_line - 1, 0)
    vim.api.nvim_win_set_cursor(0, { cursor_row + 1, cursor_col })
  end

  return true
end

function M.fix_visual()
  local buf = vim.api.nvim_get_current_buf()
  local region = capture_visual(buf)
  leave_visual_mode()
  if not region then
    return false
  end
  return M.fix_region(region)
end

function M.fix_range(opts)
  if not opts or not opts.range or opts.range == 0 then
    warn("FixCapitalization requires a line range")
    return false
  end

  local buf = vim.api.nvim_get_current_buf()
  local region = line_region(buf, opts.line1, opts.line2)
  if not region then
    return false
  end
  return M.fix_region(region)
end

return M
