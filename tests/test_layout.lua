-- Screen zones: the longest bus of the level fits a waiting spot; header buttons never overlap and stay on
-- screen; the ground zones, seen through the tilted camera, stay inside the window and clear of each other.
local T = require("tests.lib")
local layout = require("modules.view.layout")
local camera3d = require("modules.view.camera3d")

local cases = {
	{ 540, 960, { w = 13, h = 17 }, 8, 6 },
	{ 360, 640, { w = 15, h = 20 }, 9, 6 },
	{ 320, 480, { w = 15, h = 20 }, 9, 6 },
	{ 1080, 1920, { w = 13, h = 17 }, 8, 6 },
	{ 1080, 2400, { w = 13, h = 13 }, 8, 6 },
	{ 768, 1024, { w = 13, h = 13 }, 8, 6 },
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

-- window box of a ground rectangle {x0, y0, x1, y1}
local function seen(w, h, b)
	local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
	for _, p in ipairs({ { b[1], b[2] }, { b[3], b[2] }, { b[1], b[4] }, { b[3], b[4] } }) do
		local x, y = camera3d.world_to_screen(w, h, p[1], p[2], 0)
		x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
	end
	return { x = (x0 + x1) * 0.5, y = (y0 + y1) * 0.5, w = x1 - x0, h = y1 - y0 }
end

for _, c in ipairs(cases) do
	local w, h = c[1], c[2]
	local at = string.format(" at %dx%d", w, h)
	local L = layout.compute(w, h, c[3], c[4], c[5])
	T.eq(L.max_bus_len, c[5], "max bus length kept")
	T.ok(L.bay_unit * c[5] <= L.bays.h + 1e-6, "long bus fits the waiting row")
	T.ok(L.bay_unit > 0, "positive bus scale")
	T.eq(#L.bay_pos, c[4], "one position per waiting spot")
	-- short and long buses use the same scalar; nothing per-size is stored
	T.eq(L.bus_scale, nil, "no per-bus scale table")

	local hs, face = L.restart_size, L.header_face
	local boxes = {
		settings = { x = L.settings_pos.x, y = L.settings_pos.y, w = hs, h = face },
		leaderboard = { x = L.leaderboard_pos.x, y = L.leaderboard_pos.y, w = hs, h = face },
		title = { x = L.title_pos.x, y = L.title_pos.y, w = L.title_w, h = face },
		coin = { x = L.coin_pos.x, y = L.coin_pos.y, w = L.coin_size.w, h = L.coin_size.h },
		restart = { x = L.restart_pos.x, y = L.restart_pos.y, w = hs, h = face },
		lot = seen(w, h, L.lot_box),
		bays = seen(w, h, { L.bays.x, L.bays.y, L.bays.x + L.bays.w, L.bays.y + L.bays.h }),
		loop = seen(w, h, { L.loop.x, L.loop.y, L.loop.x + L.loop.w, L.loop.y + L.loop.h }),
	}
	for i = 1, layout.N_BUTTONS do
		boxes["booster" .. i] = { x = L.button_pos[i].x, y = L.button_pos[i].y, w = L.button_size.w, h = L.button_size.h }
	end
	T.ok(L.title_w >= hs * 1.6, "the title has room" .. at)
	T.ok(math.abs(L.bar_pos.x - L.title_pos.x) < 1e-6 and L.bar_w < L.title_w and L.bar_pos.y - L.bar_h * 0.5 > L.title_pos.y - face * 0.5,
		"the progress bar sits inside the title" .. at)
	local names = {}
	for name in pairs(boxes) do names[#names + 1] = name end
	table.sort(names)
	for i, name in ipairs(names) do
		local a = boxes[name]
		T.ok(a.x - a.w * 0.5 >= -1 and a.x + a.w * 0.5 <= w + 1, name .. " fits horizontally" .. at)
		T.ok(a.y - a.h * 0.5 >= -1 and a.y + a.h * 0.5 <= h + 1, name .. " fits vertically" .. at)
		for j = i + 1, #names do
			T.ok(not overlaps(a, boxes[names[j]]), name .. " does not overlap " .. names[j] .. at)
		end
	end
	T.ok(L.button_size.w >= 48 and L.button_size.h >= 44, "boosters are big enough for a finger" .. at)
end
