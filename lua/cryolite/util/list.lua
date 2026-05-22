local M = {}

function M.Set(items)
	local res = {}

	for k, v in pairs(items) do
		if type(k) == "number" then
			res[v] = true
		else
			res[k] = true
		end
	end

	return res
end

function M.ensure_table(a)
	return type(a) == "table" and a or { a }
end

return M
