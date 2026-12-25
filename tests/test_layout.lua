-- Waiting row: one shared bus scale, and the longest bus of the level must fit a slot.
-- Header: stacked buttons (sound/leaderboard, restart/coin) never overlap and stay on screen.
local T = require("tests.lib")
local layout = require("modules.view.layout")

local cases = {
	{ 540, 960, { w = 13, h = 17 }, 8, 6 },
	{ 360, 640, { w = 15, h = 20 }, 9, 6 },
	{ 320, 480, { w = 15, h = 20 }, 9, 6 },
	{ 1080, 1920, { w = 13, h = 17 }, 8, 6 },
	{ 1100, 620, { w = 13, h = 17 }, 9, 6 },
	{ 1280, 720, { w = 13, h = 17 }, 9, 6 },
	{ 1600, 900, { w = 13, h = 17 }, 8, 5 },
	{ 1920, 1080, { w = 13, h = 17 }, 8, 6 },
	{ 1440, 2560, { w = 13, h = 17 }, 8, 6 },
	{ 2560, 1440, { w = 13, h = 17 }, 8, 6 },
	{ 640, 360, { w = 13, h = 17 }, 9, 6 },
}

local function overlaps(a, b)
	return math.abs(a.x - b.x) < (a.w + b.w) * 0.5 - 1e-6
		and math.abs(a.y - b.y) < (a.h + b.h) * 0.5 - 1e-6
end

for _, c in ipairs(cases) do
	local L = layout.compute(c[1], c[2], c[3], c[4], c[5])
	T.eq(L.max_bus_len, c[5], "max bus length kept")
	T.ok(L.bay_unit * c[5] <= L.bays.h + 1e-6, "long bus fits the waiting row")
	T.ok(L.bay_unit > 0, "positive bus scale")
	T.eq(#L.bay_pos, c[4], "one position per waiting spot")
	-- short and long buses use the same scalar; nothing per-size is stored
	T.eq(L.bus_scale, nil, "no per-bus scale table")

	-- header buttons: visible faces never overlap each other, the title pill or the progress bar
	local hs, face = L.restart_size, L.header_face
	local boxes = {
		sound = { x = L.sound_pos.x, y = L.sound_pos.y, w = face, h = face },
		leaderboard = { x = L.leaderboard_pos.x, y = L.leaderboard_pos.y, w = face, h = face },
		restart = { x = L.restart_pos.x, y = L.restart_pos.y, w = face, h = face },
		title = { x = L.title_pos.x, y = L.title_pos.y, w = L.title_w, h = hs * 0.84 },
		bar = { x = L.bar_pos.x, y = L.bar_pos.y, w = L.bar_w, h = L.bar_h },
		coin = { x = L.coin_pos.x, y = L.coin_pos.y, w = L.coin_size.w, h = L.coin_size.h },
	}
	local names = { "sound", "leaderboard", "restart", "title", "bar", "coin" }
	for i = 1, #names do
		local a = boxes[names[i]]
		T.ok(a.x - a.w * 0.5 >= -1e-6 and a.x + a.w * 0.5 <= c[1] + 1e-6, names[i] .. " fits horizontally")
		T.ok(a.y - a.h * 0.5 >= -1e-6 and a.y + a.h * 0.5 <= c[2] + 1e-6, names[i] .. " fits vertically")
		for j = i + 1, #names do
			T.ok(not overlaps(a, boxes[names[j]]), names[i] .. " does not overlap " .. names[j] ..
				string.format(" at %dx%d", c[1], c[2]))
		end
	end
	-- hit boxes of the stacked left buttons do not overlap either
	local hit_h = hs
	T.ok(L.sound_pos.y - L.leaderboard_pos.y >= hit_h - 1e-6, "sound/leaderboard hit boxes do not overlap")
end
