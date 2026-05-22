-- Drop-in replacement for vim.o.autocomplete, LSP only, with full control
local M = {}

local timer = vim.uv.new_timer()
local delay_ms = vim.o.autocompletedelay ~= 0 and vim.o.autocompletedelay or 150

local function trigger()
	print("triggering")
  -- Don't fire if pum is already visible and we didn't dismiss it,
  -- or if we're not in insert mode anymore
  if vim.fn.pumvisible() == 1 then return end
  if vim.api.nvim_get_mode().mode ~= 'i' then return end
  -- This is exactly what autocomplete does: feed <C-x><C-o> (omnifunc)
  -- state("m") guards against triggering during a macro/feedkeys replay
  -- if vim.fn.state('m') == 'm' then return end
  vim.lsp.completion.get()
end

function M.attach(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()

  local group = vim.api.nvim_create_augroup('my_lsp_autotrigger_' .. bufnr, { clear = true })

  vim.api.nvim_create_autocmd('InsertCharPre', {
    buffer = bufnr,
    callback = function()
      local char = vim.v.char
      -- Get LSP trigger characters for this buffer
      local clients = vim.lsp.get_clients({ bufnr = bufnr, method = 'textDocument/completion' })
      local trigger_chars = {}
      for _, client in ipairs(clients) do
        local cp = client.server_capabilities.completionProvider
        if cp and cp.triggerCharacters then
          for _, tc in ipairs(cp.triggerCharacters) do
            trigger_chars[tc] = true
          end
        end
	end

	print("hi")

      -- Always trigger on LSP trigger characters immediately (no delay)
      if trigger_chars[char] then
        timer:stop()
        vim.schedule(trigger)
        return
      end

      -- For regular word characters, debounce
      if char:match('%w') or char == '_' then
        timer:stop()
        timer:start(delay_ms, 0, vim.schedule_wrap(trigger))
      else
        -- Non-word, non-trigger char (space, punctuation etc): cancel
        timer:stop()
      end
    end,
  })

  -- Cancel pending trigger on mode leave or manual <C-e> dismiss
  vim.api.nvim_create_autocmd({ 'InsertLeave', 'CursorMovedI' }, {
    buffer = bufnr,
    callback = function()
      timer:stop()
    end,
  })
end

function M.detach(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  timer:stop()
  vim.api.nvim_del_augroup_by_name('my_lsp_autotrigger_' .. bufnr)
end

return M
