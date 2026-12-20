local M = {}

function M.transform(text, previous)
  return require("capitalize.text").transform(text, previous)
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

-- Temporary compatibility alias for the skeleton plugin entrypoint.
-- Phase 4 will rewrite plugin/capitalize.lua and remove this alias.
M.fix_capitalization = M.fix_visual

return M
