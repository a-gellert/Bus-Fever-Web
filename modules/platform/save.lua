-- Save file through Playgama Bridge Storage (cloud saves on portals, local fallback off-portal).
local bridge_api = require("modules.platform.bridge")

local M = {}

local KEY = "progress"
local memory -- in-memory fallback when the bridge module is not available

-- Async: callback(raw_table or nil) is called once, after the saved state is restored
function M.load(callback)
	local b = bridge_api.get()
	local called = false
	local function finish(data)
		if called then return end
		called = true
		if callback then callback(data) end
	end
	if not b or not b.storage then
		finish(memory)
		return
	end
	local ok = pcall(b.storage.get, { KEY }, function(_, data)
		finish(type(data) == "table" and data[KEY] or nil)
	end, function()
		finish(nil)
	end)
	if not ok then finish(nil) end
end

-- Fire-and-forget: Bridge batches cloud writes itself, changes stay in memory meanwhile
function M.save(data)
	memory = data
	local b = bridge_api.get()
	if not b or not b.storage then return false end
	local ok = pcall(b.storage.set, { [KEY] = data }, function() end, function() end)
	return ok
end

return M
