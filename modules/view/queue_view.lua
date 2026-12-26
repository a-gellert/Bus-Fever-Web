-- The crowd: a paved walkway in one of the shapes of path_loop, people three abreast coloured from the
-- queue, and a sign at its head with the number of people left. On boarding the crowd slides forward.
local path_loop = require("modules.view.path_loop")
local ribbon = require("modules.view.ribbon")
local palette = require("modules.view.palette")
local juice = require("modules.view.juice")
local tile = require("modules.view.tile")
local camera3d = require("modules.view.camera3d")

local M = {}
M.__index = M

M.VARIANTS = 5
local LANES = path_loop.LANES
local WALKWAY = "/walkway#mesh"

function M.factory(i)
	return "/level#passenger_" .. ((i - 1) % M.VARIANTS + 1) .. "_factory"
end

-- shape, mirror: see path_loop.shape_for; o.photo hides the number
function M.new(st, L, shape, mirror, theme, o)
	local self = setmetatable({ st = st, shape = shape, mirror = mirror, theme = theme, photo = o and o.photo,
		pool = {}, tints = {}, offset = 0, time = 0 }, M)
	self.board = tile.new(24, "ui_card", "overlay")
	self.icon = tile.new(25, "icon_person", "overlay")
	self.number = tile.new(25, nil, "overlay")
	self:relayout(L)
	return self
end

local function rgb(s)
	local c = palette.hex(s)
	return { c.x, c.y, c.z }
end

