-- Screen zones for portrait and landscape: zones are chosen in window pixels, the ones that lie on the ground
-- (walkway, waiting spots, lot) are then projected onto it, so perspective does not waste the window.
-- Pure math: compute(w, h, lot, n_bays) -> zones, lot transform, bay and button positions.
local camera3d = require("modules.view.camera3d")

local M = {}

local function rect(x, y, w, h) return { x = x, y = y, w = w, h = h } end

local function sub(r, fx, fy, fw, fh)
	return rect(r.x + r.w * fx, r.y + r.h * fy, r.w * fw, r.h * fh)
end

-- The largest rectangle on the ground (height z) that stays inside a window rectangle
local function on_ground(w, h, r, z)
	local ax, ay = camera3d.screen_to_plane(w, h, r.x, r.y, 0)
	local bx = camera3d.screen_to_plane(w, h, r.x + r.w, r.y, 0)
	local cx, cy = camera3d.screen_to_plane(w, h, r.x, r.y + r.h, z or 0)
	local dx = camera3d.screen_to_plane(w, h, r.x + r.w, r.y + r.h, z or 0)
	local x0, x1 = math.max(ax, cx), math.min(bx, dx)
	return rect(x0, ay, x1 - x0, cy - ay)
end

M.N_BUTTONS = 3 -- boosters; restart lives in the header

-- lot = {w, h} in lot units; n_bays = bays on screen (vip + open + locked);
-- max_len = longest bus in the level (lot units), so a long bus fits a waiting spot without scaling
function M.compute(w, h, lot, n_bays, max_len)
	local L = { w = w, h = h, portrait = h >= w * 1.15 }
	L.base = math.sqrt(w * h) / 21 -- size of one model unit for decor and effects
	local screen = rect(0, 0, w, h)
	if L.portrait then
		-- the lot gets the most height: it is where the decisions are
		L.header = sub(screen, 0.03, 0.948, 0.94, 0.047)
		local head = math.max(h * 0.07, 44 + h * 0.022) -- a finger-sized header takes more of a small window
		L.loop = rect(w * 0.03, h * 0.735, w * 0.94, h * 0.265 - head)
		L.bays = sub(screen, 0.02, 0.598, 0.96, 0.124)
		L.lot = sub(screen, 0.022, 0.122, 0.956, 0.444) -- leaves a road between the lot and the waiting spots
		L.buttons = sub(screen, 0.04, 0.01, 0.92, 0.1)
	else
		-- very wide windows: keep the play area at most 2:1 and centre it
		local pw = math.min(w, h * 2)
		local play = rect((w - pw) * 0.5, 0, pw, h)
		local left, right = sub(play, 0.02, 0.03, 0.58, 0.94), sub(play, 0.62, 0.03, 0.36, 0.94)
		L.lot = left
		L.header = sub(right, 0, 0.92, 1, 0.08)
		L.loop = sub(right, 0, 0.55, 1, 0.35)
		L.bays = sub(right, 0, 0.315, 1, 0.205)
		L.buttons = sub(right, 0, 0.02, 1, 0.15)
	end

	L.loop = on_ground(w, h, L.loop, L.base * 0.8)
	L.bays = on_ground(w, h, L.bays, L.base * 0.6)
	L.lot = on_ground(w, h, L.lot, L.base * 0.6)

	-- lot units -> pixels, centred in the lot zone
	local unit = math.min(L.lot.w / lot.w, L.lot.h / lot.h)
	L.unit = unit
	L.lot_x = L.lot.x + (L.lot.w - lot.w * unit) * 0.5
	L.lot_y = L.lot.y + (L.lot.h - lot.h * unit) * 0.5

	-- bays: one row of vertical slots that nearly touch (a pier with dividers)
	L.bay_pos = {}
	local slot_w = L.bays.w / n_bays
	L.slot_w = slot_w
	L.max_bus_len = math.max(2, max_len or 4)
	-- one shared scale for every bus in the row; it fits the longest vehicle of this level
	L.bay_unit = math.min(slot_w / 1.2, L.bays.h / (L.max_bus_len + 0.35))
	for i = 1, n_bays do
		L.bay_pos[i] = { x = L.bays.x + slot_w * (i - 0.5), y = L.bays.y + L.bays.h * 0.5 }
	end

	-- booster buttons in one row, touch targets >= 48 px
	L.button_pos = {}
	local n = M.N_BUTTONS
	for i = 1, n do
		L.button_pos[i] = { x = L.buttons.x + L.buttons.w * (i - 0.5) / n, y = L.buttons.y + L.buttons.h * 0.5 }
	end
	L.button_size = { w = math.max(48, L.buttons.w / n * 0.9), h = math.max(48, L.buttons.h * 0.86) }

	-- header, one row: settings and leaderboard | level title with the progress bar inside | coins and restart
	local hs, top_y
	if L.portrait then
		hs = math.max(44, math.min(h * 0.052, w * 0.125))
		top_y = h - math.max(5, h * 0.009) - hs * 0.5
		L.header = rect(w * 0.03, top_y - hs * 0.5, w * 0.94, hs)
	else
		hs = math.max(36, math.min(L.header.h * 1.2, L.header.w * 0.135))
		top_y = L.header.y + L.header.h - hs * 0.5
		L.header = rect(L.header.x, top_y - hs * 0.5, L.header.w, hs)
	end
	local face, gap = hs * 0.90, hs * 0.10
	L.restart_size, L.header_face, L.header_gap = hs, face, gap
	local x0, x1 = L.header.x, L.header.x + L.header.w
	L.settings_pos = { x = x0 + hs * 0.5, y = top_y }
	L.leaderboard_pos = { x = x0 + hs * 1.5, y = top_y }
	L.restart_pos = { x = x1 - hs * 0.5, y = top_y }
	L.coin_size = { w = hs * 1.34, h = hs * 0.66 }
	L.coin_pos = { x = x1 - hs - gap * 0.5 - L.coin_size.w * 0.5, y = top_y }
	local t0, t1 = x0 + hs * 2 + gap, L.coin_pos.x - L.coin_size.w * 0.5 - gap
	-- in the middle of the window when it fits there, so the title does not jump between levels
	local mid = L.header.x + L.header.w * 0.5
	local half = math.min(mid - t0, t1 - mid)
	if half * 2 < hs * 2.6 then mid, half = (t0 + t1) * 0.5, (t1 - t0) * 0.5 end
	L.title_w = math.min(half * 2, hs * 5.2)
	L.title_pos = { x = mid, y = top_y }
	L.bar_w, L.bar_h = L.title_w - hs * 0.44, math.max(7, hs * 0.17)
	L.bar_pos = { x = mid, y = top_y - hs * 0.24 }

	-- roads: a ring around the lot, joined with the straight one the full buses leave by
	L.road_margin = unit * 1.45
	local lot_w, lot_h = lot.w * unit, lot.h * unit
	L.lot_box = { L.lot_x, L.lot_y, L.lot_x + lot_w, L.lot_y + lot_h }
	local top = L.bays.y + L.bays.h + L.base * 0.28
	if L.portrait then
		L.band = { -w * 2, L.lot_y + lot_h, w * 3, top }
	else
		L.band = { L.lot_x + lot_w, L.bays.y - math.max(unit * 1.45, L.base * 1.5), w * 3, top }
	end
	return L
end

function M.lot_to_world(L, x, y)
	return L.lot_x + x * L.unit, L.lot_y + y * L.unit
end

function M.world_to_lot(L, x, y)
	return (x - L.lot_x) / L.unit, (y - L.lot_y) / L.unit
end

return M
