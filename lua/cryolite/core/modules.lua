local M = {}

local graph = require("cryolite.util.graph").Graph
local time = require("cryolite.util.time")

M.default_modules = {
	["lsp"] = {
		enabled = true,
		path = "cryolite.lsp",
	},
	["ui"] = "cryolite.ui",
	["keybinds"] = "cryolite.keybinds",
}

M._depgraph = nil
---@type Cryolite.LoadedModule[]
M._loadedmodules = {}
M._deporder = nil
M._freemods = {}
M._names = {}
M._currentopts = {}
M._startup = {}
M._events = {
	aucmd = {},
	cmd = {},
	onloads = {},
	fts = {},
}
M._onloads = {}

M.log = {}

---checks if the path is remote (has a /)
---@param path Cryolite.Config.ModulePath | string
local function is_likely_remote(path)
	if type(path) == "table" then
		return path.remote ~= false
	end
	local _, count = path:gsub("/", "")
	return count == 1
end

local function is_remote(mod) end

local function simple_name(path)
	local rname = path:match("([^/]+)$")
	return rname:gsub("%.nvim$", "")
end

---generates the likely names used for require with a given repo name
---@param repo string repo name (without username)
local function likely_modnames(repo)
	local rname = repo:match("([^/]+)$")
	return { rname:gsub("%.nvim$", ""), rname }
end

---attempts to load the module with the given names
---@param names string[]
---@return boolean, any, string
function M.attempt_load(names)
	names = type(names) == "table" and names or { names }
	-- local t = time.timer("attempt_load_" .. names[1], M.log)
	for _, name in ipairs(names) do
		-- t("prereq")
		-- print(package.loaded[name])
		local suc, mod = pcall(require, name)
		-- t("postreq")
		if suc then
			return true, mod, name
			-- else
			-- 	vim.notify(("Failed to load '%s':\n%s"):format(name, mod), vim.log.levels.ERROR)
		end
	end
	return false, nil, ""
end

local function resolve_def(name, defs)
	while defs[name] do
		name = defs[name]
	end
	return name
end

