-- Passenger path: a polyline sampled once, queried by arc length from the boarding point (head).
-- The queue itself is just colours in rules state; this only turns "i-th in line" into x, y.
-- Pure math: tests/test_path.lua runs it without the engine.
local M = {}
M.__index = M

local atan2 = math.atan2 or math.atan

M.LANES = 3
local WIDTH = M.LANES + 0.6 -- walkway width in passenger sizes

-- points: { {x, y}, ... } from the tail end to the head (boarding point last)
function M.new(points)
	local self = setmetatable({ pts = points, cum = { 0 } }, M)
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		self.cum[i] = self.cum[i - 1] + math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
	end
	self.length = self.cum[#points]
	return self
end

function M:pos(s)
	if s <= 0 then return self.pts[1][1], self.pts[1][2] end
	if s >= self.length then return self.pts[#self.pts][1], self.pts[#self.pts][2] end
	local lo, hi = 1, #self.cum
	while hi - lo > 1 do
		local mid = math.floor((lo + hi) / 2)
		if self.cum[mid] < s then lo = mid else hi = mid end
	end
	local a, b = self.pts[lo], self.pts[hi]
	local seg = self.cum[hi] - self.cum[lo]
	local t = seg > 0 and (s - self.cum[lo]) / seg or 0
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
end

-- Direction of travel (towards the head) at arc length s, smoothed over `win`
function M:heading(s, win)
	win = win or 4
	local x0, y0 = self:pos(math.max(0, s - win))
	local x1, y1 = self:pos(math.min(self.length, s + win))
	return atan2(y1 - y0, x1 - x0)
end

-- Point `d` units back from the head. Returns x, y, angle of travel, on_path.
function M:at(d)
	local s = self.length - d
	if s <= 0 then
		local x0, y0 = self:pos(0)
		return x0, y0, self:heading(2), false
	end
	local x, y = self:pos(s)
	return x, y, self:heading(s, 8), true
end

-- Shapes: corner points of the walkway centre line in the unit square (0..1 is as far as the walkway
-- can go inside its zone), from the tail to the head. The head is always near the bottom, next to the bays.
-- r: how round the corners are (share of the inner height); narrow: no wider than this many heights.
M.SHAPES = {
	arch      = { r = 0.60, { 0.24, 0.30 }, { 0.24, 1 }, { 0.90, 1 }, { 0.90, 0 }, { 0.45, 0 } },
	horseshoe = { r = 0.60, { 0, 0 }, { 0, 1 }, { 1, 1 }, { 1, 0 }, { 0.40, 0 } },
	ring      = { r = 0.50, { 0.64, 0 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { 0, 0 }, { 0.40, 0 } },
	snake     = { r = 0.25, { 0, 1 }, { 1, 1 }, { 1, 0.5 }, { 0, 0.5 }, { 0, 0 }, { 0.72, 0 } },
	butterfly = { r = 0.42, { 0, 0 }, { 0, 1 }, { 0.36, 1 }, { 0.36, 0.45 }, { 0.64, 0.45 }, { 0.64, 1 }, { 1, 1 }, { 1, 0 }, { 0.55, 0 } },
	eight     = { r = 0.50, { 0.34, 0 }, { 0, 0 }, { 0, 1 }, { 0.36, 1 }, { 0.36, 0.5 }, { 0.64, 0.5 }, { 0.64, 1 }, { 1, 1 }, { 1, 0 }, { 0.62, 0 } },
	spiral    = { r = 0.50, { 0.30, 0.5 }, { 0.72, 0.5 }, { 0.72, 0 }, { 0, 0 }, { 0, 1 }, { 1, 1 }, { 1, 0 } },
	castle    = { r = 0.16, { 0, 0 }, { 0, 1 }, { 0.2, 1 }, { 0.2, 0.1 }, { 0.4, 0.1 }, { 0.4, 1 }, { 0.6, 1 }, { 0.6, 0.1 }, { 0.8, 0.1 }, { 0.8, 1 }, { 1, 1 }, { 1, 0 } },
	wave      = { r = 0.80, { 0, 0 }, { 0, 1 }, { 0.333, 1 }, { 0.333, 0 }, { 0.667, 0 }, { 0.667, 1 }, { 1, 1 }, { 1, 0 } },
	zigzag    = { r = 0.10, { 0, 1 }, { 0.2, 0 }, { 0.4, 1 }, { 0.6, 0 }, { 0.8, 1 }, { 1, 0 } },
	omega     = { r = 0.40, { 0, 0 }, { 0.30, 0 }, { 0.30, 0.40 }, { 0.06, 0.52 }, { 0.06, 1 }, { 0.94, 1 }, { 0.94, 0.52 }, { 0.70, 0.40 }, { 0.70, 0 }, { 1, 0 } },
	stairs    = { r = 0.22, { 0.34, 0 }, { 0, 0 }, { 0, 1 }, { 0.5, 1 }, { 0.5, 0.5 }, { 1, 0.5 }, { 1, 0 }, { 0.62, 0 } },
	heart     = { r = 0.30, narrow = 1.75, { 0.66, 0.05 }, { 1, 0.52 }, { 1, 1 }, { 0.68, 1 }, { 0.5, 0.60 }, { 0.32, 1 }, { 0, 1 }, { 0, 0.52 }, { 0.42, 0 } },
}

-- What a level gets: a cycle, the second time round every shape is mirrored
M.CYCLE = { "horseshoe", "snake", "ring", "heart", "wave", "butterfly", "spiral", "zigzag", "eight", "omega", "castle", "stairs" }

function M.shape_for(level, queue_len)
	if queue_len <= 34 then return "arch", level % 2 == 0 end
	local k = level - 1
	return M.CYCLE[k % #M.CYCLE + 1], math.floor(k / #M.CYCLE) % 2 == 1
end

-- Rounds the corners of a polyline with arcs of radius r (less where the sides are short)
local function round_corners(pts, r)
	local out = { pts[1] }
	for i = 2, #pts - 1 do
		local a, b, c = pts[i - 1], pts[i], pts[i + 1]
		local ax, ay, cx, cy = a[1] - b[1], a[2] - b[2], c[1] - b[1], c[2] - b[2]
		local la, lc = math.sqrt(ax * ax + ay * ay), math.sqrt(cx * cx + cy * cy)
		ax, ay, cx, cy = ax / la, ay / la, cx / lc, cy / lc
		local half = math.acos(math.max(-1, math.min(1, ax * cx + ay * cy))) * 0.5
		local cut = math.min(r / math.tan(half), la * (i == 2 and 1 or 0.5), lc * (i == #pts - 1 and 1 or 0.5))
		local rr = cut * math.tan(half)
		local mx, my = ax + cx, ay + cy
		local ml = math.sqrt(mx * mx + my * my)
		if ml < 1e-6 then
			out[#out + 1] = b
		else
			local k = rr / math.sin(half) / ml
			local ox, oy = b[1] + mx * k, b[2] + my * k
			local a0 = atan2(b[2] + ay * cut - oy, b[1] + ax * cut - ox)
			local a1 = atan2(b[2] + cy * cut - oy, b[1] + cx * cut - ox)
			local da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
			local n = math.max(4, math.ceil(math.abs(da) / 0.14))
			for j = 0, n do
				local t = a0 + da * j / n
				out[#out + 1] = { ox + math.cos(t) * rr, oy + math.sin(t) * rr }
			end
		end
	end
	out[#out + 1] = pts[#pts]
	return out
end

-- Does the walkway stay clear of itself and bend no tighter than its own half width?
local function is_clear(path, width)
	local n = math.max(24, math.min(150, math.floor(path.length / (width * 0.2))))
	local ds = path.length / n
	local xs, ys, as = {}, {}, {}
	for i = 0, n do
		xs[i], ys[i] = path:pos(i * ds)
		as[i] = path:heading(i * ds, ds)
	end
	local gap = math.ceil(width * 1.75 / ds)
	local min2 = (width * 1.05) ^ 2
	for i = 0, n do
		if i > 0 then
			local turn = math.abs((as[i] - as[i - 1] + math.pi) % (2 * math.pi) - math.pi)
			if turn > ds / (width * 0.47) then return false end
		end
		for j = i + gap, n do
			if (xs[i] - xs[j]) ^ 2 + (ys[i] - ys[j]) ^ 2 < min2 then return false end
		end
	end
	return true
end
M.is_clear = is_clear

-- Shape fitted into a pixel rect: path, passenger size, walkway width. The walkway gets as wide as the
-- shape allows, so a long winding queue is made of smaller people than a simple arch.
function M.fit(shape, r, mirror)
	local def = M.SHAPES[shape] or M.SHAPES.horseshoe
	local base = math.min(r.w * 0.044, r.h * 0.28 / WIDTH)
	local path, size, width
	for step = 0, 11 do
		size = base * (1.06 - step * 0.045)
		width = size * WIDTH
		local x, y, w, h = r.x + width * 0.5, r.y + width * 0.5, r.w - width, r.h - width
		if def.narrow and w > h * def.narrow then
			x, w = x + (w - h * def.narrow) * 0.5, h * def.narrow
		end
		local pts = {}
		for i, q in ipairs(def) do pts[i] = { x + q[1] * w, y + q[2] * h } end
		pts = round_corners(pts, math.max(def.r * h, width * 0.52))
		if mirror then
			for _, p in ipairs(pts) do p[1] = 2 * r.x + r.w - p[1] end
		end
		path = M.new(pts)
		if is_clear(path, width) then break end
	end
	return path, size, width
end

return M
