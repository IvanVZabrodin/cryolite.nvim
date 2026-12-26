---@type Cryolite.Module
local M = {}

-- M.dependencies = { "lualine.nvim/lualine.nvim" }

local list = require("cryolite.util.list")
local lualineopts = {}

local function merge_parts(a, b)
	a.bt_ignore = vim.list_extend(a.bt_ignore or {}, b.bt_ignore or {})
	a.ft_ignore = vim.list_extend(a.ft_ignore or {}, b.ft_ignore or {})
	a.always_inactive = vim.list_extend(a.always_inactive or {}, b.always_inactive or {})
	return a
end

function M.confmerge(a, b)
	-- local res = vim.tbl_deep_extend('force', a, b)
	-- if b.update_events and a.update_events then vim.list_extend(res.update_events, a.update_events) end
	local wc = (a.column or {}).wrapchar or (b.column or {}).wrapchar
	a.update_events = vim.list_extend(a.update_events or {}, b.update_events or {})
	a.column = merge_parts(a.column or {}, b.column or {})
	a.column.wrapchar = wc
	a.line = merge_parts(a.line or {}, b.line or {})
	a.win = merge_parts(a.win or {}, b.win or {})
	a.global = merge_parts(a.global or {}, b.global or {})
	return a
end

M.submodules = {
	{ "lewis6991/gitsigns.nvim", events = { "BufReadPost", "BufNewFile" } },
	{
		"shellRaining/hlchunk.nvim",
		events = { "BufReadPost", "BufNewFile" },
		opts = { chunk = { enable = true } },
	},
}

M.dependencies = {
	{
		"ui.highlight",
		opts = {
			Status = {
				Column = {
					Current = "CursorLineNr",
					Relative = "LineNr",
				},
				Line = {
					Mode = {
						Normal = { def = true, nocombine = true, fg = "#16161d", bg = "#7e9cd8" },
						Insert = { def = true, nocombine = true, fg = "#1f1f28", bg = "#98bb6c" },
						Visual = { def = true, nocombine = true, fg = "#1f1f28", bg = "#957fb8" },
						Vline = { def = true, nocombine = true, fg = "#1f1f28", bg = "#957fb8" },
						Replace = { def = true, nocombine = true, fg = "#1f1f28", bg = "#ffa066" },
						Default = { def = true, nocombine = true, fg = "#1f1f28", bg = "#ffa0ff" },
					},
				},
			},
		},
	},
	{
		"nvim-lualine/lualine.nvim",
		setup = function(opts)
			lualineopts = opts
		end,
	},
	"nvim-web-devicons",
	{
		"SmiteshP/nvim-navic",
		opts = { highlight = true, lsp = { auto_attach = true } },
	},
}

M.default_opts = {
	column = {
		bt_ignore = {},
		ft_ignore = {},
		always_inactive = {},
		wrapchar = "│",
	},
	line = {
		bt_ignore = {},
		ft_ignore = {},
		always_inactive = {},

		elements = {
			right = {},
			centre = {},
			left = {},
		},
	},
	win = {
		bt_ignore = {},
		ft_ignore = {},
		always_inactive = {},
	},
	global = {
		bt_ignore = {},
		ft_ignore = {},
		always_inactive = {},
	},
	update_events = { "WinEnter", "BufWinEnter", "BufEnter", "WinClosed" },
}

local function get_root_win(win)
	win = win or vim.api.nvim_get_current_win()

	local seen = {}

	while vim.api.nvim_win_is_valid(win) do
		-- prevent cycles
		if seen[win] then
			break
		end
		seen[win] = true

		local cfg = vim.api.nvim_win_get_config(win)

		-- non-floating window = root
		if cfg.relative == "" then
			return win
		end

		-- floats may point to their parent window
		if cfg.win and cfg.win ~= win then
			win = cfg.win
		else
			break
		end
	end

	return win
end

local components = {}

