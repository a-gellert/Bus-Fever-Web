-- Playgama Bridge leaderboards (Yandex in-game type): score = number of completed levels.
-- Yandex requires an authorized player to submit a score; guests can still read the top list.
local bridge_api = require("modules.platform.bridge")

local M = {}

M.ID = "bus" -- Playgama config id and Yandex technical leaderboard name

local dev_score = 7
local DEV_ENTRIES = {
	{ id = "u1", name = "Alex", score = 42 },
	{ id = "u2", name = "Maria", score = 35 },
	{ id = "u3", name = "Deniz", score = 27 },
	{ id = "u4", name = "Lukas", score = 18 },
	{ id = "u5", name = "Sofia", score = 11 },
}

local function dev()
	return sys and sys.get_config_int and sys.get_config_int("bus.dev_leaderboard", 0) == 1
end

local function sdk() return bridge_api.get() end
local function lb() local b = sdk(); return b and b.leaderboards end

function M.type()
	if dev() then return "in_game" end
	local l = lb()
	if not l or not l.type then return "not_available" end
	local ok, kind = pcall(l.type)
	return (ok and type(kind) == "string") and kind or "not_available"
end

-- The game renders its own table for the in-game type (Yandex)
function M.available()
	return M.type() == "in_game"
end

function M.is_authorized()
	if dev() then return true end
	local b = sdk()
	local p = b and b.player
	if not p or not p.is_authorized then return false end
	local ok, res = pcall(p.is_authorized)
	return ok and res == true
end

function M.authorization_supported()
	if dev() then return false end
	local b = sdk()
	local p = b and b.player
	if not p or not p.is_authorization_supported then return false end
	local ok, res = pcall(p.is_authorization_supported)
	return ok and res == true
end

function M.player_id()
	if dev() then return "dev_me" end
	local b = sdk()
	local p = b and b.player
	if not p or not p.id then return nil end
	local ok, id = pcall(p.id)
	return (ok and id ~= nil) and tostring(id) or nil
end

-- Ask the platform to sign the player in (Yandex ID dialog). on_done(ok)
function M.authorize(on_done)
	local called = false
	local function finish(ok)
		if called then return end
		called = true
		if on_done then on_done(ok == true) end
	end
	if dev() then finish(true); return end
	local b = sdk()
	local p = b and b.player
	if not p or not p.authorize or not M.authorization_supported() then finish(false); return end
	local ok = pcall(p.authorize, {}, function() finish(true) end, function() finish(false) end)
	if not ok then finish(false) end
end

-- Submit completed levels count. on_done(ok); skipped for guests (Yandex rejects guest setScore)
function M.submit(completed, on_done)
	local called = false
	local function finish(ok)
		if called then return end
		called = true
		if on_done then on_done(ok == true) end
	end
	local score = math.max(0, math.floor(tonumber(completed) or 0))
	if dev() then
		dev_score = math.max(dev_score, score)
		finish(true)
		return
	end
	local l = lb()
	if not l or not l.set_score or not M.available() or not M.is_authorized() then
		finish(false)
		return
	end
	local ok = pcall(l.set_score, M.ID, score, function() finish(true) end, function() finish(false) end)
	if not ok then finish(false) end
end

-- Load entries: on_done(entries) on success, on_done(nil) on failure
function M.fetch(on_done)
	local called = false
	local function finish(entries)
		if called then return end
		called = true
		if on_done then on_done(entries) end
	end
	if dev() then
		local list = {}
		for _, e in ipairs(DEV_ENTRIES) do
			list[#list + 1] = { id = e.id, name = e.name, score = e.score }
		end
		list[#list + 1] = { id = "dev_me", name = "You", score = dev_score }
		table.sort(list, function(a, b) return a.score > b.score end)
		for i, e in ipairs(list) do e.rank = i end
		local function deliver() finish(list) end
		if timer and timer.delay then timer.delay(0.35, false, deliver) else deliver() end
		return
	end
	local l = lb()
	if not l or not l.get_entries or not M.available() then
		finish(nil)
		return
	end
	local ok = pcall(l.get_entries, M.ID, function(_, data)
		finish(type(data) == "table" and data or nil)
	end, function()
		finish(nil)
	end)
	if not ok then finish(nil) end
end

return M
