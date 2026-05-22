---@type Cryolite.Module
local M = {}

M.default_opts = {
	pref = "Cryo"
}

M.dependencies = { {"theme", forgive = true} }

function M.parse_highlights(defs, pref)
	pref = pref or defs.pref or ""
	local res = {}

	for k, v in pairs(defs) do
		k = type(k) == "string" and k or ""
		if k == "pref" then goto continue end
		if type(v) == "table" and v.def ~= true then
			res = vim.tbl_extend('force', res, M.parse_highlights(v, pref .. (v.pref or k)))
		else
			local name = pref .. k
			if type(v) == "table" then
				v.def = nil
				if v.fullname == true then
					name = k
				elseif type(v.fullname) == "string" then
					name = v.fullname
				end
				v.fullname = nil
			end
			res[name] = v
		end
		::continue::
	end

	return res
end

function M.submit_highlights(parsed)
	for k, v in pairs(parsed) do
		vim.api.nvim_set_hl(0, k, type(v) == "table" and v or { link = v })
	end
end

function M.setup(opts)
	local parsed = M.parse_highlights(opts or {})
	M.submit_highlights(parsed)
end

return M