function M.parse_mods(modules)
	local defs = {}
	local cryos = {}
	local cloads = {}
	local building = {}
	local alls = {}
	local pathopts = {}

	local name_queue = {}
	local name_queued = {}

	local function is_remote(d)
		if (pathopts[d] or {}).remote ~= nil then
			return pathopts[d].remote
		end
		return is_likely_remote(d)
	end

	-- print(vim.inspect(vim.opt.rtp:get()))
	-- print(package.path)

	local function queue_name(name)
		local d = resolve_def(name, defs)

		if not name_queued[d] then
			name_queued[d] = true
			name_queue[#name_queue + 1] = d
		end
	end

	-- print(vim.inspect(vim.api.nvim_list_runtime_paths()))

	local function collect_names(mods)
		for name, mod in pairs(mods) do
			mod = type(mod) == "table" and mod or { path = mod }
			if not (mod[1] or mod.path) then
				vim.notify("missing path for module: " .. vim.inspect(mod), vim.log.levels.ERROR)
				return
			end
			local path = mod[1] or (type(mod.path) == "string" and mod.path or mod.path[1])
			local popts = pathopts[path] or { path = path }
			if type(mod.path) == "table" then
				popts.remote = mod.path.remote
				popts.tag = mod.path.tag
			end
			queue_name(path)

			if type(name) == "string" then
				defs[name] = path
				alls[name] = path
				cloads[name] = type(cloads[name]) == "table" and cloads[name] or nil
			end
			-- cloads[path] = nil
			if simple_name(path) ~= path then
				defs[simple_name(path)] = path
			end

			-- if mod.modname then
			-- 	defs[mod.modname] = path
			-- end

			alls[path] = path

			cryos[path] = cryos[path] or { cryo = mod.cryo, modnames = mod.modname }

			collect_names(mod.dependencies or {})
			collect_names(mod.dependors or {})
			collect_names(mod.submodules or {})
		end
	end

	local cpr = {}
	local function collect_cryo(name)
		local d = resolve_def(name, defs)
		-- local t = time.timer("collect_cryo_" .. d, M.log)
		if cpr[d] then
			return
		end
		cpr[d] = true

		local c = cryos[d] or {}
		local modnames = c.modnames or d

		if c.cryo ~= true and is_remote(d) or c.cryo == false then
			return
		end

		-- t("precheck")
		if is_remote(d) then
			modnames = c.modnames or likely_modnames(d)
			vim.pack.add({ {
				src = [[https://github.com/]] .. d,
			} }, { load = false })
		end
		-- t("remote")

		local suc, mod, n = M.attempt_load(modnames)
		-- vim.print(d, n, suc, modnames)
		if suc == false then
			cloads[d] = false
			return
		end
		cloads[d] = { n, mod }
		-- t("attempt_load")

		if mod.name then
			defs[mod.name] = d
		end
		-- defs[n] = d

		collect_names(mod.dependencies or {})
		collect_names(mod.dependors or {})
		collect_names(mod.submodules or {})
		-- t("collect")
	end

	local function collect_all_cryos()
		local i = 1

		-- local t = time.timer("cryo collect", M.log)

		while i <= #name_queue do
			local name = name_queue[i]
			i = i + 1

			collect_cryo(name)
			-- t(name)
		end
		-- repeat
		-- 	local prev = vim.tbl_count(cpr)
		-- 	for _, n in pairs(alls) do
		-- 		collect_cryo(n)
		-- 	end
		-- until prev == vim.tbl_count(cpr)
	end

	local function register(mods, ans)
		for name, mod in pairs(mods) do
			mod = type(mod) == "table" and mod or { path = mod }
			local path = mod[1] or (type(mod.path) == "string" and mod.path or mod.path[1])

			local p = resolve_def(path, defs)

			local n = type(name) == "string" and name or simple_name(p)

			if not building[p] then
				building[p] = {
					name = n,
					_rnc = type(name) == "string",
					_ans = ans or false,
					_rdeps = {},
					_rdors = {},
					_rsubs = {},
					cryo = mod.cryo,
					modnames = cloads[p] and cloads[p][1] or mod.modname,
					setup = mod.setup,
					events = {},
					lazy = mod.lazy,
					priority = 0,
					path = p,
					pathopts = pathopts[p],
					refs = {},
					opts = {},
					forgive = mod.forgive,
					enabled = true,
				}
			end
			local b = building[p]
			if type(name) == "string" and b._rnc == false then
				b.name = name
				b._rnc = true
			end

			if mod.enabled == false then
				b.enabled = false
			end
			if mod.forgive ~= true then
				b.forgive = false
			end
			if (mod.priority or 0) > b.priority then
				b.priority = mod.priority
			end

			if ((cloads[p] or {})[2] or {}).confmerge then
				b.opts = cloads[p][2].confmerge(b.opts, mod.opts or {})
			else
				b.opts = vim.tbl_deep_extend("force", b.opts, mod.opts or {})
			end

			b.refs[n] = true
			b.refs[p] = true
			b.refs[simple_name(p)] = true
			b.refs[path] = true

			b.setup = b.setup or mod.setup

			if ans ~= true then
				b._ans = false
			end
			b.lazy = b.lazy ~= nil and b.lazy or mod.lazy

			vim.list_extend(b._rdeps, mod.dependencies or {})
			vim.list_extend(b._rdors, mod.dependors or {})
			vim.list_extend(b._rsubs, mod.submodules or {})
			vim.list_extend(b.events, mod.events or {})

			register(mod.dependencies or {}, true)
			register(mod.dependors or {}, true)
			register(mod.submodules or {}, true)
		end
	end

	local function register_cryo(mods, ans)
		for p, m in pairs(mods) do
			if m == false then
				goto continue
			end
			local mod = m[2]
			mod = type(mod) == "table" and mod or { path = mod }
			-- p = resolve_def(p)
			-- local path = mod[1] or (type(mod.path) == "string" and mod.path or mod.path[1])
			--
			-- local p = resolve_def(path)

			if not building[p] then
				building[p] = {
					name = mod.name or simple_name(p),
					_rnc = false,
					_ans = ans or false,
					_rdeps = {},
					_rdors = {},
					_rsubs = {},
					cryo = mod.cryo,
					modnames = m[1] or p,
					events = {},
					lazy = mod.lazy,
					priority = 0,
					path = p,
					refs = {},
					opts = {},
					enabled = true,
				}
			end
			local b = building[p]

			if ans ~= true then
				b._ans = false
			end
			b.lazy = b.lazy ~= nil and b.lazy or mod.lazy

			if mod.confmerge then
				b.opts = mod.confmerge(b.opts, mod.default_opts or {})
			else
				b.opts = vim.tbl_deep_extend("force", b.opts, mod.default_opts or {})
			end

			b.refs[p] = true
			b.refs[simple_name(p)] = true

			vim.list_extend(b._rdeps, mod.dependencies or {})
			vim.list_extend(b._rdors, mod.dependors or {})
			vim.list_extend(b._rsubs, mod.submodules or {})
			vim.list_extend(b.events, mod.events or {})

			register(mod.dependencies or {}, true)
			register(mod.dependors or {}, true)
			register(mod.submodules or {}, true)
			::continue::
		end
	end

	local function resolve_list(mods)
		return vim.tbl_map(function(d)
			local dmod = type(d) == "table" and d or { path = d }
			local dpath = dmod[1] or (type(dmod.path) == "string" and dmod.path or dmod.path[1])
			return resolve_def(dpath, defs)
		end, mods)
	end

	local remotes = {}

	local function resolve_all()
		for p, b in pairs(building) do
			if cloads[p] == false and b.forgive ~= true then
				vim.notify(
					"Could not load cryomodule at "
						.. p
						.. ". If this can be ignored, set the `forgive` property for all references of it.",
					vim.log.levels.ERROR
				)
			else
				if is_remote(p) then
					table.insert(remotes, p)
				end
				if b.modnames == nil then
					b.modnames = likely_modnames(p)
				end

				b.dependencies = resolve_list(b._rdeps)
				b.dependors = resolve_list(b._rdors)
				b.submodules = resolve_list(b._rsubs)
				b._rdeps = nil
				b._rdors = nil
				b._rsubs = nil
				b._rnc = nil
				if b._ans then
					b.lazy = b.lazy ~= nil and b.lazy or true
				end
				if next(b.events) ~= nil then
					b.lazy = true
				end
				b.confmerge = (
					((cloads[p] or {})[2] or {}).confmerge
					or function(a, c)
						return vim.tbl_deep_extend("force", a, c)
					end
				)
				b.lazy = (b.lazy ~= nil) and b.lazy or false
				b.loaded = false
			end
		end
	end

	-- local t = time.timer("parser")
	collect_names(modules)
	-- t("collect_names")
	collect_all_cryos()
	-- t("collect_all_cryos")
	register(modules)
	-- t("register")
	register_cryo(cloads, true)
	-- t("register_cryo")
	resolve_all()
	-- t("resolve_all")

	return building, remotes, defs
end

---load all modules without starting them
---@param modules table<string, Cryolite.Config.Module>
function M.load(modules)
	local lstart = vim.uv.hrtime()
	-- M.parse_mods(modules)
	if M._depgraph == nil then
		M._depgraph = graph:new()
	end

	local pstart = vim.uv.hrtime()
	local mods, remotes, names = M.parse_mods(modules)
	local pend = vim.uv.hrtime()
	-- table.insert(M.log, ("parsed config in %.2f ms"):format((pend - pstart) / 1e6))
	local dstart = vim.uv.hrtime()
	for _, m in pairs(mods) do
		M._depgraph:add_node(m.path, m.dependencies, m.dependors, m.priority)
	end

	M._depgraph:prebuild()
	local dend = vim.uv.hrtime()

	M._loadedmodules = mods
	M._remote_ops = remotes
	M._names = names

	local lend = vim.uv.hrtime()
	table.insert(
		M.log,
		("cryolite loaded in %.2f ms (%.2f ms to parse, %.2f ms to graph)"):format(
			(lend - lstart) / 1e6,
			(pend - pstart) / 1e6,
			(dend - dstart) / 1e6
		)
	)
end

function M.load_module(m, opts)
	if m.enabled ~= true then
		return 0, "not enabled"
	end
	if m.loaded == true then
		return 0, "already loaded"
	end

	local start = vim.uv.hrtime()

	if is_likely_remote(m.path) then
		local rname = m.path:match("([^/]+)$")
		vim.cmd("packadd " .. rname)
	end

	-- table.insert(M.log, "loading mod " .. m.name)

	m.loaded = true
	opts = m.confmerge(m.opts, opts or {})

	local function log_time()
		local endtime = vim.uv.hrtime()
		table.insert(M.log, ("loaded mod %s in %.2f ms"):format(m.name, (endtime - start) / 1e6))
	end

	if m.setup ~= nil then
		if m.setup == false then
			log_time()
			return 1
		end
		m.setup(opts)
		log_time()
		return 1
	else
		local suc, mod = M.attempt_load(m.modnames)
		if suc then
			if type(mod.setup) ~= "function" then
				goto fail
			end
			mod.setup(opts)
			log_time()
			return 1
		end
	end

	::fail::
	if m._ans == true then
		table.insert(M.log, "load failed for " .. m.name .. " but allowed by auto no start")
		return 1
	else
		vim.notify("failed to load module " .. m.name, vim.log.levels.WARN)
		return 0
	end
end

---start the following module paths
---@param mods string[]
---@return table log, integer count
function M.start_modules(mods)
	local realmods = {}

	for _, m in ipairs(mods) do
		table.insert(realmods, resolve_def(m, M._names))
	end

	local order = M._depgraph:filter(realmods)

	local l = {}

	for _, v in ipairs(order) do
		local m = M._loadedmodules[v]
		local r, d = M.load_module(m, M._currentopts[m.name])

		if d then
			table.insert(l, m.name .. ": " .. d)
		end

		if r == 1 and M._onloads[v] ~= nil then
			M._onloads[v]()
		end
	end

	return l, #order
end

function M.register_event(event, mods)
	vim.api.nvim_create_autocmd(event, {
		callback = function(_)
			M.start_modules(mods)
		end,
	})
end

function M.check(mod)
	return M._loadedmodules[resolve_def(mod, M._names)].loaded
end

function M.setup_command()
	local commands = {}

	commands["log"] = function(args)
		print("Log is as follows: ")
		for _, l in ipairs(M.log) do
			print("  " .. l)
		end
	end

	commands["load"] = function(args)
		local mods = {}

		for i = 2, #args.fargs do
			local resolved = resolve_def(args.fargs[i], M._names)
			if M._loadedmodules[resolved] == nil then
				vim.notify("unknown module " .. args.fargs[i], vim.log.levels.WARN)
			else
				table.insert(mods, resolved)
			end
		end

		local res = M.start_modules(mods)
		for _, l in ipairs(res) do
			print(l)
		end
	end

	commands["debug"] = function(args)
		print(vim.inspect(M._loadedmodules))
		print(vim.inspect(M._startup))
		print(vim.inspect(M._events))
		print(vim.inspect(M._names))
	end

	commands["emit"] = function(args)
		local mods = {}

		for i = 2, #args.fargs do
			vim.list_extend(mods, M._events[args.fargs[i]] or {})
		end

		local _, c = M.start_modules(mods)
		vim.notify("loaded " .. tostring(c) .. " module" .. (c == 1 and "" or "s") .. " from emit", vim.log.levels.INFO)
	end

	local mainfunc = function(args)
		print("hello from mainfunc")
	end

	local commandcomps = {
		load = vim.tbl_map(function(v)
			return v.name
		end, M._loadedmodules),

		emit = vim.tbl_keys(M._events),
	}

	vim.api.nvim_create_user_command("Cryo", function(args)
		if #args.fargs == 0 or commands[args.fargs[1]] == nil then
			mainfunc(args)
			return
		end
		local first = args.fargs[1]
		commands[first](args)
	end, {
		nargs = "*",
		complete = function(arglead, cmdline, cursorpos)
			local fargs = vim.split(cmdline, "%s+", { trimempty = true })
			if #fargs <= 1 or (#fargs == 2 and arglead ~= "") then
				return vim.tbl_filter(function(k)
					return vim.startswith(k, arglead)
				end, vim.tbl_keys(commands))
			else
				local sub = fargs[2]
				local completions = commandcomps[sub] or {}
				completions = type(completions) == "table" and completions or completions(fargs)
				return vim.tbl_filter(function(v)
					return vim.startswith(v, arglead)
				end, completions)
			end
		end,
	})
end

function M.group_events(mods, names)
	local startup = {}
	local aucmd = {}
	local cmd = {}
	local onloads = {}
	local fts = {}

	for k, v in pairs(mods) do
		if v.lazy == false then
			table.insert(startup, k)
		elseif next(v.events) ~= nil then
			for _, e in ipairs(v.events) do
				local etype = "cmd"
				local evdesc = e
				if type(e) == "string" then
					if vim.fn.exists("##" .. e) == 1 then
						etype = "aucmd"
					elseif names[e] ~= nil then
						etype = "onload"
					else
						etype = "cmd"
					end
				else
					etype = e[1]
					evdesc = e[2]
				end

				if etype == "aucmd" then
					if aucmd[evdesc] then
						table.insert(aucmd[evdesc], k)
					else
						aucmd[evdesc] = { k }
					end
				elseif etype == "onload" then
					local n = resolve_def(evdesc, names)
					if onloads[n] then
						table.insert(onloads[n], k)
					else
						onloads[n] = { k }
					end
				elseif etype == "cmd" then
					if cmd[evdesc] then
						table.insert(cmd[evdesc], k)
					else
						cmd[evdesc] = { k }
					end
				elseif etype == "ft" then
					if fts[evdesc] then
						table.insert(fts[evdesc], k)
					else
						fts[evdesc] = { k }
					end
				else
					vim.notify(
						"unknown event type " .. etype .. " for module " .. k .. ". skipping...",
						vim.log.levels.WARN
					)
				end
			end
		end
	end

	return startup, aucmd, cmd, onloads, fts
end

function M.register_events(aucmd, cmd, onload, fts)
	M._augroup = vim.api.nvim_create_augroup("cryoload", { clear = false })

	local function register_aucmd(ev, mods)
		vim.api.nvim_create_autocmd(ev, {
			group = M._augroup,
			callback = function(_)
				M.start_modules(mods)
			end,
			once = true,
		})
	end

	local function register_cmd(ev, mods)
		vim.api.nvim_create_user_command(ev, function(args)
			local rescmd = {
				cmd = ev,
				bang = args.bang or nil,
				mods = args.smods,
				args = args.fargs,
				count = args.count >= 0 and args.range == 0 and args.count or nil,
			}

			if args.range == 1 then
				rescmd.range = { args.line1 }
			elseif args.range == 2 then
				rescmd.range = { args.line1, args.line2 }
			end

			M.start_modules(mods)

			local info = vim.api.nvim_get_commands({})[ev] or vim.api.nvim_buf_get_commands(0, {})[ev]
			if not info then
				vim.schedule(function()
					vim.notify(
						"user command " .. ev .. " not found after loading " .. vim.inspect(vim.tbl_keys(mods)),
						vim.log.levels.ERROR
					)
				end)

				return
			end

			rescmd.nargs = info.nargs
			if args.args and args.args ~= "" and info.nargs and info.nargs:find("[1?]") then
				rescmd.args = { args.args }
			end
			vim.cmd(rescmd)
		end, {
			bang = true,
			range = true,
			nargs = "*",
			complete = function(_, line)
				vim.api.nvim_del_user_command(ev)
				M.start_modules(mods)
				return vim.fn.getcompletion(line, "cmdline")
			end,
		})
	end

	local function register_onload(ev, mods)
		M._onloads[ev] = function()
			M.start_modules(mods)
		end
	end

	local function register_ft(ev, mods)
		vim.api.nvim_create_autocmd("FileType", {
			pattern = ev,
			once = true,
			group = M._augroup,
			callback = function(args)
				M.start_modules(mods)
			end,
		})
	end

	for e, m in pairs(aucmd) do
		register_aucmd(e, m)
	end

	for e, m in pairs(cmd) do
		register_cmd(e, m)
	end

	for e, m in pairs(onload) do
		register_onload(e, m)
	end

	for e, m in pairs(fts) do
		register_ft(e, m)
	end
end

function M.setup(opts)
	local pstart = vim.uv.hrtime()
	M._currentopts = opts
	if #M._remote_ops > 0 then
		local packs = {}

		for _, p in ipairs(M._remote_ops) do
			local m = M._loadedmodules[p]
			table.insert(packs, { src = [[https://github.com/]] .. m.path })
		end

		vim.pack.add(packs, { load = function() end })
	end
	local pend = vim.uv.hrtime()
	--
	local evstart = vim.uv.hrtime()
	local startup, aucmd, cmd, onloads, fts = M.group_events(M._loadedmodules, M._names)

	-- for k, v in pairs(M._loadedmodules) do
	-- 	if v.lazy == false then
	-- 		table.insert(startup, k)
	-- 	elseif next(v.events) ~= nil then
	-- 		for _, e in ipairs(v.events) do
	-- 			if events[e] then
	-- 				table.insert(events[e], k)
	-- 			else
	-- 				events[e] = { k }
	-- 			end
	-- 		end
	-- 	end
	-- end

	M._startup = startup
	M._events = {
		aucmd = aucmd,
		cmd = cmd,
		onloads = onloads,
		fts = fts,
	}

	M.register_events(aucmd, cmd, onloads, fts)
	local evend = vim.uv.hrtime()

	-- for e, m in pairs(aucmd) do
	-- 	M.register_event(e, m)
	-- end

	local modstart = vim.uv.hrtime()
	M.start_modules(startup)
	local modend = vim.uv.hrtime()
	M.setup_command()

	local send = vim.uv.hrtime()

	table.insert(
		M.log,
		("cryolite setup completed in %.2f ms (%.2f ms for vim.pack, %.2f ms for events, %.2f for startup modules)"):format(
			(send - pstart) / 1e6,
			(pend - pstart) / 1e6,
			(evend - evstart) / 1e6,
			(modend - modstart) / 1e6
		)
	)
end

return M
