local M = {}

---@class Cryolite.UI.Element
local Element = {}

---@param opts table?
---@return Cryolite.UI.Element
function Element:new(opts)
	opts = opts or {}
	---@class Cryolite.UI.Element
	local o = {}

	setmetatable(o, self)
	self.__index = self

	return o
end

---@param size Cryolite.UI.Position
---@return Cryolite.UI.Rendered
function Element:render(size)
	---@type Cryolite.UI.Rendered
	local res = { text = {}, marks = {} }
	res.text[1] = { { "j", { hl_group = "ErrorMsg" } } }

	return res
end

M.Element = Element

return M
