local M = {}

local modules = require("cryolite.core.modules")

M.loaded = {}

function M.load()
	local defaults = {
		modules = modules.default_modules,
	}


	local suc, opts = pcall(require, "options")
	if not suc or type(opts) ~= "table" then
		vim.notify("failed to load options", vim.log.levels.WARN)
		opts = {}
	end

	local mods = vim.tbl_deep_extend('force', defaults.modules, opts.modules or {})
	modules.load(mods)

	for _, v in ipairs(modules._loadedmodules) do
		defaults[v.name] = vim.tbl_deep_extend('force', defaults[v.name] or {}, v.defaults)
	end

	M.loaded = vim.tbl_deep_extend('force', defaults, opts or {})

	modules.setup(M.loaded)
	return M.loaded
end

return M