local modestostr = {
	["n"] = { "NORMAL", "N", "CryoStatusLineModeNormal" },
	["i"] = { "INSERT", "I", "CryoStatusLineModeInsert" },
	["v"] = { "VISUAL", "V", "CryoStatusLineModeVisual" },
	["V"] = { "V-LINE", "L", "CryoStatusLineModeVline" },
	["R"] = { "REPLACE", "R", "CryoStatusLineModeReplace" },
}

components.Mode = function(size)
	local m = vim.fn.mode()
	local def = modestostr[m] or { vim.fn.mode(1), m, "CryoStatusLineModeDefault" }

	if size < 50 then
		return { "%#" .. def[3] .. "# " .. def[2] .. " %#StatusLine#" }
	end
	return { "%#" .. def[3] .. "# " .. def[1] .. " %#StatusLine#" }
end

M.components = components

local popts = {}

_G.status = {}

function _G.status.column()
	if vim.v.virtnum ~= 0 then
		return "%#CryoStatusColumnRelative#" .. popts.column.wrapchar
	end
	return vim.v.relnum == 0 and ("%#CryoStatusColumnCurrent#" .. tostring(vim.v.lnum))
		or ("%#CryoStatusColumnRelative#" .. tostring(vim.v.relnum))
end

function _G.status.fold()
	if vim.v.virtnum ~= 0 then
		return " "
	end
	local lnum = vim.v.lnum
	local hl = vim.v.relnum == 0 and "%#CryoStatusColumnCurrent#" or "%#CryoStatusColumnRelative#"

	if vim.fn.foldlevel(lnum - 1) < vim.fn.foldlevel(lnum) then
		if vim.fn.foldclosed(lnum) == -1 then
			return hl .. "▾"
		else
			return hl .. "▸"
		end
	end

	return " "
end

function _G.status.win()
	local file = vim.fn.expand("%:t")
	if file == "" then
		file = "SCRATCH"
	end
	local fullpath = vim.fn.expand("%:p:h")
	local dir = vim.lsp.buf.list_workspace_folders()[1] or fullpath
	local rel = vim.fs.relpath(dir, fullpath) or ""
	if rel == "." then
		rel = ""
	end
	local pathstr = ""
	for i in string.gmatch(rel, "([^/]+)") do
		pathstr = pathstr .. i .. " > "
	end

	local navic_str = ""
	local navic_data = require("nvim-navic").get_data()
	if navic_data and #navic_data > 0 then
		local parts = {}
		for _, node in ipairs(navic_data) do
			local icon_hl = "NavicIcons" .. node.type
			local text_hl = "NavicText"
			-- node.icon already includes the icon character navic was configured with
			table.insert(parts, "%#" .. icon_hl .. "#" .. node.icon .. "%#" .. text_hl .. "#" .. node.name)
		end
		navic_str = "%#NavicSeparator# > %#WinBar#" .. table.concat(parts, "%#NavicSeparator# > %#WinBar#")
	end

	local icon, hl = require("nvim-web-devicons").get_icon_by_filetype(vim.bo.filetype)
	return pathstr
		.. "%#"
		.. (hl or "WinBar")
		.. "#"
		.. (icon or require("nvim-web-devicons").get_default_icon().icon)
		.. " "
		.. file
		.. navic_str
end

_G.status.p = 0

function _G.status.line()
	local win_width = vim.o.laststatus == 3 and vim.o.columns or vim.api.nvim_win_get_width(0)
	local prev_col = nil
	for k, i in ipairs(popts.line.elements.left) do
		local val = i(win_width)
	end
	_G.status.p = _G.status.p + 1
	return components.Mode(win_width)[1] .. tostring(_G.status.p)
end

function M.stcol(w, root)
	if w == root then
		return "%{%v:lua.status.fold()%} %s%=%{%v:lua.status.column()%}%#CryoStatusColumnRelative# "
	end
	return "%{%v:lua.status.fold()%} %s%=%#CryoStatusColumnRelative#%{v:lnum}%#CryoStatusColumnRelative# "
end

function M.stline(w, root)
	-- return "%{%v:lua.status.line()%}"
end

function M.stwin(w, root)
	return "%{%v:lua.status.win()%}"
end

