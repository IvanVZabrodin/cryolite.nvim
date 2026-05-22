local M = {}

local layout = require("cryolite.core.ui.layout")

---@class Cryolite.UI.FloatWin : Cryolite.UI.BaseLayout
local FloatWin = layout.BaseLayout:new()

---@param opts table
---@return Cryolite.UI.FloatWin
function FloatWin:new(opts)
	local w = {}

	w.layout = opts.windows
	w.size = opts.size
	w.centre = opts.centre
	w.auto_reload = opts.auto_reload or false
	w.auto_fillbuff = opts.auto_fillbuff or true
	w.buffers = {}
	w.windows = {}
	w.bufsizes = {}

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
	self.__index = self

	w._layout, w._graph = w:build()
	w._dirty_prop = {}
	return w
end

function FloatWin:update_origin(size, centre)
	self.size = size or self.size
	self.centre = centre or self.centre

	self._computed = {}
	self:compute_single()
end

function FloatWin:open()
	-- if self._layout == nil or self._recache == true then
	-- 	self._wing, self._layout = self:layout()
	-- 	self._computed = nil
		-- self._recache = false
	-- end

	if self._computed == nil then
		self._computed = {}
		self:compute_single()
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

		self.bufsizes[name] = { x = x1 - x0, y = y1 - y0 }

		-- print(vim.api.nvim_buf_is_valid(self.buffers[name]))

		self.windows[name] = vim.api.nvim_open_win(self.buffers[name], false, {
			relative = "editor",
			width = x1 - x0,
			height = y1 - y0,
			row = row + y0,
			col = col + x0,
			-- border = "rounded",
			title = name,
			style = 'minimal',
		})

		local win = self.windows[name]

		vim.wo[win].scrolloff = 999
		vim.wo[win].sidescrolloff = 0
		-- vim.bo[self.buffers[name]].mousescroll = "hor:0"
		vim.wo[win].winfixbuf = true
		vim.wo[win].wrap = false

		if self.auto_fillbuff then
			-- vim.print(name, x1 - x0, y1 - y0, #vim.fn["repeat"]({string.rep(" ", x1 - x0)}, y1 - y0))
			-- vim.api.nvim_buf_set_lines(self.buffers[name], 0, -1, false, vim.fn["repeat"]({string.rep(" ", x1 - x0)}, y1 - y0))
		end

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

		-- if self._layout[k].visible == false then
		-- 	vim.api.nvim_win_set_config(self.windows[k], {
		-- 		hide = true
		-- 	})
		--
		-- 	goto continue
		-- end

		local opts = self._computed[k]
		local x0 = math.floor(opts.x0 * width)
		local x1 = math.floor(opts.x1 * width)
		local y0 = math.floor(opts.y0 * height)
		local y1 = math.floor(opts.y1 * height)

		self.bufsizes[k] = { x = x1 - x0, y = y1 - y0 }

		vim.api.nvim_win_set_config(self.windows[k], {
			relative = "editor",
			width = x1 - x0,
			height = y1 - y0,
			row = row + y0,
			col = col + x0,
			hide = false
		})

		if self.auto_fillbuff then
			-- vim.api.nvim_buf_set_lines(self.buffers[k], 0, -1, false, vim.fn["repeat"]({string.rep(" ", x1 - x0)}, y1 - y0))
		end


		self._dirty_prop[k] = false -- TODO: Maybe don't need this as we reset dirty prop at end of update

		::continue::
	end

	self._dirty_prop = {}
end

M.FloatWin = FloatWin

return M
