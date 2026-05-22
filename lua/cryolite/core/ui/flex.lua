local M = {}

---@class Cryolite.UI.Flex
local Flex = {}

---@param opts table?
---@return Cryolite.UI.Flex
function Flex:new(opts)
	opts = opts or {}
	local o = {}

	o.orientation = opts.orientation or "horizontal"
	o.elements = opts.elements or {}
	o.spacing = opts.spacing or "frac"

	setmetatable(o, self)
	self.__index = self

	return o
end

function Flex:render(size)
	local res = {} -- vim.fn['repeat']("", size[orientprop[2]])
	local orientprop = self.orientation == "horizontal" and { "x", "y" } or { "y", "x" }
	if self.spacing == "equal" then
		local isize = math.floor(size[orientprop[1]] / #self.elements)

		for _, i in ipairs(self.elements) do
			local s = { x = size.x, y = size.y }
			s[orientprop[1]] = isize
			local rend = i:render(s)
			-- vim.print(rend, s, size, res)
			for k, v in ipairs(rend) do
				-- print(v)
				res[k] = (res[k] or "") .. v
			end
		end

		return res
	end

	local totalsize = 0

	for _, i in ipairs(self.elements) do
		totalsize = totalsize + i:preferred_size()[1][orientprop[1]]
	end

	for _, i in ipairs(self.elements) do
		local frac = i:preferred_size()[1][orientprop[1]] / totalsize
		local rs = math.floor(size[orientprop[1]] * frac)
		local s = { x = size.x, y = size.y }
		s[orientprop[1]] = rs
		local rend = i:render(s)
		-- vim.print(rend, s, size, res)
		for k, v in ipairs(rend) do
			-- print(v)
			res[k] = (res[k] or "") .. v
		end
	end

	return res
end

M.Flex = Flex

return M
