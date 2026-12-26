-- What drifts in the air of a location: leaves, petals, snow, fireflies.
local tile = require("modules.view.tile")
local palette = require("modules.view.palette")

local M = {}
M.__index = M

local function rnd(a, b) return a + (b - a) * math.random() end

function M.new(theme, L)
	local self = setmetatable({ def = theme.air, L = L, list = {}, time = 0 }, M)
	local d = self.def
	for i = 1, d.n do
		local t = tile.new(0, d[1], "overlay")
		self.list[i] = { t = t, x = rnd(-0.05, 1.05) * L.w, y = rnd(-0.05, 1.1) * L.h, z = rnd(1.5, 5), a = rnd(0, 360), k = rnd(0.7, 1.3), p = rnd(0, 6.28) }
		local c = palette.hex(d[2][(i - 1) % #d[2] + 1], theme.dark and 0.75 or 0.9)
		go.set(t.sprite, "tint", c)
	end
	self:relayout(L)
	return self
end

function M:relayout(L)
	self.L = L
	for _, o in ipairs(self.list) do
		o.x, o.y = o.x / math.max(1, self.w or L.w) * L.w, o.y / math.max(1, self.h or L.h) * L.h
		local s = self.def.size * L.base * o.k
		tile.set(o.t, { x = o.x, y = o.y, z = o.z * L.base, w = s, h = s })
	end
	self.w, self.h = L.w, L.h
end

function M:update(dt)
	self.time = self.time + dt
	local d, L = self.def, self.L
	local w, h, b = L.w, L.h, L.base
	for _, o in ipairs(self.list) do
		local sway = math.sin(self.time * 1.3 * o.k + o.p)
		o.x = o.x + (d.drift + sway * 0.6) * b * dt * o.k
		o.y = o.y - d.fall * b * dt * o.k
		if o.x > w * 1.08 then o.x = -w * 0.08 end
		if o.y < -h * 0.08 then o.y = h * 1.12 elseif o.y > h * 1.14 then o.y = -h * 0.06 end
		go.set_position(vmath.vector3(o.x, o.y, o.z * b), o.t.id)
		go.set(o.t.id, "euler.z", o.a + self.time * 40 * o.k + sway * 40)
	end
end

function M:delete()
	for _, o in ipairs(self.list) do tile.delete(o.t) end
	self.list = {}
end

return M
