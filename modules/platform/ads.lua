-- Portal SDK wrapper: Playgama Bridge (Yandex Games and other web portals behind the same functions).
-- No-op outside the portal: rewarded calls succeed, breaks complete at once.
local config = require("modules.config")
local bridge_api = require("modules.platform.bridge")

local M = {}

local playing = false
local ad_active = false
local platform_paused = false
local paused_state = false
local platform_audio = true
local audio_muted = false
local last_break = -math.huge
local on_pause, on_resume, on_audio -- hooks for audio/sim pause, set by the game

local inited = false
local game_ready_sent = false
local ad = nil -- current request: { kind = "interstitial"|"rewarded", done = fn, rewarded = bool }
local watchdog = 0

local function sdk() return bridge_api.get() end

function M.now() return (socket and socket.gettime) and socket.gettime() or os.time() end

function M.set_hooks(pause, resume) on_pause, on_resume = pause, resume end
function M.set_audio_hook(fn) on_audio = fn end

-- True while an ad, a platform pause (tab hidden, host pause) holds the game
function M.is_ad_active() return paused_state end

local function refresh_pause()
	local p = ad_active or platform_paused
	if p == paused_state then return end
	paused_state = p
	if p then
		if on_pause then on_pause() end
	else
		if on_resume then on_resume() end
	end
end

local function refresh_audio()
	local muted = not platform_audio
	if muted == audio_muted then return end
	audio_muted = muted
	if on_audio then on_audio(muted) end
end

local finish_ad

local function arm_watchdog(secs)
	watchdog = watchdog + 1
	local token = watchdog
	if not (timer and timer.delay) then return end
	timer.delay(secs, false, function()
		if token ~= watchdog or not ad then return end
		finish_ad(ad.kind == "rewarded" and ad.rewarded == true)
	end)
end

finish_ad = function(success)
	watchdog = watchdog + 1 -- cancel the pending watchdog
	local ctx = ad
	if not ctx then return end
	ad = nil
	ad_active = false
	refresh_pause()
	if ctx.done then ctx.done(success and true or false) end
end

local function begin_ad(kind, done)
	ad = { kind = kind, done = done, rewarded = false }
	ad_active = true
	refresh_pause()
	M.gameplay_stop()
	arm_watchdog(8) -- no "opened" in time: give up and let the game go on
end

-- Bridge ad states: loading, opened, (rewarded), closed, failed
local function on_interstitial_state(state)
	if state == "loading" or not ad or ad.kind ~= "interstitial" then return end
	if state == "opened" then
		arm_watchdog(120)
	elseif state == "closed" or state == "failed" then
		finish_ad(state == "closed")
	end
end

local function on_rewarded_state(state)
	if state == "loading" or not ad or ad.kind ~= "rewarded" then return end
	if state == "opened" then
		arm_watchdog(180)
	elseif state == "rewarded" then
		ad.rewarded = true -- grant only after seeing "rewarded", finish when the ad closes
	elseif state == "closed" or state == "failed" then
		finish_ad(ad.rewarded == true)
	end
end

-- Subscribe to the SDK once; check the initial platform audio state and send game_ready separately
function M.init()
	if inited then return end
	inited = true
	local b = sdk()
	if not b then return end
	local adv = b.advertisement
	if adv then
		if adv.set_minimum_delay_between_interstitial then
			pcall(adv.set_minimum_delay_between_interstitial, config.INTERSTITIAL_MIN_GAP)
		end
		if adv.on then
			pcall(adv.on, b.EVENT_NAME.INTERSTITIAL_STATE_CHANGED, function(_, state) on_interstitial_state(state) end)
			pcall(adv.on, b.EVENT_NAME.REWARDED_STATE_CHANGED, function(_, state) on_rewarded_state(state) end)
		end
	end
	local plat = b.platform
	if plat then
		if plat.on then
			pcall(plat.on, b.EVENT_NAME.PAUSE_STATE_CHANGED, function(_, paused)
				platform_paused = paused == true
				refresh_pause()
			end)
			pcall(plat.on, b.EVENT_NAME.AUDIO_STATE_CHANGED, function(_, enabled)
				platform_audio = enabled ~= false and enabled ~= nil
				refresh_audio()
			end)
		end
		if plat.is_audio_enabled then
			local ok, enabled = pcall(plat.is_audio_enabled)
			if ok then platform_audio = enabled ~= false and enabled ~= nil end
		end
	end
	refresh_audio()
end

local function send_message(message)
	local b = sdk()
	if b and b.platform and b.platform.send_message then
		pcall(b.platform.send_message, message)
	end
end

-- First playable frame is on screen: hides the host loading screen (Yandex LoadingAPI.ready)
function M.game_ready()
	if game_ready_sent then return end
	game_ready_sent = true
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.GAME_READY) end
end

function M.level_started()
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.LEVEL_STARTED) end
end

function M.level_completed()
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.LEVEL_COMPLETED) end
end

function M.level_failed()
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.LEVEL_FAILED) end
end

function M.rewarded_supported()
	M.init()
	local b = sdk()
	if not b then return true end -- off portal: a rewarded call is a no-op that succeeds
	local adv = b.advertisement
	if not adv or not adv.is_rewarded_supported then return false end
	local ok, supported = pcall(adv.is_rewarded_supported)
	return ok and supported ~= false
end

function M.interstitial_supported()
	M.init()
	local b = sdk()
	if not b then return true end
	local adv = b.advertisement
	if not adv or not adv.is_interstitial_supported then return false end
	local ok, supported = pcall(adv.is_interstitial_supported)
	return ok and supported ~= false
end

-- Call on the first player input of a level and after every ad
function M.gameplay_start()
	if playing or paused_state then return end
	playing = true
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.GAMEPLAY_STARTED) end
end

function M.gameplay_stop()
	if not playing then return end
	playing = false
	local b = sdk()
	if b then send_message(b.PLATFORM_MESSAGE.GAMEPLAY_STOPPED) end
end

function M.measure(event_name, data)
	local b = sdk()
	if b and b.analytics and b.analytics.send then pcall(b.analytics.send, event_name, data) end
end

-- Natural break between levels: only from INTERSTITIAL_FROM_LEVEL and not more often than MIN_GAP
function M.level_break(level, done)
	M.init()
	done = done or function() end
	local b = sdk()
	local now = M.now()
	local adv = b and b.advertisement
	if ad or paused_state or not adv or level < config.INTERSTITIAL_FROM_LEVEL or now - last_break < config.INTERSTITIAL_MIN_GAP then
		done()
		return
	end
	if adv.is_interstitial_supported then
		local ok, supported = pcall(adv.is_interstitial_supported)
		if ok and supported == false then
			done()
			return
		end
	end
	last_break = now
	begin_ad("interstitial", done)
	if not pcall(adv.show_interstitial, "level_completed") then finish_ad(false) end
end

-- Rewarded: "+" bays, booster refills, rescue on Out of Spots. done(success)
function M.rewarded(done, size)
	M.init()
	done = done or function() end
	local b = sdk()
	local adv = b and b.advertisement
	if ad or paused_state then done(false); return end
	if not adv then
		done(true)
		return
	end
	if adv.is_rewarded_supported then
		local ok, supported = pcall(adv.is_rewarded_supported)
		if ok and supported == false then done(false); return end
	end
	last_break = M.now() -- a rewarded video also counts as the break: no interstitial right after it
	begin_ad("rewarded", done)
	if not pcall(adv.show_rewarded, size or "rewarded") then finish_ad(false) end
end

return M
