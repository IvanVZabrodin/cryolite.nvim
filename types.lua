---@class Cryolite.Config.ModulePath
---@field remote boolean? Whether the module is a git repo or a local
---@field branch string?
---@field [path] string

---@alias Cryolite.Module.EventType
---| "aucmd" An autocommand
---| "cmd" A usercommand
---| "onload" After the loading of another plugin
---| "ft" On a certain filetype
---@alias Cryolite.Module.Event string | { [1]: Cryolite.Module.EventType, [2]: string | table }

---@class Cryolite.Config.Module
---@field enabled boolean?
---@field path string?
---@field opts table?
---@field setup (Cryolite.Module.SetupFunc | boolean)?
---@field modname string?
---@field dependencies Cryolite.Config.ModList?
---@field dependors Cryolite.Config.ModList?
---@field submodules Cryolite.Config.ModList?
---@field priority integer?
---@field forgive boolean?
---@field lazy boolean?
---@field events Cryolite.Module.Event[]?
---@field cryo boolean? Whether the module can be loaded as a cryolite module (or must be just a normal one)

---@alias Cryolite.Config.ModList table<string | number, Cryolite.Config.Module | string>

---@class Cryolite.Config
---@field modules Cryolite.Config.ModList

---@alias Cryolite.Module.SetupFunc fun(opts: table): nil

---@class Cryolite.Module
---@field confmerge (fun(a: table, b: table): table)? The function used to merge two configs - default is `vim.tbl_deep_extend('force', a, b)`
---@field dependencies Cryolite.Config.ModList? The modules that need to be loaded in order to load this one
---@field dependors Cryolite.Config.ModList? The modules that should be loaded after this one
---@field setup Cryolite.Module.SetupFunc?
---@field submodules Cryolite.Config.ModList?
---@field default_opts table?
---@field events Cryolite.Module.Event[]?
---@field lazy boolean?
---@field [any] any
