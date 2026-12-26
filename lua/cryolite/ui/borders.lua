---@type Cryolite.Module
local M = {}

M.default_opts = {
	global = "rounded",
}

function M.setup(opts)
	vim.o.winborder = opts.global
end

return M
