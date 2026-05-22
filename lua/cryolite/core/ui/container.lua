local M = {}

local layout = require("cryolite.core.ui.layout")

---@class Cryolite.UI.Container : Cryolite.UI.BaseLayout
local Container = layout.BaseLayout:new()

---@param opts table?
---@return Cryolite.UI.Container
function Container:new(opts)
	opts = opts or {}
	local o = {}

	o.layout = opts.layout or {}
	o.auto_reload = opts.auto_reload or false
	o.elements = {}
	o._computed = nil
	o._dirty_prop = {}
	o._layout = {}
	o._graph = {}
	o._sizedebug = opts.sizedebug or nil
	o._prev_size = { x = 0, y = 0 }

	setmetatable(o, self)
	self.__index = self

	o._layout, o._graph = o:build()
	return o
end

function Container:full_update(size, buf)
	if self._computed == nil then
		self._computed = {}
		self:compute_single()
	end

	if self._sizedebug then
		self._sizedebug.text = { "x: " .. tostring(size.x) .. ", y: " .. tostring(size.y) .. ", realy: " .. tostring(vim.api.nvim_buf_line_count(buf)) }
	end

	for name, opts in pairs(self._computed) do
		local x0 = math.floor(opts.x0 * size.x)
		local x1 = math.floor(opts.x1 * size.x)
		local y0 = math.floor(opts.y0 * size.y)
		local y1 = math.floor(opts.y1 * size.y)

		local esize = { x = x1 - x0, y = y1 - y0 }
		local rend = self.elements[name]:render(esize)
		vim.print(y0, x0, y1, x1, rend, name)

		vim.api.nvim_buf_set_text(buf, y0, x0, y1 - 1, x1, rend)
	end

	self._prev_size = size
end

M.Container = Container

return M
