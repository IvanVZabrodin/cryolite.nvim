local M = {}

---@class Graph
local Graph = {}
Graph.__index = Graph
Graph.nodes = {}

---@return Graph
function Graph:new()
	local o = {
		nodes = {}
	}

	setmetatable(o, self)
	return o
end

local function sorted_keys(t, priority_fn)
    local keys = {}
    for k in pairs(t) do table.insert(keys, k) end
    table.sort(keys, function(a, b)
        return (priority_fn(a) or 0) > (priority_fn(b) or 0)
    end)
    return keys
end

function Graph:add_node(name, deps, dors, priority)
	self:ensure_node(name)
	self.nodes[name].priority = priority or 0
	for _, d in ipairs(deps or {}) do
		self:add_dependency(name, d)
	end

	for _, d in ipairs(dors or {}) do
		self:add_dependor(name, d)
	end
end

function Graph:ensure_node(name)
	if self.nodes[name] == nil then self.nodes[name] = { deps = {}, dors = {}, priority = 0 } end
end

function Graph:add_dependency(name, dependency)
    self:ensure_node(name)
    self:ensure_node(dependency)
    self.nodes[name].deps[dependency] = true
    self.nodes[dependency].dors[name] = true
end

function Graph:add_dependor(name, dependor)
    self:ensure_node(name)
    self:ensure_node(dependor)
    self.nodes[dependor].deps[name] = true
    self.nodes[name].dors[dependor] = true
end

function Graph:propogate_priorities()
	local function prop(node)
		for i, _ in pairs(node.deps) do
			if self.nodes[i].priority < node.priority then
				self.nodes[i].priority = node.priority
				prop(self.nodes[i])
			end
		end
	end

	for _, n in pairs(self.nodes) do
		if next(n.dors) == nil then
			prop(n)
		end
	end
end

function Graph:prebuild()
	self:propogate_priorities()
	self._cached = self:sort()
end

function Graph:sort()
	local function pop_highest(queue)
		local best, best_i = nil, nil
		for i, n in ipairs(queue) do
			if best == nil or (self.nodes[n].priority or 0) > (self.nodes[best].priority or 0) then
				best, best_i = n, i
			end
		end
		table.remove(queue, best_i)
		return best
	end

	local indegree = {}
	local q = {}

	for n, k in pairs(self.nodes) do
		indegree[n] = vim.tbl_count(k.deps)
		if indegree[n] == 0 then
			table.insert(q, n)
		end
	end

	table.sort(q, function (a, b)
		return (self.nodes[a].priority or 0) > (self.nodes[b].priority or 0)
	end)

	local result = {}
	while #q > 0 do
		local node = pop_highest(q)
		table.insert(result, node)

		for dor in pairs(self.nodes[node].dors) do
			indegree[dor] = indegree[dor] - 1
			if indegree[dor] == 0 then
				table.insert(q, dor)
			end
		end
	end

	return result
end

function Graph:filter(nodes, down)
	down = down ~= nil and down or false
	if self._cached == nil then self:prebuild() end
	if nodes == true then return self._cached end

    local filter = {}
    local visited = {}

    local function climb(node)
        if visited[node] then return end
        visited[node] = true
        filter[node] = true
        for dep in pairs(self.nodes[node][down and "dors" or "deps"]) do
            climb(dep)
        end
    end

    for _, k in ipairs(nodes) do
        climb(k)
    end

	local res = {}
	for _, i in ipairs(self._cached) do
		if filter[i] then table.insert(res, i) end
	end

    return res
end

M.Graph = Graph

return M
