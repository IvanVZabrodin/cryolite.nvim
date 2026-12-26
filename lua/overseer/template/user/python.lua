require("overseer")

---@type overseer.TemplateDefinition
return {
	name = "python run",
	builder = function()
		local file = vim.fn.expand("%:p")
		---@type overseer.TaskDefinition
		return {
			cmd = { "python", file },
			components = {
				{ "open_output", direction = "dock", focus = true },
				"default",
			},
		}
	end,
	condition = {
		filetype = { "python" },
	},
}
