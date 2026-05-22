local M = {}

local Graph = require("cryolite.util.graph").Graph
local scale = require("cryolite.core.ui.scale")

---@class Cryolite.UI.BaseLayout
local BaseLayout = {
	layout = {},
	auto_reload = false,
	_computed = nil,
	_dirty_prop = {},
	_layout = {},
	_graph = {}
}

---comment
---@param opts table?
---@return Cryolite.UI.BaseLayout
function BaseLayout:new(opts)
	opts = opts or {}
	local o = {}

	o.layout = opts.layout or {}
	o.auto_reload = opts.auto_reload or false
	o._computed = nil
	o._dirty_prop = {}
	o._layout = {}
	o._graph = {}

	setmetatable(o, self)
	self.__index = self

	o._layout, o._graph = o:build()
	return o
end

function M.parse_ref(ref)
	local res = {}
	local ctok = ""

	for c in ref:gmatch(".") do
		if c == "." then
			if #ctok > 0 then
				table.insert(res, ctok)
				ctok = ""
			end
		else
			ctok = ctok .. c
		end
	end

	if #ctok > 0 then
		table.insert(res, ctok)
	end

	return res
end

BaseLayout.item_to_dependencies = {
	["top"] = { "y0", "margins.y0" },
	["bottom"] = { "y1", "margins.y1" },
	["left"] = { "x0", "margins.x0" },
	["right"] = { "x1", "margins.x1" },
	["x0"] = { "x0" },
	["y0"] = { "y0" },
	["x1"] = { "x1" },
	["y1"] = { "y1" },
}

BaseLayout.prop_to_dirty = {
	["size.x"] = { "x1" },
	["size.y"] = { "y1" },
	["anchor.x0"] = { "x0" },
	["anchor.y0"] = { "y0" },
	["anchor.x1"] = { "x1" },
	["anchor.y1"] = { "y1" },
	["margin.top"] = { "margins.y0" },
	["margin.bottom"] = { "margins.y1" },
	["margin.right"] = { "margins.x1" },
	["margin.left"] = { "margins.x0" },

}

function BaseLayout:item_dependencies(i)
	if i == nil then return {} end
	local ref = i.ref
	if ref == nil then return {} end
	local p = M.parse_ref(ref)
	return vim.tbl_map(function (v)
		return p[1] .. "." .. v
	end, self.item_to_dependencies[p[2]] or {})
end

function BaseLayout:get_computed_prop(ref)
	local items = M.parse_ref(ref)

	local obj = self._computed[items[1]]
	local lay = self._layout[items[1]]

	local props = {
		["top"] = function () return obj.y0 - lay.margins.y0 end,
		["bottom"] = function () return obj.y1 + lay.margins.y1 end,
		["left"] = function() return obj.x0 - lay.margins.x0 end,
		["right"] = function() return obj.x1 + lay.margins.x1 end
	}

	return props[items[2]]()
end

function BaseLayout:apply_scale(s)
	return s + (s.ref and self:get_computed_prop(s.ref) or scale.Scale {})
end

function BaseLayout:applier(a, extra)
	return function ()
		return self:apply_scale(a) + self:apply_scale(extra or scale.Scale {})
	end
end

function BaseLayout:build()
	local g = Graph:new()

	local layout = {}

	for name, l in pairs(self.layout) do
		local size = l.size or {}
		local anchor = l.anchor
		local margins = l.margins or {}

		local realanchors = {
			x0 = self:applier(anchor.x0),
			y0 = self:applier(anchor.y0),
			x1 = self:applier(anchor.x1 or anchor.x0, anchor.x1 == nil and size.x),
			y1 = self:applier(anchor.y1 or anchor.y0, anchor.y1 == nil and size.y),
			margins = {
				y0 = margins.top or scale.Scale {},
				y1 = margins.bottom or scale.Scale {},
				x0 = margins.left or scale.Scale {},
				x1 = margins.right or scale.Scale {},
			}
		}

		layout[name] = realanchors

		g:add_node(name .. ".x0", self:item_dependencies(anchor.x0))
		g:add_node(name .. ".y0", self:item_dependencies(anchor.y0))
		g:add_node(name .. ".x1", vim.list_extend({ size.x and name .. ".x0" }, self:item_dependencies(size.x or anchor.x1)))
		g:add_node(name .. ".y1", vim.list_extend({ size.y and name .. ".y0" }, self:item_dependencies(size.y or anchor.y1)))
		g:add_node(name .. ".margins.x0", {})
		g:add_node(name .. ".margins.y0", {})
		g:add_node(name .. ".margins.x1", {})
		g:add_node(name .. ".margins.y1", {})
	end

	g:prebuild()

	return layout, g
end

function BaseLayout:compute_single(obj, change)
	local dirty = vim.tbl_map(function (v)
		return obj .. "." .. v
	end, self.prop_to_dirty[change] or {})

	local order = self._graph:filter(obj and dirty or true, true)
	for _, o in ipairs(order) do
		local p = M.parse_ref(o)
		self._dirty_prop[p[1]] = true
		self._computed[p[1]] = self._computed[p[1]] or { margins = {} }
		if p[2] == "margins" then
			self._computed[p[1]].margins[p[3]] = self._layout[p[1]].margins[p[3]]
		else
			self._computed[p[1]][p[2]] = self._layout[p[1]][p[2]]()
		end
	end
end

function BaseLayout:compute(changes)
	for _, i in ipairs(changes) do
		local name = string.match(i, "[^.]+")
		local change = string.sub(i, #name + 1)
		self:compute_single(name, change)
	end
end

function BaseLayout:get_layout_prop(obj, prop)
	local lay = self.layout[obj]
	lay.size = lay.size or {}

	local map = {
		["size.x"] = lay.size.x,
		["size.y"] = lay.size.y,
		["anchor.x0"] = lay.anchor.x0,
		["anchor.y0"] = lay.anchor.y0,
		["anchor.x1"] = lay.anchor.x1,
		["anchor.y1"] = lay.anchor.y1,
	}

	return map[prop]
end

function BaseLayout:set_prop(obj, prop, val)
	local items = M.parse_ref(prop)
	local prev = self:get_layout_prop(obj, prop) or {}
	if val.ref ~= prev.ref then
		self._recache = true
	end

	if items[1] == "size" then
		self._layout[obj][items[2] .. "1"] = self:applier(self.layout[obj].anchor[items[2] .. "0"], val)
	else
		self._layout[obj][items[1]] = self:applier(val)
	end
end

function BaseLayout:update_layout(obj, prop, val)
	self:set_prop(obj, prop, val)
	self:compute_single(obj, prop)
	if self.auto_reload then self:update() end
end

function BaseLayout:update()
end

M.BaseLayout = BaseLayout

return M
