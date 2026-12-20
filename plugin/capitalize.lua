local capitalize = require("capitalize")

vim.keymap.set("v", "<leader>cc", function()
  capitalize.fix_visual()
end, { desc = "Fix capitalization" })

vim.keymap.set("v", "<leader>cp", function()
  capitalize.add_reserved("project")
end, { desc = "Add selection to project allowlist" })

vim.keymap.set("v", "<leader>cg", function()
  capitalize.add_reserved("global")
end, { desc = "Add selection to global allowlist" })

vim.api.nvim_create_user_command("FixCapitalization", function(opts)
  capitalize.fix_range(opts)
end, { range = true, desc = "Fix capitalization in selection" })

vim.api.nvim_create_user_command("CapitalizeAddReserved", function(opts)
  capitalize.add_reserved(vim.trim(opts.args or ""), opts)
end, {
  nargs = "?",
  range = true,
  complete = function()
    return { "project", "global" }
  end,
  desc = "Add selection to a capitalization allowlist",
})
