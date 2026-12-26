---@type Cryolite.Module
local M = {}

local cryo = require("cryolite")

M.dependencies = { "ui.highlight", "ui.borders", "stevearc/dressing.nvim", "ui.terminal" }
M.submodules = {
	["ui.status"] = vim.env.NEWSTAT == "1" and "cryolite.ui.newstatus" or "cryolite.ui.status",
	["ui.highlight"] = { "cryolite.ui.highlight", priority = 100 },
	["ui.borders"] = { "cryolite.ui.borders", priority = 75 },
	["ui.terminal"] = { "cryolite.ui.terminal" },
}

function M.setup_ui2(opts)
	-- vim.opt.cmdheight = 0
	require("vim._core.ui2").enable()
end

function M.setup(opts)
	M.setup_ui2(opts)
	cryo.modules.load("ui.status")
end

return M
