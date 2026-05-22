local M = {}

-- Hopefully the idea of references will be applicable in multiple places, also maybe make it more complete

local function scaleadd(a, b)
	b = type(b) == "number" and { abs = b } or b
	return M.Scale { rel = (a.rel or 0) + (b.rel or 0), abs = (a.abs or 0) + (b.abs or 0), ref = a.ref or b.ref }
end

local function scalesub(a, b)
	return M.Scale { rel = (a.rel or 0) - (b.rel or 0), abs = (a.abs or 0) - (b.abs or 0), ref = a.ref or b.ref }
end


local function scaleapply(a, b)
	if b < 0 then
		return M.Scale { rel = b * (a.rel or 0), abs = b * (a.abs or 0), ref = a.ref }
	end
	return (a.rel or 0) * b + (a.abs or 0)
end

local scalemt = { __add = scaleadd, __mul = scaleapply, __sub = scalesub }

function M.Scale(opts)
	local r = { rel = opts.rel or 0, abs = opts.abs or 0, ref = opts.ref or nil }
	setmetatable(r, scalemt)
	return r
end

function M.frac(v)
	return M.Scale { rel = v }
end

function M.abs(v)
	return M.Scale { abs = v }
end

function M.ref(v)
	return M.Scale { ref = v }
end

return M
