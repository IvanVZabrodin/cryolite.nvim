local M = {}

local Graph = require("cryolite.util.graph").Graph
local scale = require("cryolite.core.ui.scale")

-- What we need
-- We need a system that can support floating window layouts with multiple windows
-- The windows need to be able to support both absolute sizes (like for 1 height search bars)
-- And relative sizes (like 0.4 : 0.6)
-- Also spacing
-- Doesn't need full complex functionality unless we roll it as a separate plugin or use it elsewhere (which we might but only later)
-- How to make a layout that is axis independent idk
-- Research tells me constraint is the way to go
-- Will currently make it not so user friendly
-- but might fix later

local FloatWin = {}
FloatWin.__index = FloatWin

FloatWin.default_opts = {
	size = {
		x = scale.frac(0.7),
		y = scale.frac(0.7)
	},
	centre = {
		x = scale.frac(0.5),
		y = scale.frac(0.5)
	},
	windows = {},
	buffers = {},
	auto_reload = true
}

---comment
---@param ref string
---@return table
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

function FloatWin:get_ref_func(ref)
	local name = ref[1]

	local getters = {
		["top"] = function ()
			return self._computed[name].y0 - (self._layout[name].visible and self._layout[name].margins.top or scale.Scale {})
		end,
		["bottom"] = function ()
			return self._computed[name].y1 + (self._layout[name].visible and self._layout[name].margins.bottom or scale.Scale {})
		end,
		["left"] = function ()
			return self._computed[name].x0 - (self._layout[name].visible and self._layout[name].margins.left or scale.Scale {})
		end,
		["right"] = function ()
			return self._computed[name].x1 + (self._layout[name].visible and self._layout[name].margins.right or scale.Scale {})
		end
	}

	return getters[ref[2]]
end

local ref_to_item = {
	["top"] = "y0",
	["bottom"] = "y1",
	["left"] = "x0",
	["right"] = "x1"
}

local function itemref(i)
	if i == nil then return nil end
	local p = M.parse_ref(i)
	return p[1] .. "." .. ref_to_item[p[2]]
end

function FloatWin:_compute_ref(scale, extra, force)
	if scale.ref then
		local parsed = M.parse_ref(scale.ref)

		local reffunc = self:get_ref_func(parsed)
		return function () return reffunc() + (extra and scale + extra() or scale) end
	elseif force == true then
		return function () return extra and (scale + extra()) or scale end
	end
end

local function swapcorners(layout)
	return {
		x0 = layout.x1,
		y0 = layout.y1,
		x1 = layout.x0,
		y1 = layout.y0,
		margins = layout.margins,
		visible = layout.visible
	}
end

function FloatWin:layout() -- TODO: Keep layout system, maybe make implementation more adaptable. Actually do it now.
	local g = Graph:new()

	local layout = {}


	for name, l in pairs(self.winlayout) do -- TODO: Maybe do it by x0, y0 and width + height (instead of x1 and y1), as nvim_open_win or whatever it is uses width and height, so updating the x1 on a change is innefienct
		local size = l.size or {}
		local anchor = l.anchor
		local margins = l.margins or {}

		local ref1s = {
			x = size.x or anchor.x1,
			y = size.y or anchor.y1
		}

		layout[name] = {
			x0 = self:_compute_ref(anchor.x0) or anchor.x0,
			y0 = self:_compute_ref(anchor.y0) or anchor.y0,
			x1 = self:_compute_ref(ref1s.x, size.x and function () return self._computed[name].x0 end, size.x ~= nil),
			y1 = self:_compute_ref(ref1s.y, size.y and function () return self._computed[name].y0 end, size.y ~= nil),
			margins = {top = margins.top or scale.Scale {}, bottom = margins.bottom or scale.Scale {}, right = margins.right or scale.Scale {}, left = margins.left or scale.Scale {}},
			visible = l.visible ~= nil and l.visible or true
		}

		if l.visible == false then
			layout[name] = swapcorners(layout[name])
		end

		g:add_node(name .. ".x0", { itemref(anchor.x0.ref) }) -- TODO: Account for margins changing by themselves, not just when invisibling
		g:add_node(name .. ".y0", { itemref(anchor.y0.ref) })
		g:add_node(name .. ".x1", { size.x ~= nil and name .. ".x0" or itemref(ref1s.x.ref), size.x and itemref(ref1s.x.ref) }) -- If set by width, changes to x/y0 should also change the respective x/y1
		g:add_node(name .. ".y1", { size.y ~= nil and name .. ".y0" or itemref(ref1s.y.ref), size.y and itemref(ref1s.y.ref) })
		g:add_node(name .. ".top", {})
		g:add_node(name .. ".bottom", {})
		g:add_node(name .. ".right", {})
		g:add_node(name .. ".left", {})
	end

	g:prebuild()

	return g, layout
end

local prop_to_dirty = {
	["size.x"] = { "x1" },
	["size.y"] = { "y1" },
	["anchor.x0"] = { "x0" },
	["anchor.y0"] = { "y0" },
	["anchor.x1"] = { "x1" },
	["anchor.y1"] = { "y1" },
	["margin.top"] = { "top" },
	["margin.bottom"] = { "bottom" },
	["margin.right"] = { "right" },
	["margin.left"] = { "left" },
	["visible"] = { "x0", "y0", "x1", "y1" } -- For visible to work for refs, we can swap xy0 and xy1, so top will be at the bottom, and etc
}