function M:relayout(L)
	self.L = L
	self.path, self.size, self.width = path_loop.fit(self.shape, L.loop, self.mirror)
	self.row_step = self.size * 1.25
	self.rows = math.floor(self.path.length / self.row_step)
	local w = self.theme.walk
	local mesh = ribbon.build(self.path, self.width, self.row_step, { rgb(w[1]), rgb(w[2]), rgb(w[3]), rgb(w[4]) })
	ribbon.show(WALKWAY, mesh)
	self.floor = mesh.floor
	-- one object per place on the walkway and one spare row; an object keeps its passenger until they board
	local want = (self.rows + 1) * LANES
	while #self.pool < want do
		self.pool[#self.pool + 1] = factory.create(M.factory(#self.pool + 1), vmath.vector3(0, 0, -9999))
	end
	while #self.pool > want do go.delete(table.remove(self.pool)) end
	self.tints, self.parked = {}, {}
	-- the sign stands past the head, over the road side
	local hx, hy, ha = self.path:at(0)
	local s = math.max(30, self.size * 2.3)
	local r = L.loop
	local x = hx + math.cos(ha) * (self.width * 0.55 + s * 0.42)
	local y = hy + math.sin(ha) * (self.width * 0.55 + s * 0.42)
	x = math.max(r.x + s * 0.5, math.min(r.x + r.w - s * 0.5, x))
	y = math.max(r.y + s * 0.1, y)
	self.sign = { x = x, y = y, s = s }
	self.count = nil
	self:paint_sign()
end

function M:paint_sign()
	local left = #self.st.queue - self.st.head + 1
	if left == self.count then return end
	local first = self.count == nil
	self.count = left
	local g = self.sign
	local text = (not self.hidden and not self.photo and left > 0) and tostring(left) or ""
	local z = self.size * 1.5
	-- pictures are sorted by distance to the tilted camera: lift them clear of the board, then move them
	-- down by what the lift has shifted them on the screen
	local lift, w, h = g.s * 0.4, self.L.w, self.L.h
	local zi = z + lift
	local _, s0 = camera3d.world_to_screen(w, h, g.x, g.y, z)
	local _, s1 = camera3d.world_to_screen(w, h, g.x, g.y, zi)
	local _, s2 = camera3d.world_to_screen(w, h, g.x, g.y + lift, z)
	local gy = g.y - lift * (s1 - s0) / (s2 - s0)
	tile.set(self.board, { x = g.x, y = g.y, z = z, w = g.s, h = g.s * 1.12, tint = palette.WHITE })
	tile.set(self.icon, { x = g.x, y = gy + (text ~= "" and g.s * 0.21 or g.s * 0.04), z = zi,
		w = text ~= "" and g.s * 0.48 or g.s * 0.72, h = text ~= "" and g.s * 0.48 or g.s * 0.72, tint = palette.WHITE })
	tile.set(self.number, { x = g.x, y = gy - g.s * 0.20, z = zi, text = text, text_px = g.s * 0.44, text_color = palette.WHITE })
	tile.show(self.board, not self.hidden)
	tile.show(self.icon, not self.hidden)
	if not first and left % 10 == 0 then juice.pop(self.board.id, 1) end
end

-- i-th passenger from the head (0-based) -> x, y, angle, on_path, distance from the head
function M:slot_pos(i)
	local row = math.floor(i / LANES)
	local lane = i % LANES - (LANES - 1) * 0.5
	local d = row * self.row_step + self.size * 0.55 + self.offset * self.row_step / LANES
	local x, y, a, on = self.path:at(d)
	local nx, ny = -math.sin(a), math.cos(a)
	return x + nx * lane * self.size * 0.90, y + ny * lane * self.size * 0.90, a, on, d
end

function M:on_board()
	self.offset = self.offset + 1
end

function M:set_counter_visible(v)
	self.hidden = not v
	self.count = nil
	self:paint_sign()
end

function M:update(dt)
	self.offset = self.offset * math.exp(-dt * 15)
	if self.offset < 0.01 then self.offset = 0 end
	self.time = self.time + dt
	local st, n = self.st, #self.pool

	local px, py, pa, pk = {}, {}, {}, {}
	for i = 1, n do
		if st.queue[st.head + i - 1] then
			local x, y, a, on, d = self:slot_pos(i - 1)
			if on then
				px[i], py[i], pa[i] = x, y, a
				-- people walk in at the tail: small at first
				pk[i] = math.min(1, math.max(0.05, (self.path.length - d) / (self.row_step * 1.5)))
			end
		end
	end

	-- on the inside of a bend neighbours would stand in each other: push them apart
	local min_d = self.size * 0.88
	for _ = 1, 2 do
		for i = 1, n do
			if px[i] then
				for j = i + 1, math.min(n, i + 8) do
					if px[j] then
						local dx, dy = px[j] - px[i], py[j] - py[i]
						local d2 = dx * dx + dy * dy
						if d2 < min_d * min_d and d2 > 0.001 then
							local d = math.sqrt(d2)
							local push = (min_d - d) * 0.5 / d
							px[i], py[i] = px[i] - dx * push, py[i] - dy * push
							px[j], py[j] = px[j] + dx * push, py[j] + dy * push
						end
					end
				end
			end
		end
	end

	local s = self.size * 1.28
	local bob = self.size * 0.20
	for i = 1, n do
		local q = st.head + i - 1
		local k = (q - 1) % n + 1 -- the object that belongs to this passenger
		local id = self.pool[k]
		if px[i] then
			self.parked[k] = nil
			local near = i <= LANES * 2
			local hop = math.abs(math.sin(self.time * (near and 7 or 4.2) + k * 0.7)) * bob * (near and 1.5 or 0.8)
			go.set_position(vmath.vector3(px[i], py[i], self.floor + hop), id)
			go.set(id, "euler.z", math.deg(pa[i]) + math.sin(self.time * 1.7 + k * 1.9) * 12)
			go.set_scale(s * pk[i], id)
			local c = st.queue[q]
			if self.tints[k] ~= c then
				self.tints[k] = c
				go.set(msg.url(nil, id, "model"), "tint", palette.of(c))
			end
		elseif not self.parked[k] then
			self.parked[k] = true
			go.set_position(vmath.vector3(-9999, -9999, -500), id)
		end
	end
	self:paint_sign()
end

-- Where passenger number `q` of the queue leaves from (they have just been taken off its head)
-- and the factory of their figure
function M:head_pos(q)
	local x, y = self:slot_pos(0)
	return vmath.vector3(x, y, self.size * 0.35), M.factory((q - 1) % #self.pool + 1)
end

function M:delete()
	for _, id in ipairs(self.pool) do go.delete(id) end
	tile.delete(self.board)
	tile.delete(self.icon)
	tile.delete(self.number)
	self.pool = {}
end

return M
