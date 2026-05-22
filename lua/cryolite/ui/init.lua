---@type Cryolite.Module
local M = {}

local cryo = require("cryolite")

M.dependencies = { "ui.highlight", "stevearc/dressing.nvim" }
M.submodules = { ["ui.status"] = "cryolite.ui.status", ["ui.highlight"] = {"cryolite.ui.highlight", priority = 100} }

function M.setup_ui2(opts)
	-- vim.opt.cmdheight = 0
	require("vim._core.ui2").enable()
end

function M.setup(opts)
	M.setup_ui2(opts)
	cryo.modules.load("ui.status")
end

return M