function FloatWin:compute(dirty)
	-- print(vim.inspect(self._wing))
	self._computed = self._computed or {}
	local order = self._wing:filter(dirty or true, true)

	for _, n in ipairs(order) do
		local np = M.parse_ref(n)
		self._dirty_prop[np[1]] = true
		local l = self._layout[np[1]][np[2]]
		local v = type(l) == "function" and l() or l
		self._computed[np[1]] = self._computed[np[1]] or {}
		self._computed[np[1]][np[2]] = v
	end
end

function FloatWin:set_prop(win, prop, val)
	if prop == "visible" then
		if self._layout[win].visible == val then return end
		self._layout[win].visible = val
		self._layout[win] = swapcorners(self._layout[win])
		return
	end

	local parsed = M.parse_ref(prop)
	local item = parsed[2]

	if val.ref then -- If refs change, then layout and graph must be reset. Might be better
		self._recache = true
	end

	if parsed[1] == "size" then
		self._layout[win][item .. "1"] = self:_compute_ref(val, function () return self._computed[win][item .. "0"] end, true)
	else
		self._layout[win][item] = val
	end
end

function FloatWin:get_prop(win, prop)
	-- TODO: Implement, but before find a better way to have different representations of properties (i.e. anchor.x0+1 vs size.x)
end

function FloatWin:update_layout(win, prop, val) -- TODO: support changing from using xy1 to width + height and vice.versa
	local dirty = {}
	for _, i in ipairs(prop_to_dirty[prop]) do
		table.insert(dirty, win .. "." .. i)
	end

	self:set_prop(win, prop, val)

	self:compute(dirty)

	if self.auto_reload then self:update() end
end

function FloatWin:new(opts)
	-- opts = vim.tbl_deep_extend("force", FloatWin.default_opts, opts or {}) -- BUG: Some reason this doesn't work, maybe deep extend doesn't like mettables
	local w = {}

	w.winlayout = opts.windows
	w.size = opts.size
	w.centre = opts.centre
	w.auto_reload = opts.auto_reload
	w.buffers = {}
	w.windows = {}

	for k, v in pairs(opts.buffers) do
		local id = vim.api.nvim_create_buf(false, true)
		if type(k) == "number" then
			w.buffers[v] = id
		else
			local bopts = v -- TODO: Do something with this
			w.buffers[k] = id
		end
	end

	setmetatable(w, self)

	w._wing, w._layout = w:layout()
	w._dirty_prop = {}
	return w
end

function FloatWin:open()
	if self._layout == nil or self._recache == true then
		self._wing, self._layout = self:layout()
		self._computed = nil
		self._recache = false
	end

	if self._computed == nil then
		self:compute()
	end

	local width = math.floor(self.size.x * vim.o.columns)
	local height = math.floor(self.size.y * vim.o.lines)
	local col = math.floor(self.centre.x * vim.o.columns - width / 2)
	local row = math.floor(self.centre.y * vim.o.lines - height / 2)

	for name, opts in pairs(self._computed) do
		local x0 = math.floor(opts.x0 * width)
		local x1 = math.floor(opts.x1 * width)
		local y0 = math.floor(opts.y0 * height)
		local y1 = math.floor(opts.y1 * height)

		-- print(name, vim.inspect(opts), self.buffers[name], x0, x1, y0, y1, row, col, x1 - x0, y1 - y0, row + y0, col + x0)
		-- print(vim.api.nvim_buf_is_valid(self.buffers[name]))

		self.windows[name] = vim.api.nvim_open_win(self.buffers[name], false, {
			relative = "editor",
			width = x1 - x0,
			height = y1 - y0,
			row = row + y0,
			col = col + x0,
			-- border = "rounded",
			title = name,
			style = 'minimal'
		})

		-- print(name, self.buffers[name])
	end
end

function FloatWin:update()
	local width = math.floor(self.size.x * vim.o.columns)
	local height = math.floor(self.size.y * vim.o.lines)
	local col = math.floor(self.centre.x * vim.o.columns - width / 2)
	local row = math.floor(self.centre.y * vim.o.lines - height / 2)


	for k, v in pairs(self._dirty_prop) do
		if v ~= true then goto continue end

		if self._layout[k].visible == false then
			vim.api.nvim_win_set_config(self.windows[k], {
				hide = true
			})

			goto continue
		end

		local opts = self._computed[k]
		local x0 = math.floor(opts.x0 * width)
		local x1 = math.floor(opts.x1 * width)
		local y0 = math.floor(opts.y0 * height)
		local y1 = math.floor(opts.y1 * height)

		vim.api.nvim_win_set_config(self.windows[k], {
			relative = "editor",
			width = x1 - x0,
			height = y1 - y0,
			row = row + y0,
			col = col + x0,
			hide = false
		})

		self._dirty_prop[k] = false -- TODO: Maybe don't need this as we reset dirty prop at end of update

		::continue::
	end

	self._dirty_prop = {}
end

M.FloatWin = FloatWin

return M
