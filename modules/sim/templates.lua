-- Geometric lot templates (step 1 of level_gen). Each returns slots {x, y, angle, size};
-- direction (angle or angle + pi) is decided later by level_gen. Colours never live here.
local geometry = require("modules.sim.geometry")

local M = {}

local PI = math.pi
local atan2 = math.atan2 or math.atan -- LuaJIT vs Lua 5.3 (tests)
local GAP = 0.12 -- minimal clearance between parked vehicles
-- Neighbours in a lane stand exactly GAP apart. Without the slack the last digit of sin/cos decides whether
-- they fit, and that digit differs between the browser, LuaJIT and fengari: the same seed, another level.
local SLACK = 0.001

local SIZE_ORDER = { "s", "m", "l", "xl", "limo" }

local function size_of(r, weights)
	local total = 0
	for _, k in ipairs(SIZE_ORDER) do total = total + (weights[k] or 0) end
	if total <= 0 then return "m" end
	local x = r:float() * total
	for _, k in ipairs(SIZE_ORDER) do
		x = x - (weights[k] or 0)
		if x < 0 then return k end
	end
	return "m"
end

-- Accepts the slot if it fits the lot and keeps clearance from accepted ones
local function try_place(slots, lot, sizes, x, y, angle, size)
	local s = sizes[size]
	local box = geometry.box(x, y, angle, s.len, s.wid)
	if not geometry.inside_rect(box, lot.w, lot.h) then return false end
	for _, o in ipairs(slots) do
		if geometry.overlap(box, o.box, GAP - SLACK) then return false end
	end
	slots[#slots + 1] = { x = x, y = y, angle = angle, size = size, box = box }
	return true
end

-- Mosaic of lane-aligned vehicles in a frame rotated by `frame` (0 = grid, pi/4 = diagonal)
local function mosaic(r, lot, opt, frame)
	local slots = {}
	local cx, cy = lot.w * 0.5, lot.h * 0.5
	local R = math.ceil(math.sqrt(lot.w * lot.w + lot.h * lot.h) * 0.5)
	local cf, sf = math.cos(frame), math.sin(frame)
	local cells = {}
	for v = -R, R do
		for u = -R, R do cells[#cells + 1] = { u, v } end
	end
	r:shuffle(cells)
	local pitch = 1 + GAP
	for _, c in ipairs(cells) do
		local size = size_of(r, opt.size_weights)
		local len = opt.sizes[size].len
		local along_v = r:float() < (opt.vertical or 0.5)
		for attempt = 1, 2 do
			local du, dv = 0, 0
			if along_v then dv = (len - 1) * 0.5 * pitch else du = (len - 1) * 0.5 * pitch end
			local u, v = c[1] * pitch + du, c[2] * pitch + dv
			local x, y = cx + u * cf - v * sf, cy + u * sf + v * cf
			local angle = frame + (along_v and PI * 0.5 or 0)
			if try_place(slots, lot, opt.sizes, x, y, angle, size) then break end
			along_v = not along_v
		end
	end
	return slots
end

function M.grid(r, lot, opt) return mosaic(r, lot, opt, 0) end

function M.diagonal(r, lot, opt) return mosaic(r, lot, opt, PI * 0.25) end

-- Nested rectangular frames (the "square spiral" look)
function M.frames(r, lot, opt)
	local slots = {}
	local inset = 0.5
	while true do
		local x0, y0, x1, y1 = inset, inset, lot.w - inset, lot.h - inset
		if x1 - x0 < 3 or y1 - y0 < 3 then break end
		-- top and bottom lanes run horizontally, sides vertically
		for _, edge in ipairs({ { x0, y1, 1, 0 }, { x1, y0, -1, 0 }, { x0, y0, 0, 1 }, { x1, y1, 0, -1 } }) do
			local px, py, dx, dy = edge[1], edge[2], edge[3], edge[4]
			local span = (dx ~= 0) and (x1 - x0) or (y1 - y0)
			local t = 0
			while t < span do
				local size = size_of(r, opt.size_weights)
				local len = opt.sizes[size].len
				local m = t + len * 0.5
				try_place(slots, lot, opt.sizes, px + dx * m, py + dy * m, atan2(dy, dx), size)
				t = t + len + GAP
			end
		end
		inset = inset + 1 + GAP * 4
	end
	return slots
end

-- ---------------------------------------------------------------------------------------------
-- Shapes drawn with curves. A curve is a list of points; vehicles stand along it nose to tail
-- or across it, side by side, like at a kerb.
-- ---------------------------------------------------------------------------------------------

local cos, sin, sqrt, floor, max, min = math.cos, math.sin, math.sqrt, math.floor, math.max, math.min

local function measure(pts)
	local cum = { 0 }
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		cum[i] = cum[i - 1] + sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
	end
	return cum
end

local function point_at(pts, cum, s)
	local n = #pts
	if s <= 0 then return pts[1][1], pts[1][2] end
	if s >= cum[n] then return pts[n][1], pts[n][2] end
	local i = 2
	while cum[i] < s do i = i + 1 end
	local a, b, t = pts[i - 1], pts[i], (s - cum[i - 1]) / (cum[i] - cum[i - 1])
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
end

-- Longest size that still hugs the curve: a long bus on a tight bend would cut the corner
local SHORTER = { xl = "limo", limo = "l", l = "m", m = "s" }
local MAX_SAG = 0.26

local function hug(pts, cum, s, size, sizes)
	while SHORTER[size] do
		local len = sizes[size].len
		local x0, y0 = point_at(pts, cum, s)
		local x1, y1 = point_at(pts, cum, s + len)
		local mx, my = point_at(pts, cum, s + len * 0.5)
		if sqrt((mx - (x0 + x1) * 0.5) ^ 2 + (my - (y0 + y1) * 0.5) ^ 2) <= MAX_SAG then break end
		size = SHORTER[size]
	end
	return size
end

-- o = { across = bool, lean = radians added to the angle, size = fixed size, start = distance skipped }
local function follow(r, lot, opt, slots, pts, o)
	o = o or {}
	local cum = measure(pts)
	local total = cum[#pts]
	local s = o.start or 0
	while true do
		local size = o.size or size_of(r, opt.size_weights)
		if not o.across then size = hug(pts, cum, s, size, opt.sizes) end
		local span = o.across and (1 + GAP) / max(0.35, cos(o.lean or 0)) or (opt.sizes[size].len + GAP * 2)
		if s + span > total + 0.02 then
			if o.size or o.across or total - s < opt.sizes.s.len then break end
			size, span = "s", opt.sizes.s.len + GAP
			if s + span > total + 0.02 then break end
		end
		local x, y = point_at(pts, cum, s + span * 0.5)
		local x0, y0 = point_at(pts, cum, s + span * 0.2)
		local x1, y1 = point_at(pts, cum, s + span * 0.8)
		local a = atan2(y1 - y0, x1 - x0) + (o.across and PI * 0.5 or 0) + (o.lean or 0)
		if try_place(slots, lot, opt.sizes, x, y, a, size) then
			s = s + span
		else
			s = s + 0.25 -- a tight bend: slide on until the next vehicle fits
		end
	end
end

-- Closed or open curve from a function of 0..1
local function curve(fn, steps)
	local pts = {}
	for i = 0, steps or 72 do
		local x, y = fn(i / (steps or 72))
		pts[#pts + 1] = { x, y }
	end
	return pts
end

-- Every side of a polygon is its own lane, so corners stay sharp
local function sides(r, lot, opt, slots, pts)
	for i = 1, #pts do
		local a, b = pts[i], pts[i % #pts + 1]
		local len = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		if len >= 2.2 then follow(r, lot, opt, slots, { a, b }, { start = 0.2 + r:float() * min(1, len - 2.2) }) end
	end
end

local function centre(lot) return lot.w * 0.5, lot.h * 0.5 end

-- Concentric circles, vehicles tangent to the ring
function M.rings(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local rx, ry = lot.w * 0.5 - 0.55, lot.h * 0.5 - 0.55
	local k = 1
	while min(rx, ry) * k > 0.95 do
		local a0 = r:float() * 2 * PI
		follow(r, lot, opt, slots, curve(function(t)
			return cx + rx * k * cos(a0 + 2 * PI * t), cy + ry * k * sin(a0 + 2 * PI * t)
		end))
		k = k - 1.42 / min(rx, ry)
	end
	return slots
end

-- Rays from the bottom centre, vehicles pointing along the ray
function M.fan(r, lot, opt)
	local slots = {}
	local cx, cy = lot.w * 0.5, -1.4
	local rays = lot.w >= 13 and 11 or 9
	for i = 0, rays * 2 - 2 do
		local a = PI * (0.08 + 0.84 * i / (rays * 2 - 2))
		local d = i % 2 == 0 and 2.3 or lot.w * 0.5 + 0.4 -- half-rays fill the gaps far from the centre
		follow(r, lot, opt, slots, { { cx + cos(a) * d, cy + sin(a) * d }, { cx + cos(a) * lot.w * 1.3, cy + sin(a) * lot.w * 1.3 } })
	end
	return slots
end

-- One long spiral from the middle to the kerb
function M.spiral(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local rx, ry = lot.w * 0.5 - 0.6, lot.h * 0.5 - 0.6
	local turns = min(rx, ry) / 1.42
	local dir = r:float() < 0.5 and 1 or -1
	local a0 = r:float() * 2 * PI
	follow(r, lot, opt, slots, curve(function(t)
		local k = 0.12 + 0.88 * t
		local a = a0 + dir * 2 * PI * turns * k
		return cx + rx * k * cos(a), cy + ry * k * sin(a)
	end, floor(turns * 40)))
	return slots
end

-- Galaxy: curved arms that start in the middle
function M.galaxy(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local arms = min(lot.w, lot.h) >= 13 and 7 or 5
	local dir = r:float() < 0.5 and 1 or -1
	local rx, ry = lot.w * 0.5 - 0.4, lot.h * 0.5 - 0.4
	for i = 0, arms - 1 do
		local a0 = 2 * PI * i / arms
		follow(r, lot, opt, slots, curve(function(t)
			local k = 0.2 + 1.15 * t
			local a = a0 + dir * 1.9 * k
			return cx + rx * k * cos(a), cy + ry * k * sin(a)
		end, 40))
	end
	-- short arms between the long ones near the kerb
	for i = 0, arms - 1 do
		local a0 = 2 * PI * (i + 0.5) / arms
		follow(r, lot, opt, slots, curve(function(t)
			local k = 0.62 + 0.75 * t
			local a = a0 + dir * 1.9 * k
			return cx + rx * k * cos(a), cy + ry * k * sin(a)
		end, 30))
	end
	return slots
end

function M.heart(r, lot, opt)
	local slots = {}
	local cx = lot.w * 0.5
	local k = 1
	local R = min(lot.w / 2 - 0.55, (lot.h - 1.1) / 1.86)
	while R * k > 1.4 do
		follow(r, lot, opt, slots, curve(function(t)
			local a = PI + 2 * PI * t -- from the bottom tip
			local x = sin(a) ^ 3
			local y = (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)) / 16
			return cx + x * R * k, lot.h * 0.5 + (y + 0.14) * R * k * 1.02
		end, 90))
		k = k - 1.36 / R
	end
	return slots
end

-- Sun: rings of vehicles that point away from the middle
function M.sun(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local R = 0.9 + r:float() * 0.4
	local rmax = max(lot.w, lot.h) * 0.62
	local order = { "m", "s", "m", "l", "s", "m" }
	local i = r:int(1, 2)
	while R < rmax do
		local size = order[(i - 1) % #order + 1]
		local len = opt.sizes[size].len
		local n = floor(2 * PI * R / (1 + GAP * 1.5))
		n = max(4, min(n, 26))
		local a0 = r:float() * 2 * PI
		for k = 0, n - 1 do
			local a = a0 + 2 * PI * k / n
			local d = R + len * 0.5
			try_place(slots, lot, opt.sizes, cx + cos(a) * d, cy + sin(a) * d, a, size)
		end
		R = R + len + GAP * 2
		i = i + 1
	end
	return slots
end

-- Wheel: spokes inside, a closed rim outside
function M.wheel(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local rim = min(lot.w, lot.h) * 0.5 - 0.6
	for _, R in ipairs({ rim, rim - 1.4 }) do
		follow(r, lot, opt, slots, curve(function(t)
			local a = 2 * PI * t
			return cx + R * cos(a), cy + R * sin(a)
		end))
	end
	local room = rim - 1.4 - 0.65
	local n = room >= 4.4 and 8 or 6
	local a0 = r:float() * PI
	for k = 0, n - 1 do
		local a = a0 + 2 * PI * k / n
		local d = room
		while d > 1.5 do
			local size = (d >= 4 and r:float() < 0.6) and "m" or "s"
			local len = opt.sizes[size].len
			if d - len < 0.7 then break end
			try_place(slots, lot, opt.sizes, cx + cos(a) * (d - len * 0.5), cy + sin(a) * (d - len * 0.5), a, size)
			d = d - len - GAP
		end
	end
	return slots
end

-- Nested polygons: n corners, turned by `rot`, stretched to the lot
local function nested(r, lot, opt, n, rot, step, outer)
	local slots = {}
	local cx, cy = centre(lot)
	local ux, uy = 0, 0
	for i = 0, n - 1 do
		ux = max(ux, math.abs(cos(rot + 2 * PI * i / n)))
		uy = max(uy, math.abs(sin(rot + 2 * PI * i / n)))
	end
	local rx, ry = (lot.w * 0.5 - 0.55) / ux, (lot.h * 0.5 - 0.55) / uy
	local k = 1 + (outer or 0) * step / min(rx, ry) -- `outer` figures only show in the corners
	while min(rx, ry) * k > 1.5 do
		local pts = {}
		for i = 0, n - 1 do
			local a = rot + 2 * PI * i / n
			pts[#pts + 1] = { cx + rx * k * cos(a), cy + ry * k * sin(a) }
		end
		sides(r, lot, opt, slots, pts)
		k = k - step / min(rx, ry)
	end
	return slots
end

function M.diamond(r, lot, opt) return nested(r, lot, opt, 4, 0, 1.62, 3) end
function M.hexagon(r, lot, opt) return nested(r, lot, opt, 6, 0, 1.4, 1) end

-- Five rays: 3, 2 and 1 vehicles side by side
function M.star(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local reach = min(lot.w * 0.5 / 0.95, lot.h * 0.5 / 0.9) - 0.2
	local first = 1.75
	local room = reach - first
	-- row lengths that fill the ray
	local rows = room >= 8.6 and { "m", "m", "s" } or room >= 7.5 and { "m", "s", "s" } or room >= 6.4 and { "s", "s", "s" } or { "m", "s" }
	for i = 0, 4 do
		local a = PI * 0.5 + 2 * PI * i / 5
		local d = first
		for k, size in ipairs(rows) do
			local len = opt.sizes[size].len
			local n = #rows - k + 1
			for j = 1, n do
				local side = (j - (n + 1) * 0.5) * (1 + GAP)
				try_place(slots, lot, opt.sizes, cx + cos(a) * (d + len * 0.5) - sin(a) * side,
					cy - 0.03 * lot.h + sin(a) * (d + len * 0.5) + cos(a) * side, a, size)
			end
			d = d + len + GAP
		end
		-- a vehicle across the gap between two rays
		local b = a + PI / 5
		try_place(slots, lot, opt.sizes, cx + cos(b) * (first + 3.0), cy - 0.03 * lot.h + sin(b) * (first + 3.0), b + PI * 0.5, "s")
	end
	return slots
end

-- Rows of parallel waves
function M.waves(r, lot, opt)
	local slots = {}
	local amp, k = 0.75, 2 * PI / (lot.w * 0.52)
	local phase = r:float() * 2 * PI
	local rows = floor((lot.h - 1.1 - 2 * amp) / 1.42) + 1
	local y0 = lot.h * 0.5 - (rows - 1) * 0.71
	for i = 0, rows - 1 do
		follow(r, lot, opt, slots, curve(function(t)
			local x = 0.35 + (lot.w - 0.7) * t
			return x, y0 + i * 1.42 + amp * sin(x * k + phase)
		end, 60), { start = r:float() * 1.2 })
	end
	return slots
end

-- Arrowheads one behind another
function M.arrows(r, lot, opt)
	local slots = {}
	local cx = lot.w * 0.5
	local rise = lot.w * 0.30
	local y = 0.5 - rise
	while y < lot.h do
		for _, side in ipairs({ -1, 1 }) do
			local pts = { { cx + side * 0.55, y + rise }, { cx + side * (lot.w * 0.5 - 0.1), y } }
			follow(r, lot, opt, slots, pts, { start = r:float() * 0.5 })
		end
		y = y + 1.5
	end
	return slots
end

-- Slanted rows; every next row leans the other way
function M.herringbone(r, lot, opt)
	local slots = {}
	local lean = PI * 0.25
	local side = r:float() < 0.5 and 1 or -1
	local y = 0.15
	local order = { "m", "s", "m", "l" }
	local i = r:int(1, #order)
	while true do
		local size = order[(i - 1) % #order + 1]
		local rise = opt.sizes[size].len * cos(lean) + sin(lean)
		if y + rise > lot.h then
			if size == "s" then break end
			size, rise = "s", opt.sizes.s.len * cos(lean) + sin(lean)
			if y + rise > lot.h then break end
		end
		follow(r, lot, opt, slots, { { 0.1, y + rise * 0.5 }, { lot.w, y + rise * 0.5 } },
			{ across = true, lean = lean * side, size = size, start = 0.6 })
		y = y + rise + GAP
		side, i = -side, i + 1
	end
	return slots
end

-- A real car park: rows of parked vehicles with driveways between pairs of rows
function M.carpark(r, lot, opt)
	local slots = {}
	local y, k = 0.1, r:int(0, 1)
	local order = { "m", "m", "s", "l" }
	local i = r:int(1, #order)
	while true do
		local size = order[(i - 1) % #order + 1]
		local len = opt.sizes[size].len
		if y + len > lot.h then
			if y + opt.sizes.s.len > lot.h then break end
			size, len = "s", opt.sizes.s.len
		end
		follow(r, lot, opt, slots, { { 0.05, y + len * 0.5 }, { lot.w, y + len * 0.5 } }, { across = true, size = size })
		k = k + 1
		if k % 2 == 0 then
			-- the driveway: a few vehicles are queueing in it
			follow(r, lot, opt, slots, { { 0.3 + r:float() * 3, y + len + 0.72 }, { lot.w - 0.3, y + len + 0.72 } })
			y = y + len + 1.44
		else
			y = y + len + GAP
		end
		i = i + 1
	end
	return slots
end

-- Woven basket: blocks of parallel vehicles, every other block turned by 90 degrees
function M.basket(r, lot, opt)
	local slots = {}
	local cell = 3 * (1 + GAP)
	local nx, ny = floor((lot.w + 0.1) / cell), floor((lot.h + 0.1) / cell)
	local x0, y0 = (lot.w - nx * cell) * 0.5, (lot.h - ny * cell) * 0.5
	local odd = r:int(0, 1)
	for iy = 0, ny - 1 do
		for ix = 0, nx - 1 do
			local bx, by = x0 + (ix + 0.5) * cell, y0 + (iy + 0.5) * cell
			local turned = (ix + iy + odd) % 2 == 0
			for k = -1, 1 do
				local d = k * (1 + GAP)
				try_place(slots, lot, opt.sizes, bx + (turned and d or 0), by + (turned and 0 or d), turned and PI * 0.5 or 0, "m")
			end
		end
	end
	return slots
end

-- Four blocks around the middle, each turned after the previous one, like windmill sails
function M.windmill(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local turned = r:int(0, 1)
	for q = 0, 3 do
		local sx = (q == 0 or q == 3) and 1 or -1
		local sy = q < 2 and 1 or -1
		local vertical = (q + turned) % 2 == 0
		local along, across = vertical and lot.h * 0.5 or lot.w * 0.5, vertical and lot.w * 0.5 or lot.h * 0.5
		local d = 0.66
		while d + 0.5 <= across do
			local a, b
			if vertical then
				a, b = { cx + sx * d, cy + sy * 0.12 }, { cx + sx * d, cy + sy * along }
			else
				a, b = { cx + sx * 0.12, cy + sy * d }, { cx + sx * along, cy + sy * d }
			end
			follow(r, lot, opt, slots, { a, b })
			d = d + 1 + GAP
		end
	end
	return slots
end

-- Four small roundabouts, or two on a narrow lot
function M.clover(r, lot, opt)
	local slots = {}
	local R = min(lot.w, lot.h) * 0.25 - 0.1
	for _, qx in ipairs({ 0.25, 0.75 }) do
		for _, qy in ipairs({ 0.25, 0.75 }) do
			local cx, cy = lot.w * qx, lot.h * qy
			local ring = R - 0.45
			while ring > 0.9 do
				local a0 = r:float() * 2 * PI
				follow(r, lot, opt, slots, curve(function(t)
					return cx + ring * cos(a0 + 2 * PI * t), cy + ring * sin(a0 + 2 * PI * t)
				end, 40))
				ring = ring - 1.4
			end
		end
	end
	-- the spot in the middle and the gaps at the kerb
	for _, p in ipairs({ { 0.5, 0.5 }, { 0.5, 0.06 }, { 0.5, 0.94 }, { 0.05, 0.5 }, { 0.95, 0.5 } }) do
		try_place(slots, lot, opt.sizes, lot.w * p[1], lot.h * p[2], (p[1] == 0.5 and p[2] ~= 0.5) and PI * 0.5 or 0, "s")
	end
	return slots
end

-- Figure eight lying on its side: two big rings that meet in the middle
function M.eight(r, lot, opt)
	local slots = {}
	local R = min(lot.w * 0.25, lot.h * 0.5) - 0.3
	local ry = lot.h * 0.5 - 0.6
	for _, side in ipairs({ -1, 1 }) do
		local cx = lot.w * 0.5 + side * (lot.w * 0.25)
		local k = 1
		while R * k > 0.85 do
			local a0 = side < 0 and 0 or PI
			follow(r, lot, opt, slots, curve(function(t)
				return cx + (R - 0.3) * k * cos(a0 + 2 * PI * t), lot.h * 0.5 + ry * k * sin(a0 + 2 * PI * t)
			end, 60))
			k = k - 1.4 / (R - 0.3)
		end
	end
	return slots
end

-- Rainbow: arches over the bottom kerb
function M.rainbow(r, lot, opt)
	local slots = {}
	local cx = lot.w * 0.5
	local rx, ry = lot.w * 0.5 - 0.55, lot.h - 1.1
	local k = 1
	while rx * k > 1.2 do
		follow(r, lot, opt, slots, curve(function(t)
			local a = PI * (1 - t)
			return cx + rx * k * cos(a), 0.5 + ry * k * sin(a)
		end, 60))
		k = k - 1.42 / rx
	end
	return slots
end

-- Bow tie: arrowheads from both sides meet in the middle
function M.bowtie(r, lot, opt)
	local slots = {}
	local cx, cy = centre(lot)
	local run = lot.h * 0.36
	for _, side in ipairs({ -1, 1 }) do
		local x = cx + side * 0.75
		while math.abs(x - cx) - run < lot.w * 0.5 do
			for _, up in ipairs({ -1, 1 }) do
				follow(r, lot, opt, slots, { { x, cy + up * 0.55 }, { x + side * run, cy + up * (lot.h * 0.5 - 0.1) } },
					{ start = r:float() * 0.4 })
			end
			x = x + side * 1.55
		end
	end
	-- the triangles above and below the knot
	for _, up in ipairs({ -1, 1 }) do
		local y = lot.h * 0.5 - 0.6
		while y > 1.7 do
			local half = (y - 0.6) * run / (lot.h * 0.5) - 0.3
			follow(r, lot, opt, slots, { { cx - half, cy + up * y }, { cx + half, cy + up * y } })
			y = y - 1.12
		end
	end
	return slots
end

-- Zigzag columns
function M.zigzag(r, lot, opt)
	local slots = {}
	local leg = 3.3
	local dx = 1.5
	local x = -dx
	while x < lot.w do
		local pts, y, k = {}, 0.1, 0
		while y < lot.h + leg do
			pts[#pts + 1] = { x + (k % 2) * dx + 0.5, y }
			y, k = y + leg, k + 1
		end
		for i = 2, #pts do follow(r, lot, opt, slots, { pts[i - 1], pts[i] }, { size = r:float() < 0.75 and "m" or "s" }) end
		x = x + 1.32
	end
	return slots
end

M.NAMES = { "grid", "diagonal", "rings", "frames", "fan", "spiral", "galaxy", "heart", "sun", "wheel", "diamond",
	"hexagon", "star", "waves", "arrows", "herringbone", "carpark", "basket", "windmill", "clover", "eight", "rainbow",
	"bowtie", "zigzag" }

return M
