local M = {}

local graph = require("cryolite.util.graph").Graph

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
M._events = {}

M.log = {}

---checks if the path is remote (has a /)
---@param path Cryolite.Config.ModulePath | string
local function is_remote(path)
	if type(path) == "table" then
		return path.remote ~= false
	end
	return path:find("/") ~= nil
end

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
	for _, name in ipairs(names) do
		local suc, mod = pcall(require, name)
		if suc then
			return true, mod, name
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

	local function collect_names(mods)
		for name, mod in pairs(mods) do
			mod = type(mod) == "table" and mod or { path = mod }
			if not (mod[1] or mod.path) then
				vim.notify("missing path for module: " .. vim.inspect(mod), vim.log.levels.ERROR)
				return
			end
			local path = mod[1] or (type(mod.path) == "string" and mod.path or mod.path[1])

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
		if cpr[d] then
			return
		end
		cpr[d] = true

		local c = cryos[d] or {}
		local modnames = c.modnames or d

		if c.cryo ~= true and is_remote(d) then
			return
		end

		if is_remote(d) then
			modnames = c.modnames or likely_modnames(d)
			vim.pack.add({ {
				src = [[https://github.com/]] .. d,
			} }, { load = false })
		end

		local suc, mod, n = M.attempt_load(modnames)
		if suc == false then
			cloads[d] = false
			return
		end
		cloads[d] = { n, mod }

		if mod.name then
			defs[mod.name] = d
		end
		-- defs[n] = d

		collect_names(mod.dependencies or {})
		collect_names(mod.dependors or {})
		collect_names(mod.submodules or {})
	end

	local function collect_all_cryos()
		repeat
			local prev = vim.tbl_count(cpr)
			for _, n in pairs(alls) do
				collect_cryo(n)
			end
		until prev == vim.tbl_count(cpr)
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
					b.modnames = b.modnames or likely_modnames(p)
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
				b.lazy = (b.lazy ~= nil) or false
				b.loaded = false
			end
		end
	end

	collect_names(modules)
	collect_all_cryos()
	register(modules)
	register_cryo(cloads, true)
	resolve_all()

	return building, remotes, defs
end

---load all modules without starting them
---@param modules table<string, Cryolite.Config.Module>
function M.load(modules)
	-- M.parse_mods(modules)
	if M._depgraph == nil then
		M._depgraph = graph:new()
	end

	local mods, remotes, names = M.parse_mods(modules)
	for _, m in pairs(mods) do
		M._depgraph:add_node(m.path, m.dependencies, m.dependors, m.priority)
	end

	M._depgraph:prebuild()

	M._loadedmodules = mods
	M._remote_ops = remotes
	M._names = names
end

function M.load_module(m, opts)
	if m.enabled ~= true then
		return "not enabled"
	end
	if m.loaded == true then
		return "already loaded"
	end

	if is_remote(m.path) then
		local rname = m.path:match("([^/]+)$")
		vim.cmd("packadd " .. rname)
	end

	table.insert(M.log, "loading mod " .. m.name)

	m.loaded = true
	opts = m.confmerge(m.opts, opts or {})

	if m.setup ~= nil then
		if m.setup == false then
			return
		end
		m.setup(opts)
		return
	end

	local suc, mod = M.attempt_load(m.modnames)
	if suc then
		if type(mod.setup) ~= "function" then
			goto fail
		end
		mod.setup(opts)
		return
	end

	::fail::
	if m._ans == true then
		table.insert(M.log, "load failed for " .. m.name .. " but allowed by auto no start")
	else
		vim.notify("failed to load module " .. m.name, vim.log.levels.WARN)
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
		local d = M.load_module(m, M._currentopts[m.name])

		if d then
			table.insert(l, m.name .. ": " .. d)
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
			if M._names[args.fargs[i]] == nil then
				vim.notify("unknown module " .. args.fargs[i], vim.log.levels.WARN)
			else
				table.insert(mods, M._names[args.fargs[i]])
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

function M.setup(opts)
	M._currentopts = opts
	if #M._remote_ops > 0 then
		local packs = {}

		for _, p in ipairs(M._remote_ops) do
			local m = M._loadedmodules[p]
			table.insert(packs, { src = [[https://github.com/]] .. m.path })
		end

		vim.pack.add(packs, { load = function() end })
	end

	local startup = {}
	local events = {}

	for k, v in pairs(M._loadedmodules) do
		if v.lazy == false then
			table.insert(startup, k)
		elseif next(v.events) ~= nil then
			for _, e in ipairs(v.events) do
				if events[e] then
					table.insert(events[e], k)
				else
					events[e] = { k }
				end
			end
		end
	end

	M._startup = startup
	M._events = events

	for e, m in pairs(events) do
		M.register_event(e, m)
	end

	M.start_modules(startup)
	M.setup_command()
end

return M
