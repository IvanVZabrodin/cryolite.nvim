local M = {}

---@class Cryolite.UI.Buffer
local Buffer = {}

---@param opts { id: integer, listed: boolean, scratch: boolean }
---@return Cryolite.UI.Buffer
function Buffer:new(opts)
	opts = opts or {}
	---@class Cryolite.UI.Buffer
	local o = {}

	o.id = opts.id or vim.api.nvim_create_buf(opts.listed or false, opts.scratch or true)
	o.eg = vim.api.nvim_create_namespace("CryoBuf" .. tostring(o.id))

	setmetatable(o, self)
	self.__index = self
	return o
end

---make sure at least linecount lines are available after this call
---@param linecount integer total line count that should be available after this
function Buffer:allocate_lines(linecount)
	local curr = vim.api.nvim_buf_line_count(self.id)
	if curr >= linecount then return end
	vim.api.nvim_buf_set_lines(self.id, -1, -1, false, vim.fn['repeat']({""}, linecount - curr))
end

---direct blit, do not use unless as is a temp. Use elements for efficiency
---this does not save extmarks or anything.
---@param pos Cryolite.UI.Position top left position of text
---@param text (table<any, string> | string)[] list of lines. Each line can either just be a string or separated into a table for separate marks
---@param marks (table<any, vim.api.keyset.set_extmark> | vim.api.keyset.set_extmark)[]? extmarks (like highlights or virtual text) to use. Same structure as text
function Buffer:blit(pos, text, marks)
	marks = marks or {}
	self:allocate_lines(pos.y + #text)
	local lines = vim.api.nvim_buf_get_lines(self.id, pos.y, pos.y + #text, true)
	for y, l in ipairs(text) do
		local lm = marks[y] or {}
		lm = lm[1] and lm or { lm }
		l = type(l) == "table" and l or { l } --[=[@cast l string[]]=]
		local cline = lines[y]
		for k, sec in pairs(l) do
			if #cline < pos.x then
				vim.api.nvim_buf_set_text(self.id, pos.y + y - 2, #cline, pos.y + y - 2, #cline, { string.rep(" ", pos.x - #cline) .. sec })
			elseif #cline < pos.x + #sec then
				vim.api.nvim_buf_set_text(self.id, pos.y + y - 2, pos.x, pos.y + y - 2, #cline, { sec })
			else
				vim.api.nvim_buf_set_text(self.id, pos.y + y - 2, pos.x, pos.y + y - 2, pos.x + #sec, { sec })
			end
			if lm[k] then
				local mopts = vim.tbl_deep_extend('force', { end_col = pos.x + #sec }, lm[k] or {})
				vim.api.nvim_buf_set_extmark(self.id, self.eg, pos.y + y - 2, pos.x, mopts)
			end
		end
	end
end

---comment
---@param element Cryolite.UI.Element
---@param pos Cryolite.UI.Position
---@param size Cryolite.UI.Position
function Buffer:render_element(element, pos, size)
	local rend = element:render(size)
end

M.Buffer = Buffer

return M
