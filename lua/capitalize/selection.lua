local M = {}

local function pending()
  vim.notify("capitalize.nvim: implementation pending", vim.log.levels.WARN)
  return false
end

-- Phase 1 stubs: implemented in Phase 3.
function M.fix_region(_region)
  return pending()
end

function M.fix_visual()
  return pending()
end

function M.fix_range(_opts)
  return pending()
end

return M
