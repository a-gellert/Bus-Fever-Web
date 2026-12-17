-- Portal wrapper (Playgama Bridge): ad state machine, pause/audio events, lifecycle messages, storage.
local T = require("tests.lib")

local listeners, platform_listeners = {}, {}
local sent = {}
local events = { audio_hook = {}, paused = 0, resumed = 0 }
local audio_enabled = true
local rewarded_supported = true
local interstitial_supported = true
local stored = {}
local show_rewarded_impl, show_interstitial_impl

local fake = {
	EVENT_NAME = {
		INTERSTITIAL_STATE_CHANGED = "interstitial_state_changed",
		REWARDED_STATE_CHANGED = "rewarded_state_changed",
		PAUSE_STATE_CHANGED = "pause_state_changed",
		AUDIO_STATE_CHANGED = "audio_state_changed",
	},
	PLATFORM_MESSAGE = {
		GAME_READY = "game_ready", GAMEPLAY_STARTED = "gameplay_started", GAMEPLAY_STOPPED = "gameplay_stopped",
		LEVEL_STARTED = "level_started", LEVEL_COMPLETED = "level_completed", LEVEL_FAILED = "level_failed",
	},
	advertisement = {
		on = function(name, cb) listeners[name] = cb end,
		set_minimum_delay_between_interstitial = function(v) events.delay = v end,
		show_interstitial = function(p)
			events.interstitial_placement = p
			if show_interstitial_impl then show_interstitial_impl(p) end
		end,
		show_rewarded = function(p)
			events.rewarded_placement = p
			if show_rewarded_impl then show_rewarded_impl(p) end
		end,
		is_rewarded_supported = function() return rewarded_supported end,
		is_interstitial_supported = function() return interstitial_supported end,
	},
	platform = {
		on = function(name, cb) platform_listeners[name] = cb end,
		send_message = function(msg) sent[#sent + 1] = msg end,
		is_audio_enabled = function() return audio_enabled end,
	},
	analytics = { send = function(name, data) events.analytics = { name = name, data = data } end },
	storage = {
		get = function(keys, ok, fail)
			events.get_keys = keys
			if events.storage_fail then fail() else ok(nil, stored) end
		end,
		set = function(data, ok)
			for k, v in pairs(data) do stored[k] = v end
			events.set_keys = data
			if ok then ok() end
		end,
	},
}
package.preload["bridge.bridge"] = function() return fake end

local ads = require("modules.platform.ads")
local save = require("modules.platform.save")
local function emit(name, state) listeners[name](nil, state) end
local function last(t) return t[#t] end

ads.set_hooks(function() events.paused = events.paused + 1 end, function() events.resumed = events.resumed + 1 end)
ads.set_audio_hook(function(m) events.audio_hook[#events.audio_hook + 1] = m end)
audio_enabled = false
ads.init()
T.eq(#events.audio_hook, 1, "initial platform audio state is applied")
T.eq(events.audio_hook[1], true, "muted when platform audio is off")
T.eq(events.delay, 150, "bridge interstitial gap comes from config")
T.ok(not ads.is_ad_active(), "not paused at start")

ads.game_ready(); ads.game_ready()
T.eq(#sent, 1, "game_ready sent once")
T.eq(sent[1], "game_ready", "game_ready message")
ads.gameplay_start(); ads.gameplay_start(); ads.gameplay_stop(); ads.gameplay_stop()
T.eq(#sent, 3, "gameplay start/stop are not duplicated")
T.eq(sent[2], "gameplay_started", "gameplay started")
T.eq(sent[3], "gameplay_stopped", "gameplay stopped")

platform_listeners.audio_state_changed(nil, true)
T.eq(last(events.audio_hook), false, "unmuted when platform audio is back")
platform_listeners.pause_state_changed(nil, true)
T.ok(ads.is_ad_active() and events.paused == 1, "platform pause pauses the game")
ads.gameplay_start()
T.eq(#sent, 3, "no gameplay_start while platform paused")
platform_listeners.pause_state_changed(nil, false)
T.ok(not ads.is_ad_active() and events.resumed == 1, "platform resume resumes the game")

local breaks = 0
ads.level_break(4, function() breaks = breaks + 1 end)
T.eq(breaks, 1, "no interstitial before level 5")
interstitial_supported = false
ads.level_break(5, function() breaks = breaks + 1 end)
T.eq(breaks, 2, "unsupported interstitial skipped")
T.eq(events.interstitial_placement, nil, "unsupported interstitial not requested")
interstitial_supported = true

local done_arg
ads.gameplay_start()
ads.level_break(5, function(ok) done_arg = ok end)
T.eq(events.interstitial_placement, "level_completed", "interstitial requested at level break")
T.ok(ads.is_ad_active() and events.paused == 2, "paused during interstitial")
T.eq(last(sent), "gameplay_stopped", "gameplay stopped before ad")
emit("interstitial_state_changed", "loading")
emit("interstitial_state_changed", "opened")
emit("interstitial_state_changed", "closed")
T.eq(done_arg, true, "interstitial closed calls done")
T.ok(not ads.is_ad_active() and events.resumed == 2, "resumed after interstitial")

local gated = false
ads.level_break(6, function() gated = true end)
T.ok(gated and events.interstitial_placement == "level_completed", "gap gate skips the next break")

local r1
ads.rewarded(function(ok) r1 = ok end, "rescue")
T.ok(ads.is_ad_active() and events.rewarded_placement == "rescue", "rewarded requested")
emit("rewarded_state_changed", "loading")
emit("rewarded_state_changed", "opened")
emit("rewarded_state_changed", "closed")
T.eq(r1, false, "closed without rewarded is a failure")

local r2
ads.rewarded(function(ok) r2 = ok end)
emit("rewarded_state_changed", "opened")
emit("rewarded_state_changed", "rewarded")
T.ok(ads.is_ad_active() and r2 == nil, "reward granted only when the ad closes")
emit("rewarded_state_changed", "closed")
T.ok(r2 == true and not ads.is_ad_active(), "rewarded after close")

local r3
ads.rewarded(function(ok) r3 = ok end)
emit("rewarded_state_changed", "failed")
T.ok(r3 == false and not ads.is_ad_active(), "failed ad ends")

local r4, r5
ads.rewarded(function(ok) r4 = ok end)
ads.rewarded(function(ok) r5 = ok end)
T.ok(r5 == false and r4 == nil, "overlapping rewarded rejected")
emit("rewarded_state_changed", "failed")
T.eq(r4, false, "first rewarded still finishes")

rewarded_supported = false
local r6
ads.rewarded(function(ok) r6 = ok end)
T.ok(r6 == false and ads.rewarded_supported() == false, "unsupported rewarded fails")

ads.measure("coins_earned", { amount = 25 })
T.eq(events.analytics.name, "coins_earned", "analytics event name")
T.eq(events.analytics.data.amount, 25, "analytics event data")
ads.level_started(); ads.level_completed(); ads.level_failed()
T.eq(sent[#sent - 2], "level_started", "level_started message")
T.eq(sent[#sent - 1], "level_completed", "level_completed message")
T.eq(sent[#sent], "level_failed", "level_failed message")

-- Save goes through Bridge Storage, async load returns the stored table
stored.progress = { level = 4, coins = 10 }
local loaded
save.load(function(d) loaded = d end)
T.eq(events.get_keys[1], "progress", "storage key")
T.eq(loaded.level, 4, "stored progress restored")
save.save({ level = 5, coins = 20 })
T.eq(events.set_keys.progress.level, 5, "progress saved")
T.eq(stored.progress.coins, 20, "storage received the table")
events.storage_fail = true
local failed
save.load(function(d) failed = d end)
T.eq(failed, nil, "storage failure falls back to defaults")
