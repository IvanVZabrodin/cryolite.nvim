local M = {}

local scale = require("cryolite.core.ui.scale")
local Window = require("cryolite.core.ui.window")
local Element = require("cryolite.core.ui.element").Element
local Container = require("cryolite.core.ui.container").Container
local Buffer = require("cryolite.core.ui.buffer").Buffer

local Flex = require("cryolite.core.ui.flex").Flex

function M.open()
	local w = Window.FloatWin:new({
		size = {
			x = scale.frac(0.7),
			y = scale.frac(0.7)
		},
		centre = {
			x = scale.frac(0.5),
			y = scale.frac(0.5)
		},
		windows = {
			["main"] = {
				size = {
					x = scale.frac(0.6) - scale.abs(2),
					y = scale.frac(0.8)
				},
				anchor = {
					x0 = scale.frac(0),
					y0 = scale.frac(0),
				},
				margins = {
					bottom = scale.abs(1)
				}
			},
			["list"] = {
				size = {
					-- y = scale.frac(1.0)
				},
				anchor = {
					x0 = scale.ref("main.right") + scale.abs(2),
					y0 = scale.frac(0),
					x1 = scale.frac(1.0),
					y1 = scale.ref("main.bottom") - scale.abs(1)
				}
			},
			["search"] = {
				size = {
					-- x = scale.frac(0.6) - scale.abs(1),
					-- y = scale.frac(0.2)
				},
				anchor = {
					x0 = scale.frac(0),
					y0 = scale.ref("main.bottom"),
					x1 = scale.ref("main.right"),
					y1 = scale.frac(1)
				},
			},
			["test"] = {
				anchor = {
					x0 = scale.ref("main.right") + scale.abs(2),
					y0 = scale.ref("main.bottom"),
					x1 = scale.frac(1.0),
					y1 = scale.frac(1.0)
				}
			}
		},
		buffers = {
			"main",
			"list",
			"search",
			"test"
		},
		auto_reload = true
	})
	w:open()

	-- local sdb = Element:new { text = { "sizedebug" } }
	--
	-- local k = Container:new {
	-- 	layout = {
	-- 		["he"] = {
	-- 			anchor = {
	-- 				x0 = scale.frac(0),
	-- 				y0 = scale.frac(0),
	-- 				x1 = scale.frac(1),
	-- 				y1 = scale.abs(1)
	-- 			}
	-- 		},
	-- 		["sdb"] = {
	-- 			anchor = {
	-- 				x0 = scale.frac(0),
	-- 				y0 = scale.frac(1) - scale.abs(1),
	-- 				x1 = scale.frac(1.0),
	-- 				y1 = scale.frac(1)
	-- 			}
	-- 		}
	-- 	},
	-- 	sizedebug = sdb
	-- }
	--
	local e = Element:new { text = { "jid" } }

	local fle = Flex:new {
		elements = { e }
	}

	local buf = Buffer:new { id = w.buffers["main"] }
	buf:blit({ x = 2, y = 3 }, { "yoyoyo" })
	--
	-- k.elements["he"] = fle
	-- k.elements["sdb"] = sdb
	--
	-- k:full_update(w.bufsizes["main"], w.buffers["main"])

	local c = 2
	local y = 0
	local a = 0
	local b = 0
	vim.api.nvim_set_keymap("n", "a", "", {callback = function ()
		c = c + 1
		w:update_layout("main", "size.x", scale.frac(0.6) - scale.abs(c))
		w:update()
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})
	vim.api.nvim_set_keymap("n", "d", "", {callback = function ()
		c = c - 1
		w:update_layout("main", "size.x", scale.frac(0.6) - scale.abs(c))
		w:update()
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})
	vim.api.nvim_set_keymap("n", "w", "", {callback = function ()
		y = y + 1
		w:update_layout("main", "size.y", scale.frac(0.8) - scale.abs(y))
		w:update()
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})
	vim.api.nvim_set_keymap("n", "s", "", {callback = function ()
		y = y - 1
		w:update_layout("main", "size.y", scale.frac(0.8) - scale.abs(y))
		w:update()
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})

	vim.api.nvim_set_keymap("n", "j", "", {callback = function ()
		a = a - 1
		w:update_origin(nil, {x = scale.frac(0.5) - scale.abs(a), y = scale.frac(0.5) - scale.abs(b)})
		w:update()
	end})
	vim.api.nvim_set_keymap("n", "g", "", {callback = function ()
		a = a + 1
		w:update_origin(nil, {x = scale.frac(0.5) - scale.abs(a), y = scale.frac(0.5) - scale.abs(b)})
		w:update()
	end})
	vim.api.nvim_set_keymap("n", "y", "", {callback = function ()
		b = b + 1
		w:update_origin(nil, {x = scale.frac(0.5) - scale.abs(a), y = scale.frac(0.5) - scale.abs(b)})
		w:update()
	end})
	vim.api.nvim_set_keymap("n", "h", "", {callback = function ()
		b = b - 1
		w:update_origin(nil, {x = scale.frac(0.5) - scale.abs(a), y = scale.frac(0.5) - scale.abs(b)})
		w:update()
	end})


	local ad = 1
	local adjs = { "left", "centre", "right" }
	local sp = 1
	local spacings = { "equal", "frac" }
	local items = {e}
	local orie = false
	vim.api.nvim_set_keymap("n", ",", "", {callback = function ()
		ad = ad + 1
		buf:blit({ x = 2 + ad, y = 3 + ad }, { "yoyoyo" .. tostring(ad) }, { { hl_group = "ErrorMsg", virt_text = { { "hello", "ModeMsg" } } } })
		-- ad = (ad + 1) % 3
		-- for _, i in ipairs(items) do
		-- 	i.adjust = adjs[ad + 1]
		-- end
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})

	vim.api.nvim_set_keymap("n", "p", "", {callback = function ()
		local newe = Element:new{
			text = {"item" .. tostring(#items)}
		}
		table.insert(items, newe)
		fle.elements = items
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})

	vim.api.nvim_set_keymap("n", "o", "", {callback = function ()
		sp = (sp + 1) % 2
		fle.spacing = spacings[sp + 1]
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})

	vim.api.nvim_set_keymap("n", ";", "", {callback = function ()
		orie = not orie
		fle.orientation = orie and "vertical" or "horizontal"
		-- k:full_update(w.bufsizes["main"], w.buffers["main"])
	end})
end

return M
