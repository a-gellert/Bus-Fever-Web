-- Screen zones for portrait and landscape. World units = window pixels (see main/render).
-- Pure math: compute(w, h, lot, n_bays) -> zones, lot transform, bay and button positions.
local M = {}

local function rect(x, y, w, h) return { x = x, y = y, w = w, h = h } end

local function sub(r, fx, fy, fw, fh)
	return rect(r.x + r.w * fx, r.y + r.h * fy, r.w * fw, r.h * fh)
end

M.N_BUTTONS = 3 -- boosters; restart lives in the header

-- lot = {w, h} in lot units; n_bays = bays on screen (vip + open + locked);
-- max_len = longest bus in the level (lot units), so a long bus fits a waiting spot without scaling
function M.compute(w, h, lot, n_bays, max_len)
	local L = { w = w, h = h, portrait = h >= w * 1.15 }
	local screen = rect(0, 0, w, h)
	if L.portrait then
		-- the lot gets the most height: it is where the decisions are
		L.header = sub(screen, 0.03, 0.948, 0.94, 0.047)
		L.loop = sub(screen, 0.04, 0.75, 0.92, 0.195)
		L.bays = sub(screen, 0.03, 0.635, 0.94, 0.105)
		L.lot = sub(screen, 0.025, 0.122, 0.95, 0.455) -- leaves a road between the lot and the pier
		L.buttons = sub(screen, 0.04, 0.01, 0.92, 0.1)
	else
		-- very wide windows: keep the play area at most 2:1 and centre it
		local pw = math.min(w, h * 2)
		local play = rect((w - pw) * 0.5, 0, pw, h)
		local left, right = sub(play, 0.02, 0.03, 0.58, 0.94), sub(play, 0.62, 0.03, 0.36, 0.94)
		L.lot = left
		L.header = sub(right, 0, 0.92, 1, 0.08)
		L.loop = sub(right, 0, 0.535, 1, 0.365)
		L.bays = sub(right, 0, 0.345, 1, 0.165)
		L.buttons = sub(right, 0, 0.02, 1, 0.15)
	end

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

	-- header: level title in the middle, sound (leaderboard under it) on the left,
	-- restart (coin badge under it) on the right. One cell = one stacked row step (face 0.88 + gap 0.12),
	-- so stacked buttons never overlap; the coin badge hangs from the same gap under restart.
	local hs, top_y
	if L.portrait then
		local top_pad = math.max(4, h * 0.008)
		hs = math.max(44, math.min(h * 0.047, w * 0.12))
		top_y = h - top_pad - hs * 0.44
		L.header = rect(screen.x + w * 0.03, top_y + hs * 0.44 - hs, w * 0.94, hs)
	else
		hs = math.max(44, L.header.h)
		top_y = L.header.y + L.header.h - hs * 0.5
		L.header = rect(L.header.x, top_y - hs * 0.5, L.header.w, hs)
	end
	local face, gap = hs * 0.88, hs * 0.12
	L.restart_size = hs
	L.header_face, L.header_gap = face, gap
	L.title_pos = { x = L.header.x + L.header.w * 0.5, y = top_y }
	L.title_w = math.min(L.header.w * 0.48, hs * 4.2)
	L.sound_pos = { x = L.header.x + hs * 0.5, y = top_y }
	L.leaderboard_pos = { x = L.sound_pos.x, y = top_y - face - gap }
	L.restart_pos = { x = L.header.x + L.header.w - hs * 0.5, y = top_y }
	local coin_w, coin_h = hs * 1.48, hs * 0.50
	L.coin_size = { w = coin_w, h = coin_h }
	L.coin_pos = {
		x = L.restart_pos.x - coin_w * 0.5 + hs * 0.42,
		y = top_y - face * 0.5 - gap - coin_h * 0.5,
	}
	L.bar_w = L.title_w * 0.78
	L.bar_h = math.max(9, hs * 0.22)
	L.bar_pos = { x = L.title_pos.x, y = top_y - hs * 0.42 - gap - L.bar_h * 0.5 }
	return L
end

function M.lot_to_world(L, x, y)
	return L.lot_x + x * L.unit, L.lot_y + y * L.unit
end

function M.world_to_lot(L, x, y)
	return (x - L.lot_x) / L.unit, (y - L.lot_y) / L.unit
end

return M
