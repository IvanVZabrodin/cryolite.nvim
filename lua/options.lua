vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.shortmess:append("I")
vim.opt.shell = "C:/msys64/usr/bin/bash.exe"
vim.opt.shellcmdflag = "-c "
vim.opt.shellxquote = ""
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldmethod = "expr"
vim.opt.foldenable = true
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.rtp:append("~/code/nvimplugins/codewars")
-- vim.opt.shellquote = ""

vim.api.nvim_create_autocmd("FileType", {
	pattern = "cpp",
	callback = function()
		vim.schedule(function()
			vim.cmd("normal! zx")
		end)
	end,
})

return {
	-- modules here
	---@type Cryolite.Config.ModList
	modules = {
		["neotree"] = {
			"nvim-neo-tree/neo-tree.nvim",
			---@module "neo-tree"
			---@type neotree.Config?
			opts = { filesystem = { filtered_items = { visible = true } }, popup_border_style = "rounded" },
			dependencies = {
				"nvim-lua/plenary.nvim",
				"nvim-tree/nvim-web-devicons",
				"MunifTanjim/nui.nvim",
				"s1n7ax/nvim-window-picker",
			},
		},
		["theme"] = {
			"rebelot/kanagawa.nvim",
			setup = function(_)
				vim.cmd.colorscheme("kanagawa-wave")
			end,
			priority = 200,
		},
		{ "nvim-telescope/telescope.nvim", dependencies = { "plenary" } },
		{
			"goolord/alpha-nvim",
			setup = function(opts)
				local theme = require("alpha.themes.dashboard")
				theme.section.header.val = {
					"              .,-:;//;:=,",
					"          . :H@@@MM@M#H/.,+%;,",
					"       ,/X+ +M@@M@MM%=,-%HMMM@X/,",
					"     -+@MM; $M@@MH+-,;XMMMM@MMMM@+-",
					"    ;@M@@M- XM@X;. -+XXXXXHHH@M@M#@/.",
					"  ,%MM@@MH ,@%=             .---=-=:=,.",
					"  =@#@@@MX.,                -%HX$$%%%:;",
					" =-./@M@M$                   .;@MMMM@MM:",
					" X@/ -$MM/                    . +MM@@@M$",
					",@M@H: :@:                    . =X#@@@@-",
					",@@@MMX, .                    /H- ;@M@M=",
					".H@@@@M@+,                    %MM+..%#$.",
					" /MMMM@MMH/.                  XM@MH; =;",
					"  /%+%$XHH@$=              , .H@@@@MX,",
					"   .=--------.           -%H.,@@@@@MX,",
					"   .%MM@@@HHHXX$$$%+- .:$MMX =M@@MM%.",
					"     =XMMM@MM@MM#H;,-+HMM@M+ /MMMX=",
					"       =%@M@M#@$-.=$@MM@@@M; %M%=",
					"         ,:+$+-,/H#MMMMMMM@= =,",
					"               =++%%%%+/:-.",
				}
				theme.section.header.opts.hl = "AlphaHeader"

				require("alpha").setup(theme.config)
			end,
			dependors = {
				{
					"ui.status",
					opts = { update_events = { { "User", "AlphaReady" } }, global = { ft_ignore = { "alpha" } } },
				},
			},
			dependencies = {
				{ "ui.highlight", opts = { AlphaHeader = { fullname = true, def = true, link = "DiagnosticWarn" } } },
			},
			priority = 100,
		},
		{
			"OXY2DEV/markview.nvim",
			events = { { "ft", "markdown" } },
			dependencies = { "nvim-cmp" },
		},
		-- {
		-- 	"codewars",
		-- 	cryo = false,
		-- 	dependencies = { "plenary" },
		-- },
	},

	-- opts here
	lsp = {
		actions = true,
	},
	neotree = {
		filesystem = {
			filtered = {
				visible = true,
			},
		},
	},
	keybinds = {
		lsp = {
			definition = "d",
			implementation = "i",
			references = "r",
			type_definition = "t",
			action = "c",
			rename = "R",
			next_diagnostic = "]",
			prev_diagnostic = "[",
			hover = { fullmap = "m" },
			run = {
				overseer_run = "r",
				overseer_open = " ",
			},
			glance = {
				definition = "d",
				implementation = "i",
				references = "r",
				type_definition = "t",
			},
		},
		telescope = {
			prefix = " f",
			group = "Telescope",
			symbols = { map = "s", def = "<CMD>Telescope lsp_document_symbols<CR>" },
			buffers = { map = "b", def = "<CMD>Telescope buffers<CR>" },
			file = { map = "f", def = "<CMD>Telescope find_files<CR>" },
			grep = { map = "g", def = "<CMD>Telescope live_grep<CR>" },
		},
		neotree = { map = " n", def = "<CMD>Neotree<CR>" },
		change = { map = "<C-c>", def = '"_ciw' },
		wkhelp = { map = " ?", def = "<CMD>lua require('which-key').show()<CR>", mode = "nv" },
		termesc = { map = "<Esc>", def = "<CMD>stopinsert<CR>", mode = "t" },
		cwd = { map = " c", def = "<CMD>LspCwd<CR>" },
		termtoggle = " t",
	},
	["ui.status"] = {
		global = {
			ft_ignore = { "neo-tree" },
		},
		column = {
			ft_ignore = { "help" },
		},
		line = {
			always_inactive = { "help" },
		},
		win = {
			ft_ignore = { "" },
		},
	},
}