function M.update()
	local root = get_root_win()

	for _, w in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(w).relative == "" then
			local bufnr = vim.fn.winbufnr(w)
			local bt = vim.bo[bufnr].buftype
			local ft = vim.bo[bufnr].filetype

			if popts.global.always_inactive[ft] then
				goto continue
			end

			if popts.global.bt_ignore[bt] or popts.global.ft_ignore[ft] then
				-- vim.wo[w].statusline = " "
				vim.wo[w].statuscolumn = ""
				vim.wo[w].foldcolumn = "0"
				vim.wo[w].winbar = ""
				vim.wo[w].signcolumn = "no"
				goto continue
			end

			if not popts.column.always_inactive[ft] then
				if not (popts.column.bt_ignore[bt] or popts.column.ft_ignore[ft]) then
					vim.wo[w].statuscolumn = M.stcol(w, root)
					vim.wo[w].foldcolumn = "1"
					vim.wo[w].signcolumn = "yes"
				else
					vim.wo[w].statuscolumn = ""
					vim.wo[w].foldcolumn = "0"
					vim.wo[w].signcolumn = "no"
				end
			end

			if not popts.win.always_inactive[ft] then
				if not (popts.win.bt_ignore[bt] or popts.win.ft_ignore[ft]) then
					vim.wo[w].winbar = M.stwin(w, root)
				else
					vim.wo[w].winbar = ""
				end
			end

			-- if not (popts.line.bt_ignore[bt] or popts.line.ft_ignore[ft]) then
			-- 	vim.wo[w].statusline = M.stline(w, root)
			-- else
			-- 	vim.wo[w].statusline = " "
			-- end
		end
		::continue::
	end
end

function M.setup(opts)
	popts = {
		column = {
			bt_ignore = list.Set(opts.column.bt_ignore or {}),
			ft_ignore = list.Set(opts.column.ft_ignore or {}),
			always_inactive = list.Set(opts.column.always_inactive or {}),
			wrapchar = opts.column.wrapchar or "",
		},
		line = {
			bt_ignore = list.Set(opts.line.bt_ignore or {}),
			ft_ignore = list.Set(opts.line.ft_ignore or {}),
			always_inactive = list.Set(opts.line.always_inactive or {}),
			elements = opts.line.elements,
		},
		win = {
			ft_ignore = list.Set(opts.win.ft_ignore),
			bt_ignore = list.Set(opts.win.bt_ignore),
			always_inactive = list.Set(opts.win.always_inactive or {}),
		},
		global = {
			ft_ignore = list.Set(opts.global.ft_ignore),
			bt_ignore = list.Set(opts.global.bt_ignore),
			always_inactive = list.Set(opts.global.always_inactive or {}),
		},
	}

	local k = opts.line.ft_ignore
	vim.list_extend(k, opts.global.ft_ignore)
	lualineopts = vim.tbl_deep_extend(
		"force",
		lualineopts,
		{ options = { disabled_filetypes = { statusline = k }, ignore_focus = opts.line.always_inactive } }
	)

	-- local ltime = vim.uv.hrtime()
	require("lualine").setup(lualineopts)
	-- local etime = vim.uv.hrtime()
	-- print(("lualine setup took %.2f ms"):format((etime - ltime) / 1e6))

	vim.o.numberwidth = 7
	vim.o.signcolumn = "yes"
	vim.o.relativenumber = true
	vim.o.foldmethod = "expr"
	-- vim.o.foldexpr = vim.treesitter.foldexpr
	vim.o.foldtext = ""
	vim.o.foldlevel = 99
	vim.o.foldnestmax = 4
	vim.o.foldcolumn = "1"
	vim.o.foldenable = true

	local augr = vim.api.nvim_create_augroup("CryoUIStatus", { clear = false })

	for _, i in pairs(opts.update_events) do
		if type(i) == "string" then
			vim.api.nvim_create_autocmd({ i }, {
				group = augr,
				callback = function(args)
					M.update()
				end,
			})
		else
			vim.api.nvim_create_autocmd({ i[1] }, {
				group = augr,
				pattern = i[2],
				callback = function(args)
					M.update()
				end,
			})
		end
	end
end

return M
