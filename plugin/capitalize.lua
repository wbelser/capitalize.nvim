local capitalize = require("capitalize")

vim.keymap.set("v", "<leader>cc", capitalize.fix_capitalization, { desc = "Fix capitalization" })

vim.api.nvim_create_user_command(
	"FixCapitalization",
	capitalize.fix_capitalization,
	{ range = true, desc = "Fix capitalization in selection" }
)
