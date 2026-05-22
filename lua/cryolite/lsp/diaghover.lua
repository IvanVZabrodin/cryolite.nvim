local M = {}

local floating_highlight_map = {
  [vim.diagnostic.severity.ERROR] = 'DiagnosticFloatingError',
  [vim.diagnostic.severity.WARN] = 'DiagnosticFloatingWarn',
  [vim.diagnostic.severity.INFO] = 'DiagnosticFloatingInfo',
  [vim.diagnostic.severity.HINT] = 'DiagnosticFloatingHint',
}

local floating_dim_map = {}

local ns = vim.api.nvim_create_namespace('hover_diagnostics')

local function dim(color, factor)
  local r = bit.rshift(color, 16) % 0x100
  local g = bit.rshift(color, 8)  % 0x100
  local b = color % 0x100

  r = math.floor(r * (1 - factor))
  g = math.floor(g * (1 - factor))
  b = math.floor(b * (1 - factor))

  return bit.bor(
    bit.lshift(r, 16),
    bit.lshift(g, 8),
    b
  )
end

function M.setup()
	for i, p in pairs(floating_highlight_map) do
		local hl = vim.api.nvim_get_hl(0, { name = p })
		vim.api.nvim_set_hl(0, p .. "DimOpposite", {
			bg = dim(hl.fg, 0.6),
			altfont = true,
		})
		floating_dim_map[i] = p .. "DimOpposite"
	end
end



function M.hover()
    local first_client = vim.lsp.get_clients({ bufnr = 0 })[1]
    local offset_encoding = first_client and first_client.offset_encoding or 'utf-16'
    local params = vim.lsp.util.make_position_params(nil, offset_encoding)
    local ___ = "\n----------------------------------------------------------------\n"
    local requestBuf = vim.api.nvim_get_current_buf()
    vim.lsp.buf_request_all(requestBuf, "textDocument/hover", params, function(responses)
        local value = ""

        for idx, response in pairs(responses) do
            local result = response.result
            local currBuf = vim.api.nvim_get_current_buf()
            if requestBuf ~= currBuf then return end

            if result and result.contents and result.contents.value then
                if value ~= "" then value = value .. ___ end
                -- if show_titles then value = value .. "\n*" .. lspName .. "*\n" end
                value = value .. result.contents.value
            end
        end

        -- if config.include_diagnostics then
            local _, row = unpack(vim.fn.getpos("."))
            local lineDiag = vim.diagnostic.get(0, { lnum = row - 1 })
			if #lineDiag ~= 0 and value ~= "" then value = value .. ___ end
			local diagstr = ""
			local clc = 0
			local diaglines = {}
            for _, d in pairs(lineDiag) do
                if d.message then
					--if value ~= "" then value = value .. ___ end
					-- print(d.message)
					local _, lc = d.message:gsub("\n", "")
                    diagstr = diagstr .. string.format(" ■ %s", d.message) .. "\n"
					table.insert(diaglines, {clc, d.severity})
					clc = clc + lc + 1
                end
            end
        -- end

        value = value:gsub("\r", "")
		diagstr = diagstr:gsub("\r", "")

        if value ~= "" or diagstr ~= "" then
            local contents = vim.split(value .. diagstr, "\n", {})
            local buf, win = vim.lsp.util.open_floating_preview(contents, "markdown", {focusable = true,
        focus_id = "textDocument/hover", border = "rounded"})
			local valuestuff = vim.split(value, "\n", {})
			local width = vim.lsp.util._make_floating_popup_size(valuestuff, {})
			local normalized = vim.lsp.util._normalize_markdown(valuestuff, { width = width })
			for _, i in ipairs(diaglines) do
				vim.api.nvim_buf_set_extmark(buf, ns, #normalized + i[1], 0, { end_col = 2, hl_group = floating_highlight_map[i[2]] })
				vim.api.nvim_buf_set_extmark(buf, ns, #normalized + i[1], 0, { line_hl_group = floating_dim_map[i[2]], hl_mode = "combine" })
			end
        end
    end)
end

return M
