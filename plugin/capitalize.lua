local capitalize = require("capitalize")

vim.keymap.set("v", "<leader>cc", function()
  capitalize.fix_visual()
end, { desc = "Fix capitalization" })

vim.api.nvim_create_user_command("FixCapitalization", function(opts)
  capitalize.fix_range(opts)
end, { range = true, desc = "Fix capitalization in selection" })
