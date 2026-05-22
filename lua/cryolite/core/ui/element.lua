local M = {}

---@param t string
---@param s integer
---@param adj 'left'|'centre'|'right'
---@return string
local function fill(t, s, adj)
	if #t >= s then
		return string.sub(t, 1, s)
	end

	local tofill = s - #t
	if adj == 'left' then
		return t .. string.rep(" ", tofill)
	elseif adj == 'right' then
		return string.rep(" ", tofill) .. t
	end

	return string.rep(" ", math.floor(tofill / 2)) .. t .. string.rep(" ", math.ceil(tofill / 2))
end

local Element = {}

function Element:new(opts)
	opts = opts or {}
	local o = {}

	o.text = opts.text or {"he"}
	o.adjust = opts.adjust or "left"

	setmetatable(o, self)
	self.__index = self

	return o
end

function Element:render(size)
	local res = {}
	for y = 1,size.y do
		local l = self.text[y] or ""
		table.insert(res, fill(l, size.x, self.adjust))
	end
	return res
end

function Element:preferred_size()
	return { { x = #self.text[1], y = #self.text } }
end

M.Element = Element

return M
