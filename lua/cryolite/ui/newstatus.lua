---@type Cryolite.Module
local M = {}

M.submodules = {
	{
		"rebelot/heirline.nvim",
		dependencies = {
			"theme",
			-- "nvim-lua/lsp-status.nvim",
			"nvim-web-devicons",
			{ "lewis6991/gitsigns.nvim", events = { "BufReadPost", "BufNewFile" } },
		},
		events = { "UiEnter" },
		setup = function(opts)
			local conditions = require("heirline.conditions")
			local utils = require("heirline.utils")
			local colors = {
				bright_bg = utils.get_highlight("Folded").bg,
				bright_fg = utils.get_highlight("Folded").fg,
				red = utils.get_highlight("DiagnosticError").fg,
				dark_red = utils.get_highlight("DiffDelete").bg,
				green = utils.get_highlight("String").fg,
				blue = utils.get_highlight("Function").fg,
				gray = utils.get_highlight("NonText").fg,
				orange = utils.get_highlight("Constant").fg,
				purple = utils.get_highlight("Statement").fg,
				cyan = utils.get_highlight("Special").fg,
				diag_warn = utils.get_highlight("DiagnosticWarn").fg,
				diag_error = utils.get_highlight("DiagnosticError").fg,
				diag_hint = utils.get_highlight("DiagnosticHint").fg,
				diag_info = utils.get_highlight("DiagnosticInfo").fg,
				git_del = utils.get_highlight("diffDeleted").fg,
				git_add = utils.get_highlight("diffAdded").fg,
				git_change = utils.get_highlight("diffChanged").fg,
				dark_fg = utils.get_highlight("StatusLineNC").bg,
			}
			require("heirline").load_colors(colors)

			local statuslines = {
				static = {
					mode_colors_map = {
						n = "blue",
						i = "green",
						v = "cyan",
						V = "cyan",
						["\22"] = "cyan",
						c = "orange",
						s = "purple",
						S = "purple",
						["\19"] = "purple",
						R = "orange",
						r = "orange",
						["!"] = "red",
						t = "red",
					},
					mode_color = function(self)
						local mode = conditions.is_active() and vim.fn.mode() or "n"
						return self.mode_colors_map[mode]
					end,
				},
			}

			local ViMode = {
				init = function(self)
					self.mode = vim.fn.mode(1)
				end,

				static = {
					mode_names = {
						n = "NORMAL",
						no = "N?",
						nov = "N?",
						noV = "N?",
						["no\22"] = "N?",
						niI = "Ni",
						niR = "Nr",
						niV = "Nv",
						nt = "Nt",
						v = "VISUAL",
						vs = "Vs",
						V = "V-LINE",
						Vs = "Vs",
						["\22"] = "^V",
						["\22s"] = "^V",
						s = "S",
						S = "S_",
						["\19"] = "^S",
						i = "INSERT",
						ic = "Ic",
						ix = "Ix",
						R = "REPLACE",
						Rc = "Rc",
						Rx = "Rx",
						Rv = "Rv",
						Rvc = "Rv",
						Rvx = "Rv",
						c = "COMMAND",
						cv = "Ex",
						r = "...",
						rm = "M",
						["r?"] = "?",
						["!"] = "!",
						t = "T",
					},
					mode_colors = {
						n = "blue",
						i = "green",
						v = "cyan",
						V = "cyan",
						["\22"] = "cyan",
						c = "orange",
						s = "purple",
						S = "purple",
						["\19"] = "purple",
						R = "orange",
						r = "orange",
						["!"] = "red",
						t = "red",
					},
				},
				provider = function(self)
					return "  %2(" .. self.mode_names[self.mode] .. "%) "
				end,

				hl = function(self)
					-- local mode = self.mode:sub(1, 1)
					return { bg = self:mode_color(), fg = "dark_fg", bold = false }
				end,

				update = {
					"ModeChanged",
					pattern = "*:*",
					callback = vim.schedule_wrap(function()
						vim.cmd("redrawstatus")
					end),
				},

				{
					condition = function()
						return not conditions.has_diagnostics()
					end,
					provider = " ",
					hl = function(self)
						-- local mode = self.mode:sub(1, 1)
						return {
							fg = self:mode_color(),
							bg = "dark_fg",
							bold = true,
						}
					end,
					-- update = { "DiagnosticChanged", "BufEnter", "ModeChanged" },
				},

				{
					condition = function()
						return conditions.has_diagnostics()
					end,
					provider = " ",
					hl = function(self)
						-- local mode = self.mode:sub(1, 1)
						return {
							fg = self:mode_color(),
							bg = "bright_bg",
							bold = true,
						}
					end,
					update = { "DiagnosticChanged", "BufEnter", "ModeChanged" },
				},
			}
			local fileicon = {
				init = function(self)
					local fname = self.filename
					local ext = vim.fn.fnamemodify(fname, ":e")
					self.icon, self.iconcol =
						require("nvim-web-devicons").get_icon_color(fname, ext, { default = true })
				end,
				provider = function(self)
					return self.icon and (" " .. self.icon .. " ")
				end,
				hl = function(self)
					return { fg = self.iconcol }
				end,
			}
			local filename = {
				provider = function(self)
					local fname = vim.fn.fnamemodify(self.filename, ":.")
					if fname == "" then
						return "[No Name] "
					end

					if not conditions.width_percent_below(#fname, 0.25) then
						fname = vim.fn.pathshorten(fname)
					end
					return fname .. " "
				end,

				hl = { fg = utils.get_highlight("Directory").fg },
			}
			local fileflags = {
				{
					condition = function()
						return vim.bo.modified
					end,
					provider = "[+] ",
					hl = { fg = "green" },
				},
				{
					condition = function()
						return not vim.bo.modifiable or vim.bo.readonly
					end,
					provider = " ",
					hl = { fg = "orange" },
				},
			}
			local fileblock = {
				init = function(self)
					self.filename = vim.api.nvim_buf_get_name(0)
				end,

				hl = { bg = "bright_bg" },
			}

			fileblock = utils.insert(
				fileblock,
				{
					provider = " ",
					hl = { fg = "bright_bg", bg = "dark_fg" },
				},
				fileicon,
				filename,
				fileflags,
				{ provider = "%<" },
				{
					provider = " ",
					hl = { fg = "bright_bg", bg = "dark_fg" },
				}
			)
			local diagnostics = {
				condition = conditions.has_diagnostics,

				static = {
					error_icon = " ",
					warn_icon = " ",
					info_icon = " ",
					hint_icon = "󰌵 ",
				},

				init = function(self)
					self.errors = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.ERROR })
					self.warnings = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.WARN })
					self.hints = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.HINT })
					self.info = #vim.diagnostic.get(0, { severity = vim.diagnostic.severity.INFO })
				end,

				hl = { bg = "bright_bg" },

				update = { "DiagnosticChanged", "BufEnter" },

				-- {
				-- 	provider = "",
				-- },
				{
					provider = function(self)
						-- 0 is just another output, we can decide to print it or not!
						return self.errors > 0 and (self.error_icon .. self.errors .. " ")
					end,
					hl = { fg = "diag_error" },
				},
				{
					provider = function(self)
						return self.warnings > 0 and (self.warn_icon .. self.warnings .. " ")
					end,
					hl = { fg = "diag_warn" },
				},
				{
					provider = function(self)
						return self.info > 0 and (self.info_icon .. self.info .. " ")
					end,
					hl = { fg = "diag_info" },
				},
				{
					provider = function(self)
						return self.hints > 0 and (self.hint_icon .. self.hints)
					end,
					hl = { fg = "diag_hint" },
				},
				{
					provider = " ",
					hl = { bg = "dark_fg", fg = "bright_bg" },
				},
				-- {
				-- 	provider = "]",
				-- },
			}
			local Git = {
				condition = conditions.is_git_repo,

				init = function(self)
					self.status_dict = vim.b.gitsigns_status_dict
					self.has_changes = self.status_dict.added ~= 0
						or self.status_dict.removed ~= 0
						or self.status_dict.changed ~= 0
				end,

				hl = { fg = "orange" },

				{ -- git branch name
					provider = function(self)
						return " " .. self.status_dict.head
					end,
					hl = { bold = true },
				},
				-- You could handle delimiters, icons and counts similar to Diagnostics
				{
					condition = function(self)
						return self.has_changes
					end,
					provider = "(",
				},
				{
					provider = function(self)
						local count = self.status_dict.added or 0
						return count > 0 and ("+" .. count)
					end,
					hl = { fg = "git_add" },
				},
				{
					provider = function(self)
						local count = self.status_dict.removed or 0
						return count > 0 and ("-" .. count)
					end,
					hl = { fg = "git_del" },
				},
				{
					provider = function(self)
						local count = self.status_dict.changed or 0
						return count > 0 and ("~" .. count)
					end,
					hl = { fg = "git_change" },
				},
				{
					condition = function(self)
						return self.has_changes
					end,
					provider = ")",
				},
			}
			local lspstatus = {
				provider = vim.lsp.status,
				hl = { fg = "gray" },
			}
			local Ruler = {
				-- %l = current line number
				-- %L = number of lines in the buffer
				-- %c = column number
				-- %P = percentage through file of displayed window
				provider = "%7(%l/%3L%):%2c %P",
			}
			statuslines = utils.insert(
				statuslines,
				ViMode,
				diagnostics,
				Git,
				{ provider = "%=" },
				fileblock,
				{ provider = "%=" },
				lspstatus,
				Ruler
			)
			-- local test = utils.surround({ "", "" }, function()
			-- 	local mode = vim.fn.mode(1):sub(1, 1)
			-- 	return { bg = ViMode.static.mode_colors[mode], fg = "dark_fg", bold = true }
			-- end, { ViMode })
			require("heirline").setup({
				statusline = statuslines,
			})
		end,
	},
}

M.setup = function(opts) end
local random_icons = [[
󰋙  󰘧  󰘳  󰌷  󰆧  󰏘  󰈔  󰈙  󰉋  󰉖
󰒓  󰒔  󰒓  󰆍  󰑓  󰊢  󰊕  󰕳  󰅖  󰅗
󰈔 󰈚 󰈙 󰏘 󰗆 󰗇 󰙅 󰑕 󰋚 󰋁
󰈔  file
󰘧  terminal
󰗆  buffer
󰋚  time
󰑕  search
󰊢 󰊕 󰘬 󰘭 󰘮 󰘯 󰘰 󰘱 󰘲 󰘳
󰘧
󰜗
󰔄
◇













]]
return M
