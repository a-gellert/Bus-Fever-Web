-- Queue walkways: every shape stays inside its zone and never runs into itself, in both orientations and
-- mirrored; levels use many different ones and neighbours differ.
local T = require("tests.lib")
local path_loop = require("modules.view.path_loop")
local layout = require("modules.view.layout")

for _, view in ipairs({ { 540, 960 }, { 1080, 2400 }, { 768, 1024 }, { 1280, 720 }, { 1920, 1080 } }) do
	local L = layout.compute(view[1], view[2], { w = 13, h = 13 }, 7, 6)
	for name in pairs(path_loop.SHAPES) do
		for _, mirror in ipairs({ false, true }) do
			local where = string.format("%s%s at %dx%d", name, mirror and " mirrored" or "", view[1], view[2])
			local path, size, width = path_loop.fit(name, L.loop, mirror)
			T.ok(size > 0 and width > size * 2, where .. ": three people fit across")
			T.ok(path.length > width * 4, where .. ": long enough")
			T.ok(path_loop.is_clear(path, width), where .. ": does not touch itself")
			local r, half, out = L.loop, width * 0.5, 0
			for i = 0, 200 do
				local x, y = path:at(path.length * i / 200)
				out = math.max(out, r.x + half - x, x - (r.x + r.w - half), r.y + half - y, y - (r.y + r.h - half))
			end
			T.ok(out <= width * 0.1, where .. ": inside its zone, out by " .. out)
		end
	end
end

local seen, kinds, prev = {}, 0, nil
for n = 1, 60 do
	local shape, mirror = path_loop.shape_for(n, 120)
	local key = shape .. tostring(mirror and true or false)
	T.ok(path_loop.SHAPES[shape], "level " .. n .. " has a known shape")
	T.ok(shape ~= prev, "level " .. n .. " differs from the one before")
	if not seen[key] then seen[key], kinds = true, kinds + 1 end
	prev = shape
end
T.ok(kinds >= 20, "60 levels show at least 20 walkways, got " .. kinds)
