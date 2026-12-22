-- Playgama Bridge leaderboards wrapper: id "bus", score = completed levels, guest/auth behavior.
local T = require("tests.lib")

local lb_type = "in_game"
local authorized = false
local auth_supported = true
local submitted = {}
local entries_result = { { id = "p1", name = "Alex", score = 12, rank = 1 } }
local auth_ok = true

local fake = {
	leaderboards = {
		type = function() return lb_type end,
		set_score = function(id, score, ok)
			submitted[#submitted + 1] = { id = id, score = score }
			ok()
		end,
		get_entries = function(id, ok, fail)
			if entries_result then ok(nil, entries_result) else fail() end
		end,
	},
	player = {
		is_authorized = function() return authorized end,
		is_authorization_supported = function() return auth_supported end,
		id = function() return "p1" end,
		authorize = function(_, ok, fail)
			if auth_ok then authorized = true; ok() else fail() end
		end,
	},
}
package.preload["bridge.bridge"] = function() return fake end

local leaderboards = require("modules.platform.leaderboards")

T.eq(leaderboards.ID, "bus", "leaderboard id")
T.eq(leaderboards.type(), "in_game", "in-game leaderboard type")
T.ok(leaderboards.available(), "available for in_game")
T.ok(not leaderboards.is_authorized(), "guest by default")
T.ok(leaderboards.authorization_supported(), "auth supported")
T.eq(leaderboards.player_id(), "p1", "player id")

-- Guest cannot submit on Yandex; no request is sent
local guest_ok
leaderboards.submit(7, function(ok) guest_ok = ok end)
T.eq(guest_ok, false, "guest submit skipped")
T.eq(#submitted, 0, "guest submit did not call set_score")

-- Authorize then submit completed levels
local auth_done
leaderboards.authorize(function(ok) auth_done = ok end)
T.eq(auth_done, true, "authorize success")
T.ok(leaderboards.is_authorized(), "authorized after dialog")
local submit_ok
leaderboards.submit(7.9, function(ok) submit_ok = ok end)
T.eq(submit_ok, true, "submit success")
T.eq(#submitted, 1, "one submit")
T.eq(submitted[1].id, "bus", "submitted to leaderboard bus")
T.eq(submitted[1].score, 7, "submitted score is floored integer")

-- Fetch entries
local got
leaderboards.fetch(function(list) got = list end)
T.ok(got and #got == 1 and got[1].name == "Alex" and got[1].score == 12, "entries parsed")
entries_result = nil
leaderboards.fetch(function(list) got = list end)
T.eq(got, nil, "fetch failure returns nil")

-- Authorization failure leaves guest state
authorized = false
auth_ok = false
leaderboards.authorize(function(ok) auth_done = ok end)
T.eq(auth_done, false, "authorize failure")

-- Platform without leaderboards hides the UI
lb_type = "not_available"
T.ok(not leaderboards.available(), "not available type")
local unavailable_ok
leaderboards.submit(3, function(ok) unavailable_ok = ok end)
T.eq(unavailable_ok, false, "submit on unavailable platform fails")
local unavailable_entries = "unset"
leaderboards.fetch(function(list) unavailable_entries = list end)
T.eq(unavailable_entries, nil, "fetch on unavailable platform returns nil")
