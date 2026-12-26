---@type Cryolite.Module
local M = {}

M.submodules = {
	{
		"hrsh7th/nvim-cmp",
		events = { "InsertEnter" },
		dependencies = { "lspkind", "hrsh7th/cmp-nvim-lsp" },
		setup = function(opts)
			local cmp = require("cmp")
			cmp.setup({
				sources = {
					{ name = "lazydev", group_index = 0 },
					{ name = "nvim_lsp" },
					{ name = "buffer" },
				},
				enabled = function()
					local disabled = false
					disabled = disabled or (vim.api.nvim_get_option_value("buftype", { buf = 0 }) == "prompt")
					disabled = disabled or (vim.fn.reg_recording() ~= "")
					disabled = disabled or (vim.fn.reg_executing() ~= "")
					-- disabled = disabled or require('cmp.config.context').in_treesitter_capture('comment')
					return not disabled
				end,

				preselect = "None",
				mapping = cmp.mapping.preset.insert({
					["<C-j>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select }),
					["<CR>"] = cmp.mapping.confirm({ select = false }),
					["<Tab>"] = cmp.mapping(function(fallback)
						if vim.snippet.active({ direction = 1 }) then
							vim.snippet.jump(1)
						else
							fallback()
						end
					end, { "i", "s" }),
					["<S-Tab>"] = cmp.mapping(function(fallback)
						if vim.snippet.active({ direction = -1 }) then
							vim.snippet.jump(-1)
						else
							fallback()
						end
					end, { "i", "s" }),
				}),
				window = {
					completion = {
						border = "rounded",
						winhighlight = "FloatBorder:FloatBorder",
						winblend = 30,
					},
					documentation = {
						border = "rounded",
						winhighlight = "FloatBorder:FloatBorder",
						winblend = 30,
					},
				},
				snippet = {
					expand = function(args)
						vim.snippet.expand(args.body)
					end,
				},
				view = {
					docs = { auto_open = true },
				},
				performance = {
					fetching_timeout = 200,
				},
				formatting = {
					format = require("lspkind").cmp_format({
						mode = "symbol",
					}),
				},
				completion = {
					completeopt = "menu,menuone,noinsert",
				},
			})
		end,
	},
	{
		"jay-babu/mason-nvim-dap.nvim",
		dependencies = { "mason", "nvim-dap" },
		opts = {
			handlers = {
				function(config)
					-- all sources with no handler get passed here

					-- Keep original functionality
					require("mason-nvim-dap").default_setup(config)
				end,
				cppdbg = function(config)
					-- vim.print(config)
					require("mason-nvim-dap").default_setup(config)
				end,
			},
		},
	},
	{
		"stevearc/overseer.nvim",
		events = { "OverseerRun", "OverseerOpen", "OverseerClose" },
		dependencies = {
			"nvim-dap",
			{
				"ui.status",
				opts = {
					win = { always_inactive = { "qf", "OverseerList", "OverseerOutput" } },
					column = { always_inactive = { "qf" }, ft_ignore = { "OverseerList", "OverseerOutput" } },
					line = { always_inactive = { "qf", "OverseerList", "OverseerOutput" } },
				},
			},
			{
				"keybinds",
				opts = {
					lsp = {
						run = {
							overseer_run = { def = "<CMD>OverseerRun<CR>", desc = "Run with overseer" },
							overseer_open = { def = "<CMD>OverseerOpen!<CR>", desc = "Open overseer menus" },
						},
					},
				},
			},
		},
		opts = {},
	},
	{
		"ray-x/lsp_signature.nvim",
		events = { "InsertEnter" },
		opts = {
			bind = true,
			transparency = 30,
		},
	},
	{ "windwp/nvim-autopairs", events = { "InsertEnter" } },
	{
		"stevearc/conform.nvim",
		events = { "BufWritePre", "BufNewFile" },
		opts = {
			format_on_save = {
				timeout_ms = 5000,
			},
			formatters = {
				["clang-format"] = {
					append_args = { "-style=file" },
				},
			},
			-- log_level = vim.log.levels.DEBUG
		},
	},
	{
		"mimikun/mason-conform.nvim",
		dependencies = { "mason", "conform" },
		events = { "BufWritePre", "BufNewFile" },
		opts = {
			handlers = {
				function(formatter)
					require("conform").formatters_by_ft = require("mason-conform").formatter_handler(formatter)
				end,
			},
		},
	},
	{
		"dnlhc/glance.nvim",
		events = { "Glance" },
	},
	{
		"mason-org/mason.nvim",
		events = { "Mason" },
	},
	{
		"mfussenegger/nvim-dap",
		modname = "dap",
		events = {
			"DapContinue",
			"DapDisconnect",
			"DapNew",
			"DapTerminate",
			"DapRestartFrame",
			"DapStepInto",
			"DapStepOut",
			"DapStepOver",
			"DapPause",
			"DapEval",
			"DapToggleRepl",
			"DapClearBreakpoints",
			"DapToggleBreakpoint",
			"DapSetLogLevel",
			"DapShowLog",
		},
		dependencies = {
			{
				"keybinds",
				opts = {
					lsp = {
						run = {
							prefix = " ",
							group = "Running",
						},
					},
				},
			},
		},
	},
	{
		"rcarriga/nvim-dap-ui",
		modname = "dapui",
		events = { "nvim-dap" },
		setup = function(opts)
			local dap = require("dap")
			local dapui = require("dapui")
			dapui.setup()

			dap.listeners.before.attach.dapui_config = function()
				dapui.open()
			end
			dap.listeners.before.launch.dapui_config = function()
				dapui.open()
			end
			dap.listeners.before.event_terminated.dapui_config = function()
				dapui.close()
			end
			dap.listeners.before.event_exited.dapui_config = function()
				dapui.close()
			end
		end,
		dependencies = {
			"nvim-dap",
			"nvim-neotest/nvim-nio",
			{
				"ui.status",
				opts = {
					win = {
						always_inactive = {
							"dapui_watches",
							"dapui_stacks",
							"dapui_breakpoints",
							"dapui_scopes",
							"dapui_console",
							"dap-repl",
						},
					},
					column = {
						ft_ignore = {
							"dapui_watches",
							"dapui_stacks",
							"dapui_breakpoints",
							"dapui_scopes",
							"dapui_console",
							"dap-repl",
						},
					},
					line = {
						always_inactive = {
							"dapui_watches",
							"dapui_stacks",
							"dapui_breakpoints",
							"dapui_scopes",
							"dapui_console",
							"dap-repl",
						},
					},
				},
			},
		},
	},
	{
		"mason-org/mason-lspconfig.nvim",
		dependencies = { "mason", "nvim-lspconfig" },
		events = { "BufReadPre", "BufNewFile" },
	},
	{
		"brenoprata10/nvim-highlight-colors",
		events = { "BufReadPre", "BufNewFile" },
		opts = {
			render = "background",
		},
	},
}

M.dependencies = {
	"nvim-treesitter/nvim-treesitter",
	"hrsh7th/cmp-nvim-lsp",
	{ "neovim/nvim-lspconfig", setup = false },
	{ "kylechui/nvim-surround" },
	{
		"keybinds",
		opts = {
			lsp = {
				lazy = true,
				prefix = ",",
				group = "LSP Actions",
				definition = { def = vim.lsp.buf.definition },
				implementation = { def = vim.lsp.buf.implementation },
				references = { def = vim.lsp.buf.references },
				action = { def = vim.lsp.buf.code_action },
				type_definition = { desc = "type definition", def = vim.lsp.buf.type_definition },
				rename = { def = vim.lsp.buf.rename },
				next_diagnostic = {
					def = function()
						vim.diagnostic.jump({ count = 1, float = true })
					end,
				},
				prev_diagnostic = {
					def = function()
						vim.diagnostic.jump({ count = -1, float = true })
					end,
				},
				hover = { def = require("cryolite.lsp.diaghover").hover },
				glance = {
					group = "Glance",
					prefix = "g",
					definition = { def = "<CMD>Glance definitions<CR>" },
					implementation = { def = "<CMD>Glance implementations<CR>" },
					references = { def = "<CMD>Glance references<CR>" },
					type_definition = { desc = "type definition", def = "<CMD>Glance type_definitions<CR>" },
				},
			},
		},
	},
	"onsails/lspkind.nvim",
	{
		"folke/lazydev.nvim",
		opts = {
			library = {
				-- See the configuration section for more details
				-- Load luvit types when the `vim.uv` word is found
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				"nvim-dap-ui",
			},
		},
		integrations = { cmp = true },
	},
}

function M.cwd()
	local clients = vim.lsp.get_clients({
		bufnr = vim.api.nvim_get_current_buf(),
	})

	if #clients == 0 then
		return
	end

	local client = clients[1]
	return client.root_dir or nil
end

function M.setup(opts)
	require("cryolite.lsp.diaghover").setup()
	require("nvim-treesitter").install({ "vim", "vimdoc", "lua" })
	-- local capabilities = require("cmp_nvim_lsp").default_capabilities()
	-- vim.lsp.config("*", {
	-- 	capabilities = capabilities,
	-- })

	vim.lsp.config("lua_ls", {
		settings = {
			Lua = {
				runtime = {
					version = "LuaJIT",
				},
				semantic = {
					keyword = true,
				},
			},
		},
	})

	vim.lsp.config("basedpyright", {
		settings = {
			basedpyright = {
				analysis = {
					typeCheckingMode = "standard",
				},
			},
		},
	})

	vim.lsp.config("clangd", {
		cmd = {
			"clangd",
			"--background-index",
			-- "--log=verbose",
			"--query-driver=**/*-elf-gcc.exe,**/*-elf-g++.exe",
		},
	})

	-- 			"--query-driver=/c/Users/i_zabrodin23/.espressif/tools/**/bin/*-elf-gcc.exe,/c/Users/i_zabrodin23/.espressif/tools/**/bin/*-elf-g++.exe",

	vim.api.nvim_create_autocmd("LspAttach", {
		callback = function(ev)
			local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
			-- vim.api.nvim_del_keymap("n", "K")
			require("cryolite.keybinds").start_keymaps("lsp", { buffer = ev.buf })
			-- if not ffcwd then
			-- 	if vim.fs.abspath(ev.file) == ff then
			-- 		local root = M.cwd()
			-- 		if root then
			-- 			vim.api.nvim_set_current_dir(root)
			-- 			ffcwd = true
			-- 		end
			-- 	end
			-- end

			vim.lsp.completion.enable(true, client.id, ev.buf) --, {convert = function (item)
			-- 	return { word = item.label, kind_hlgroup = "Special" }
			-- end, autotrigger = false})
			-- require('cryolite.lsp.autocomplete').attach(ev.buf)

			-- vim.defer_fn(warm_completion, 150)
		end,
	})

	vim.api.nvim_create_user_command("LspCwd", function(args)
		local root = M.cwd()
		if not root then
			vim.notify("no lsps attached to current buf (or no root)", vim.log.levels.WARN)
		end
		vim.api.nvim_set_current_dir(root)
	end, {})

	-- vim.api.nvim_create_autocmd("FileReadPre", {
	-- 	callback = function(args)
	-- 		vim.notify("ffing", vim.log.levels.INFO)
	-- 		ff = vim.fs.abspath(args.file)
	-- 	end,
	-- })

	-- vim.api.nvim_create_autocmd("InsertCharPre", {
	-- 	callback = vim.lsp.completion.get,
	-- })
	-- vim.on_key(function(key)
	-- 	if key == vim.api.nvim_replace_termcodes("<BS>", true, false, true) then
	-- 		vim.schedule(function()
	-- 			local line = vim.api.nvim_get_current_line()
	-- 			local col = vim.fn.col(".") - 1
	-- 			if col < 1 then return end
	-- 			if not line:sub(col, col):match("%w") then return end
	-- 			vim.lsp.completion.get()
	-- 		end)
	-- 	end
	-- end, nil)

	-- vim.api.nvim_create_autocmd("BufWritePost", {
	-- 	callback = function()
	-- 		vim.defer_fn(warm_completion, 150)
	-- 	end,
	-- })

	-- 	vim.keymap.set("i", "<C-Space>", function()
	--   vim.lsp.completion.get()
	-- end)
end

return M
