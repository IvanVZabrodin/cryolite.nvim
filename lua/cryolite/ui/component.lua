local M = {}

local Component = {}
Component.__index = Component

function Component:new(opts)
	local o = {}

	setmetatable(o, self)
	return o
end

return M
