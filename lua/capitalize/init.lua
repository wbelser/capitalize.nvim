local M = {}

function M.transform(text, previous, reserved_entries)
  return require("capitalize.text").transform(text, previous, reserved_entries)
end

function M.fix_region(region)
  return require("capitalize.selection").fix_region(region)
end

function M.fix_visual()
  return require("capitalize.selection").fix_visual()
end

function M.fix_range(opts)
  return require("capitalize.selection").fix_range(opts)
end

function M.add_reserved(scope, opts)
  local allowlist = require("capitalize.allowlist")
  if scope ~= "project" and scope ~= "global" then
    return allowlist.add(scope, nil)
  end

  local selection = require("capitalize.selection")
  local selection_text
  if opts and opts.range and opts.range > 0 then
    selection_text = selection.capture_visual_text(true)
    if not selection_text then
      selection_text = selection.capture_range_text(opts)
    end
  else
    selection_text = selection.capture_visual_text(false)
  end

  if not selection_text then
    return false
  end
  return allowlist.add(scope, selection_text)
end

return M
