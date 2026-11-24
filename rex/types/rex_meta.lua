-- ~/.config/rex/types/rex_meta.lua
---@meta
---@class rex
rex = {}

---Binds a key to an action by name.
---@param key string
---@param action string
---@param args? table
function rex.bind(key, action, args) end

---Removes a binding.
---@param key string
---@param target? string|function
---@return integer
function rex.unbind(key, target) end

---Declares a mode and sets its options.
---@param name string
---@param options? { exclusive?: boolean }
function rex.mode(name, options) end

---Writes a log message.
---@param level? "debug"|"info"|"warn"|"error"
---@param message string
function rex.log(level, message) end

---Runs a command and waits for it to exit.
---@param argv string[]
---@param opts? table
---@return table result
---@return string? err
function rex.exec(argv, opts) end
