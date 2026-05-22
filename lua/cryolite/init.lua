local M = {}

local cmods = require("cryolite.core.modules")
local list = require("cryolite.util.list")

local modules = {}

-- function modules.soft_load(mods)
--
-- end

function modules.load(mods)
	cmods.start_modules(list.ensure_table(mods or {}))
end

function modules.check(mod)
	return cmods.check(mod)
end

M.modules = modules

function M.setup(opts)
	require("cryolite.core").setup(opts)
end

return M
