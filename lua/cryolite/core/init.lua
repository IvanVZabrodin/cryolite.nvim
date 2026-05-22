local M = {}

local conf = require("cryolite.core.config")

M.default_opts = {
	options = "options"
}

function M.setup()
	vim.o.clipboard = "unnamedplus"
	conf.load()
end

return M
