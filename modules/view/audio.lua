-- Sound by name. Sound components live on /audio (main.collection).
-- Only names listed in SOUNDS are played, so code can call sounds before the assets exist.
-- Three independent mutes: the player's choice (header button, saved), portal pause/ads, and the platform audio switch.
local M = {}

-- add a name here when its sound component is added to /audio
M.SOUNDS = { board = true, deny = true, depart = true, go = true, honk = true, stuck = true, tap = true, unlock = true, vip = true, win = true, }

local user_muted, ad_muted, platform_muted = false, false, false

function M.set_muted(v) ad_muted = v end                    -- ads and platform pause
function M.set_platform_muted(v) platform_muted = v end    -- platform audio on/off (Yandex / Bridge audio_state_changed)
function M.set_user_muted(v) user_muted = v end            -- player
function M.is_user_muted() return user_muted end

-- board sounds rise in pitch along a streak (speed 1 .. 2)
function M.play(name, speed, gain)
	if user_muted or ad_muted or platform_muted or not M.SOUNDS[name] then return end
	sound.play("/audio#" .. name, { speed = speed or 1, gain = gain or 1 })
end

return M
