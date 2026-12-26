-- Where the trees, benches and pumpkins stand. Pure: the views create the objects.
-- Every candidate point knows how far it is from anything it must not touch: walkway, roads, lot, bays,
-- the header and the buttons. The biggest pocket gets the centrepiece of the location, then the rest is
-- filled so that props hug the edges and the middle stays airy.
local M = {}

local function box_distance(x, y, b) -- b = {x0, y0, x1, y1}; negative inside
	local dx = math.max(b[1] - x, x - b[3])
	local dy = math.max(b[2] - y, y - b[4])
	if dx > 0 and dy > 0 then return math.sqrt(dx * dx + dy * dy) end
	return math.max(dx, dy)
end

-- o = { theme, unit (pixels per model unit), view = {x0, y0, x1, y1}, boxes = { {x0, y0, x1, y1}, ... },
--       path, half (half width of the walkway), rnd = function() -> 0..1, amount = 0..1 }
function M.place(o)
	local u, rnd = o.unit, o.rnd
	local step = u * 0.42
	local pts = {}
	local px, py, pn = {}, {}, 0
	if o.path then
		pn = math.ceil(o.path.length / (o.half * 0.6))
		for i = 0, pn do px[i], py[i] = o.path:pos(o.path.length * i / pn) end
	end
	local function free(x, y)
		local d = u * 4
		for _, b in ipairs(o.boxes) do
			d = math.min(d, box_distance(x, y, b))
			if d < 0 then return d end
		end
		local best = math.huge
		for i = 0, pn do
			if px[i] then best = math.min(best, (px[i] - x) ^ 2 + (py[i] - y) ^ 2) end
		end
		return math.min(d, math.sqrt(best) - o.half)
	end
	local v = o.view
	for y = v[2], v[4], step do
		for x = v[1], v[3], step do
			local ax, ay = x + (rnd() - 0.5) * step * 0.8, y + (rnd() - 0.5) * step * 0.8
			local d = free(ax, ay)
			if d > u * 0.12 then
				-- the middle of the picture counts for the centrepiece, not a point outside the window
				local inside = math.min(ax - v[1], v[3] - ax, ay - v[2], v[4] - ay)
				pts[#pts + 1] = { ax, ay, d, math.min(d, inside) }
			end
		end
	end

	local out, taken = {}, {}
	local function put(def, p, s)
		local tint = def.tint and def.tint[math.floor(rnd() * #def.tint) + 1] or nil
		local rot = def.face and (rnd() - 0.5) * 24 or rnd() * 360
		out[#out + 1] = { model = def[1], x = p[1], y = p[2], s = s * u, rot = rot, tint = tint, glow = def.glow, h = (def.h or 1) * s * u }
		taken[def] = (taken[def] or 0) + 1
		local r = def.r * s * u
		for _, q in ipairs(pts) do
			q[3] = math.min(q[3], math.sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2) - r)
		end
	end

	local best
	for _, p in ipairs(pts) do
		if not best or p[4] > best[4] then best = p end
	end
	-- one of the centrepieces, chosen by the level; a smaller one when the pocket is tight
	local n, first = #o.theme.center, math.floor(rnd() * #o.theme.center)
	for k = 0, best and n - 1 or -1 do
		local c = o.theme.center[(first + k) % n + 1]
		local s = math.min(c.s, best[4] * 0.95 / (c.r * u))
		if s > c.s * 0.5 then
			put(c, best, s)
			break
		end
	end

	local total = 0
	for _, d in ipairs(o.theme.decor) do total = total + d.w end
	local limit = math.floor((o.amount or 1) * 46)
	for _ = 1, limit * 3 do
		if #out >= limit then break end
		local k, def = rnd() * total, nil
		for _, d in ipairs(o.theme.decor) do
			def = d
			k = k - d.w
			if k <= 0 then break end
		end
		if (taken[def] or 0) < (def.max or 99) then
			local s = def.s[1] + (def.s[2] - def.s[1]) * rnd()
			local need = def.r * s * u + u * 0.05
			-- tall props lean over what is behind them on the screen: they want room above too
			local up = (def.h or 0) * s * u * 0.34
			local pick, score
			for _ = 1, 26 do
				local p = pts[math.floor(rnd() * #pts) + 1]
				if p and p[3] >= need then
					local e = p[3] - need + rnd() * u * 0.5
					if (not score or e < score) and (up < u * 0.25 or free(p[1], p[2] + up) > need * 0.35) then pick, score = p, e end
				end
			end
			if pick then put(def, pick, s) end
		end
	end
	return out
end

return M
