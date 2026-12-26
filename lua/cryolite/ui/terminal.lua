---@type Cryolite.Module
local M = {}

M.dependencies = {
	{
		"akinsho/toggleterm.nvim",
		opts = {
			direction = "float",
			float_opts = {
				border = "rounded",
			},
		},
	},
	{
		"keybinds",
		opts = {
			termtoggle = { def = "<CMD>ToggleTerm<CR>" },
		},
	},
}

M.setup = function(opts) end

return M
