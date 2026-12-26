local M = {}

---comment
---@param name string
---@param log (table | fun (s: string): any)?
---@param format (fun (tname: string, tickname: string, elapsed: number, tick: number): any)?
function M.timer(name, log, format)
	format = format
		or function(tname, tickname, elapsed, tick)
			return ("[timer %s] %s: elapsed %.2f, tick %.2f"):format(tname, tickname, elapsed, tick)
		end
	name = name or ""
	log = log or print
	log = type(log) == "table" and function(s)
		table.insert(log, s)
	end or log

	local start = vim.uv.hrtime()
	local tick = start

	return function(tickname)
		tickname = tickname or "unknown"
		local e = vim.uv.hrtime()
		local elapsed = (e - start) / 1e6
		local tel = (e - tick) / 1e6
		tick = e
		log(format(name, tickname, elapsed, tel))
	end
end

function M.collating_timer(name, log)
	log = log or function(_) end
	local reslog = "[" .. name .. "]"

	return M.timer(name, function(s)
		log(", " .. s)
		reslog = reslog .. ", " .. s
	end, function(_, tickname, _, tick)
		return ("%s took %.2f ms"):format(tickname, tick)
	end),
		reslog
end

function M.timeit(name, fn, log)
	log = log or print
	local start = vim.uv.hrtime()
	local res = fn()
	local e = vim.uv.hrtime()
	log(("[%s] took %.2f ms"):format(name, (e - start) / 1e6))
	return res
end

return M
