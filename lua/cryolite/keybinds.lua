---@type Cryolite.Module
local M = {}

local wkopts = {}

M.default_opts = {}

M.dependencies = { { "folke/which-key.nvim", setup = function (opts) wkopts = opts end, opts = { preset = "helix" }, dependencies = { "nvim-tree/nvim-web-devicons" } } }

function M.confmerge(a, b)
	for k, v in pairs(b) do
		if k == "prefix" or k == "group" or k == "lazy" or k == "mode" then
			a[k] = v
			goto continue
		end
		if type(v) ~= "table" then
			a[k] = a[k] or { map = v, def = "<CMD>lua print('undefined map')<CR>" }
			a[k].map = v
		elseif v.map ~= nil or v.fullmap ~= nil or v.def ~= nil or v.desc ~= nil then
			if type(a[k]) == "string" then a[k] = { map = a[k], def = "<CMD>lua print('undefined map')<CR>"} end
			a[k] = vim.tbl_deep_extend('force', a[k] or { map = v.map, def = "<CMD>lua print('undefined map')<CR>" }, v)
		else
			a[k] = M.confmerge(a[k] or {}, v)
		end
		::continue::
	end
	return a
end

local subparsed = {}

function M.parse_maps(defs, pref, namepref)
	pref = (pref or "") .. (defs.prefix or "")
	local namep = namepref and (namepref .. ".") or ""
	local res = {}
	if defs.group then
		res[namep .. defs.group] = { pref, group = defs.group }
	end

	for k, v in pairs(defs) do
		if k == "prefix" or k == "group" or k == "lazy" or k == "mode" then goto continue end
		if type(v) ~= "table" then
			vim.notify("Undefined bind for map " .. pref .. v, vim.log.levels.WARN)
			goto continue
		elseif (v.map ~= nil or v.fullmap ~= nil) and v.def ~= nil then
			local nmap = vim.tbl_deep_extend('force', {v.fullmap or (pref .. v.map), v.def, mode = defs.mode, desc = k}, v)
			nmap.map = nil
			nmap.fullmap = nil
			nmap.def = nil
			res[namep .. k] = nmap
		else
			res = vim.tbl_deep_extend('force', res, M.parse_maps(v, pref, namep .. k))
		end
	    ::continue::
	end

	if defs.lazy == true then
		subparsed[namepref or "_"] = res
		return {}
	end

	return res
end

function M.load_keymaps(maps)
	local parsed = M.parse_maps(maps)
	require("which-key").add(vim.tbl_values(parsed))
end

function M.start_keymaps(name, opts)
	local maps = vim.tbl_values(vim.deepcopy(subparsed[name]))
	-- vim.print(maps)
	for k, v in pairs(opts or {}) do
		maps[k] = v
	end
	require("which-key").add(maps)
end

function M.setup(opts)
	local parsed = M.parse_maps(opts)

	require("which-key").setup(vim.tbl_deep_extend('force', wkopts or {}, { spec = vim.tbl_values(parsed) }))
end

return M
