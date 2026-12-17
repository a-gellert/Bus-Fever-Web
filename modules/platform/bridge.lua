-- Lazily loads the Playgama Bridge Lua wrapper (available in Defold builds as the
-- bridge-defold dependency; nil elsewhere so pure-Lua tooling can require platform modules).
local M = {}

local loaded, mod

local function load_bridge()
	return require("bridge.bridge")
end

function M.get()
	if loaded == nil then
		local ok, res = pcall(load_bridge)
		mod = ok and res or false
		loaded = true
	end
	return mod or nil
end

return M
