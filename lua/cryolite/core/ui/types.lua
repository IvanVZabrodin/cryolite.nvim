---@alias Cryolite.UI.Position { x: integer, y: integer }

---@class Cryolite.UI.Rendered
---@field text ({ [1]: string, [2]: (string | vim.api.keyset.set_extmark)? })[][],
---@field marks table<string, vim.api.keyset.set_extmark>?

---@class Cryolite.UI.Element
---@field render fun(self: Cryolite.UI.Element, size: Cryolite.UI.Position): Cryolite.UI.Rendered
