vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4

return {
	-- modules here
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
		},
		{
			"OXY2DEV/markview.nvim",
			dependencies = { "nvim-cmp" },
		},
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
		},
		neotree = { map = " n", def = "<CMD>Neotree<CR>" },
		change = { map = "<C-c>", def = '"_ciw' },
		wkhelp = { map = " ?", def = "<CMD>lua require('which-key').show()<CR>", mode = "nv" },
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
