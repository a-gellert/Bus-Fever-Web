-- Sound by name. Sound components live on /audio (main.collection), all of them are made by tools/gen_sounds.js.
-- Independent switches: the player's two (sounds, music; saved), portal pause and ads, the platform audio switch.
local M = {}

M.SOUNDS = { board = true, deny = true, depart = true, go = true, honk = true, stuck = true, tap = true, unlock = true, vip = true, win = true, coins = true }

local MUSIC = "/audio#music"
local sounds_off, music_off, ad_muted, platform_muted = false, false, false, false
local music_wanted, music_playing = false, false

-- Browsers start audio only after the first tap, so the music waits for start_music()
local function refresh_music()
	local on = music_wanted and not (music_off or ad_muted or platform_muted)
	if on == music_playing then return end
	music_playing = on
	if on then sound.play(MUSIC) else sound.stop(MUSIC) end
end

function M.set_muted(v) ad_muted = v; refresh_music() end                 -- ads and platform pause
function M.set_platform_muted(v) platform_muted = v; refresh_music() end  -- platform audio on/off
function M.set_sounds_off(v) sounds_off = v end
function M.sounds_off() return sounds_off end
function M.set_music_off(v) music_off = v; refresh_music() end
function M.music_off() return music_off end

function M.start_music()
	music_wanted = true
	refresh_music()
end

-- board sounds rise in pitch along a streak (speed 1 .. 2)
function M.play(name, speed, gain)
	if sounds_off or ad_muted or platform_muted or not M.SOUNDS[name] then return end
	sound.play("/audio#" .. name, { speed = speed or 1, gain = gain or 1 })
end

return M
