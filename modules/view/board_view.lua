-- The place on screen: ground, roads, lot, waiting spots, garages, road blocks, decor and vehicles;
-- turns sim events into animations. Vehicles are visual only (no scripts), this module owns their objects.
local config = require("modules.config")
local layout = require("modules.view.layout")
local palette = require("modules.view.palette")
local juice = require("modules.view.juice")
local audio = require("modules.view.audio")
local geometry = require("modules.sim.geometry")
local rules = require("modules.sim.rules")
local tile = require("modules.view.tile")
local route = require("modules.view.route")
local camera3d = require("modules.view.camera3d")
local decor = require("modules.view.decor")
local ambient = require("modules.view.ambient")

local M = {}
M.__index = M

local GROUND = "/ground#model"
local SUN = vmath.normalize(vmath.vector3(-0.46, -0.30, 0.84))
local Z_GROUND = 0.0
local ROOF_PX = 128 -- arrow picture
-- height of the roof and where the driving sign sits along the vehicle (free of hatches), lot units
local ROOF_Z = { s = 0.83, m = 0.85, l = 0.87, limo = 0.65, xl = 0.91 }
local SIGN_X = { s = 0.12, m = 0.12, l = -0.10, limo = -0.18, xl = 0.10 }

local function url(id, comp) return msg.url(nil, id, comp) end

-- o.path / o.half: the walkway, so that decor keeps away from it; o.photo: no letters and digits anywhere
function M.new(st, L, theme, o)
	local self = setmetatable({
		st = st, L = L, theme = theme, opts = o or {}, buses = {}, bays = {}, bay_marks = {},
		garages = {}, garage_labels = {}, garage_chips = {}, blocks = {}, spots = {}, props = {}, glows = {},
		movers = {}, labels = not (o and o.photo), time = 0,
	}, M)
	for i, bay in ipairs(st.bays) do
		self.bays[i] = tile.new(0, "slot")
		self.bay_marks[i] = tile.new(1, bay.kind == "vip" and "icon_crown" or "icon_plus")
	end
	for i, g in ipairs(st.garages) do
		self.garages[i] = factory.create("/level#garage_factory")
		self.garage_labels[i] = tile.new(30, nil, "overlay")
		self.garage_chips[i] = {}
		for k = 1, g.belt and 3 or 0 do self.garage_chips[i][k] = tile.new(30, "ui_badge", "overlay") end
	end
	for i, b in ipairs(st.barriers) do
		self.blocks[i] = {}
		for k = 1, math.max(1, math.floor(b.len + 0.5)) do
			local id = factory.create("/level#" .. theme.block .. "_factory")
			if theme.block_tint then go.set(url(id, "model"), "tint", palette.hex(theme.block_tint)) end
			self.blocks[i][k] = id
		end
	end
	-- a painted parking spot under everything that starts on the lot
	for _, id in ipairs(st.order) do
		local b = st.buses[id].box
		self.spots[#self.spots + 1] = { t = tile.new(0, "spot"), x = b.x, y = b.y, len = config.SIZES[st.buses[id].size].len, a = math.deg(b.angle) }
		self:spawn(id)
	end
	self.air = ambient.new(theme, L)
	self:paint_theme()
	self:relayout(L)
	-- level start: vehicles pop in one after another
	for i, id in ipairs(st.order) do
		local root = self.buses[id].root
		go.set_scale(0.01, root)
		go.animate(root, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(1, 1, 1), go.EASING_OUTBACK, 0.3, math.min(0.6, i * 0.02))
	end
	return self
end

-- Colours and light of the location
function M:paint_theme()
	local t, hex = self.theme, palette.hex
	local function set(name, v) go.set(GROUND, name, v) end
	set("ground_a", hex(t.ground[1])); set("ground_b", hex(t.ground[2]))
	set("speck_a", hex(t.speck[1], t.speck.density)); set("speck_b", hex(t.speck[2], t.speck.stretch))
	set("road", hex(t.road)); set("road_edge", hex(t.edge)); set("road_line", hex(t.line, 0.55))
	set("lot_a", hex(t.lot[1])); set("lot_b", hex(t.lot[2])); set("lot_line", hex(t.lot[3]))
	if t.water then set("water_color", hex(t.water)) end
	msg.post("@render:", "theme", {
		sun_dir = vmath.vector4(SUN.x, SUN.y, SUN.z, 0),
		sun_color = hex(t.sun[1]), sky_color = hex(t.sun[2]), bounce_color = hex(t.sun[3]),
		shadow_color = t.dark and vmath.vector4(0.02, 0.03, 0.12, 0.42) or vmath.vector4(0.06, 0.09, 0.24, 0.30),
		clear_color = hex(t.ground[1]),
	})
end

function M:spawn(id)
	local bus = self.st.buses[id]
	local ids = collectionfactory.create("/level#bus_" .. bus.size .. "_factory", vmath.vector3(0, 0, Z_GROUND))
	local v = {
		root = ids[hash("/root")],
		body = ids[hash("/body")],
		mesh = ids[hash("/mesh")],
		top = ids[hash("/top")],
		badge = ids[hash("/badge")],
	}
	self.buses[id] = v
	sprite.play_flipbook(url(v.top, "roof"), bus.turning and "turn" or "arrow")
	self:paint(id)
	return v
end

function M:paint(id)
	local bus, v = self.st.buses[id], self.buses[id]
	if not v then return end
	go.set(url(v.mesh, "model"), "tint", bus.hidden and palette.HIDDEN or palette.of(bus.color))
	go.set(url(v.top, "roof"), "tint", vmath.vector4(1, 1, 1, bus.hidden and 0 or 1))
	local text = ""
	if bus.hidden then text = "?"
	elseif bus.state ~= "lot" and bus.left > 0 then text = tostring(bus.left) end
	go.set(url(v.badge, "count"), "text", self.labels and text or "")
	go.set(url(v.badge, "count"), "color", bus.hidden and palette.HIDDEN_MARK or palette.WHITE)
end

-- Where a bus stands for its current state (pixels, degrees, lot unit used for its size)
function M:pose(id)
	local bus, L = self.st.buses[id], self.L
	if bus.state == "lot" then
		local x, y = layout.lot_to_world(L, bus.box.x, bus.box.y)
		return vmath.vector3(x, y, Z_GROUND), math.deg(bus.box.angle), L.unit
	end
	local p = L.bay_pos[bus.bay]
	return vmath.vector3(p.x, p.y, Z_GROUND), 90, L.bay_unit
end

local function set_heights(v, size, u)
	local roof = ROOF_Z[size] * u
	go.set_position(vmath.vector3(SIGN_X[size] * u, 0, roof + 1.5), v.top)
	go.set_position(vmath.vector3(0, 0, roof + 2), v.badge)
end

local function set_size(self, id, u)
	local v, bus = self.buses[id], self.st.buses[id]
	go.set_scale(vmath.vector3(u, u, u), v.mesh)
	set_heights(v, bus.size, u)
	local a = u * 0.66 / ROOF_PX
	go.cancel_animations(url(v.top, "roof"), "scale")
	go.set(url(v.top, "roof"), "scale", vmath.vector3(a, a, 1))
	v.roof_scale, v.free = a, nil -- mark_free re-applies the pulse
	local s = math.max(tile.MIN_TEXT, bus.hidden and u * 0.85 or u * 0.72) / 40
	go.set(url(v.badge, "count"), "scale", vmath.vector3(s, s, 1))
end

local function place(self, id)
	local v = self.buses[id]
	self.movers[id] = nil
	go.cancel_animations(v.mesh, "scale")
	local pos, deg, u = self:pose(id)
	go.cancel_animations(v.root, "position")
	go.cancel_animations(v.body, "euler.z")
	go.set_position(pos, v.root)
	go.set(v.body, "euler.z", deg)
	set_size(self, id, u)
end

local BAY_LOOK = { vip = "slot_vip", locked = "slot_locked" }

function M:paint_bays()
	local L = self.L
	for i, bay in ipairs(self.st.bays) do
		local p = L.bay_pos[i]
		local w, h = math.min(L.slot_w * 0.92, L.bay_unit * 1.5), L.bay_unit * (L.max_bus_len + 0.30)
		tile.set(self.bays[i], { x = p.x, y = p.y, w = w, h = h, anim = BAY_LOOK[bay.kind] or "slot", tint = palette.WHITE })
		local m = self.bay_marks[i]
		local s = math.min(w * 0.72, h * 0.34)
		tile.set(m, { x = p.x, y = p.y, w = s, h = s, tint = bay.kind == "locked" and palette.hex("5ef08a") or palette.WHITE })
		tile.show(m, bay.kind == "locked" or bay.kind == "vip")
	end
end

-- Garage: the roof has the colour of the next vehicle, the number is how many are inside.
-- An open garage ("belt") also shows the three after it as chips.
function M:paint_garages()
	local L = self.L
	for i, g in ipairs(self.st.garages) do
		local x, y = layout.lot_to_world(L, g.x, g.y)
		local gid = self.garages[i]
		local count, u = #g.queue, L.unit
		local nxt = g.queue[1]
		go.set_position(vmath.vector3(x, y, 0), gid)
		go.set(gid, "euler.z", math.deg(g.angle))
		go.set_scale(vmath.vector3(g.len * u / 1.03, g.wid * u / 1.05, u), gid)
		go.set(url(gid, "model"), "tint", nxt and (nxt.hidden and palette.HIDDEN or palette.of(nxt.color)) or palette.BUTTON_OFF)
		local chips = self.garage_chips[i]
		tile.set(self.garage_labels[i], { x = x, y = y - (#chips > 0 and u * 0.14 or 0), z = u * 1.02,
			text = (self.labels and count > 0) and tostring(count) or "", text_px = u * 0.62, text_color = palette.WHITE })
		for k, chip in ipairs(chips) do
			local spec = g.queue[k + 1]
			local s = u * 0.25
			tile.set(chip, { x = x + (k - 2) * s * 1.15, y = y + u * 0.26, z = u * 1.02, w = s, h = s,
				tint = spec and (spec.hidden and palette.HIDDEN or palette.of(spec.color)) or palette.WHITE })
			tile.show(chip, spec ~= nil)
		end
	end
end

function M:paint_blocks()
	local L = self.L
	for i, b in ipairs(self.st.barriers) do
		local n = #self.blocks[i]
		local dx, dy = math.cos(b.angle), math.sin(b.angle)
		for k, id in ipairs(self.blocks[i]) do
			local d = ((k - 0.5) / n - 0.5) * b.len
			local x, y = layout.lot_to_world(L, b.x + dx * d, b.y + dy * d)
			go.set_position(vmath.vector3(x, y, 0), id)
			go.set(id, "euler.z", math.deg(b.angle))
			go.set_scale(vmath.vector3(b.len / n * L.unit, math.min(1.4, b.wid / 0.46) * L.unit, L.unit), id)
		end
	end
end

local function clear_props(self)
	for _, id in ipairs(self.props) do
		if go.exists(id) then go.delete(id) end
	end
	for _, t in ipairs(self.glows) do tile.delete(t) end
	self.props, self.glows = {}, {}
end

-- A window rectangle as a box on the ground
local function ground_box(L, x0, y0, x1, y1)
	local ax, ay = camera3d.screen_to_plane(L.w, L.h, x0, y0, 0)
	local bx, by = camera3d.screen_to_plane(L.w, L.h, x1, y1, 0)
	local cx = camera3d.screen_to_plane(L.w, L.h, x0, y1, 0)
	local dx = camera3d.screen_to_plane(L.w, L.h, x1, y1, 0)
	return { math.min(ax, cx), ay, math.max(bx, dx), by }
end

function M:paint_decor()
	clear_props(self)
	local L, t = self.L, self.theme
	local m, e = L.road_margin + L.base * 0.12, L.base * 0.12
	local lot, band = L.lot_box, L.band
	local boxes = {
		{ lot[1] - m, lot[2] - m, lot[3] + m, lot[4] + m },
		{ band[1], band[2] - e, band[3], band[4] + e },
		ground_box(L, L.header.x, L.header.y - e, L.header.x + L.header.w, L.h * 1.2),
		ground_box(L, L.buttons.x - e, 0, L.buttons.x + L.buttons.w + e, L.buttons.y + L.buttons.h + e),
	}
	local sign = self.opts.sign and self.opts.sign()
	if sign then boxes[#boxes + 1] = { sign.x - sign.s * 0.5, sign.y - sign.s * 0.9, sign.x + sign.s * 0.5, sign.y + sign.s * 0.4 } end
	if t.water then
		boxes[#boxes + 1] = L.portrait and { -L.w * 2, L.water_d - L.base * 0.6, L.w * 3, L.h * 3 }
			or { L.water_d - L.base * 0.6, -L.h * 2, L.w * 4, L.h * 3 }
	end
	local seed = self.opts.seed or 1 -- the same level always looks the same
	local function rnd()
		seed = (seed * 16807.0) % 2147483647
		return seed / 2147483647
	end
	for _ = 1, 5 do rnd() end
	local list = decor.place({ theme = t, unit = L.base, view = ground_box(L, -L.base * 0.5, -L.base, L.w + L.base * 0.5, L.h + L.base * 0.5),
		boxes = boxes, path = self.opts.path and self.opts.path(), half = (self.opts.width and self.opts.width() or 0) * 0.5, rnd = rnd })
	for i, p in ipairs(list) do
		local id = factory.create("/level#" .. p.model .. "_factory", vmath.vector3(p.x, p.y, 0))
		go.set_scale(vmath.vector3(p.s, p.s, p.s), id)
		go.set(id, "euler.z", p.rot)
		go.set(url(id, "model"), "tint", palette.hex(p.tint or "ffffff", 0.22)) -- alpha: hardly any gloss
		self.props[i] = id
		if p.glow then
			local s = L.base * 4.2
			local g = tile.new(0.5, "glow")
			tile.set(g, { x = p.x, y = p.y, w = s, h = s, tint = palette.hex(p.glow, 0.42) })
			self.glows[#self.glows + 1] = g
		end
	end
end

function M:relayout(L)
	self.L = L
	local t, b = self.theme, L.base
	local lot, band = L.lot_box, L.band
	local function set(name, x, y, z, w) go.set(GROUND, name, vmath.vector4(x, y, z, w)) end
	go.set_position(vmath.vector3(L.w * 0.5, L.h * 0.5, 0), "/ground")
	go.set_scale(vmath.vector3(L.w * 3, L.h * 3, 1), "/ground")
	set("pattern", t.pattern[1] * b, t.pattern[2], t.pattern[3] * b, t.pattern[4])
	set("pattern2", t.tiles[1] * b, t.tiles[2], t.speck.cell * b, t.speck.r * b)
	set("lot", (lot[1] + lot[3]) * 0.5, (lot[2] + lot[4]) * 0.5, (lot[3] - lot[1]) * 0.5, (lot[4] - lot[2]) * 0.5)
	set("band", (band[1] + band[3]) * 0.5, (band[2] + band[4]) * 0.5, (band[3] - band[1]) * 0.5, (band[4] - band[2]) * 0.5)
	set("size", L.unit, L.road_margin, math.max(3, L.unit * 0.14), t.clouds)
	-- the sea: behind the header in portrait, on the right in landscape (the road crosses it as a bridge)
	L.water_d = L.portrait and (L.loop.y + L.loop.h + b * 0.9) or (L.loop.x + L.loop.w + b * 0.9)
	set("water", L.portrait and 0 or 1, L.portrait and 1 or 0, L.water_d, t.water and 1 or 0)
	for _, s in ipairs(self.spots) do
		local x, y = layout.lot_to_world(L, s.x, s.y)
		tile.set(s.t, { x = x, y = y, w = (s.len + 0.10) * L.unit, h = 1.10 * L.unit, rot = s.a, tint = palette.WHITE })
	end
	self:paint_bays()
	self:paint_garages()
	self:paint_blocks()
	self:paint_decor()
	self.air:relayout(L)
	for id in pairs(self.buses) do
		if self.st.buses[id].state ~= "gone" then place(self, id) end
	end
end

-- Vehicles that can leave right now: their sign breathes; blocked ones have a dim sign,
-- so free moves stand out at a glance.
function M:mark_free()
	local free_now = {}
	for _, id in ipairs(rules.free_buses(self.st)) do free_now[id] = true end
	for id, v in pairs(self.buses) do
		local bus = self.st.buses[id]
		local free = bus.state == "lot" and free_now[id] or false
		if free ~= v.free and v.roof_scale then
			v.free = free
			local roof = url(v.top, "roof")
			local a = v.roof_scale
			go.cancel_animations(roof, "scale")
			go.set(roof, "scale", vmath.vector3(a, a, 1))
			if not bus.hidden then go.set(roof, "tint", vmath.vector4(1, 1, 1, free and 1 or 0.55)) end
			if free then
				go.animate(roof, "scale", go.PLAYBACK_LOOP_PINGPONG, vmath.vector3(a * 1.2, a * 1.2, 1), go.EASING_INOUTSINE, 0.42)
			end
		end
	end
end

function M:warn(on)
	if on == (self.warning or false) then return end
	self.warning = on
	for i, bay in ipairs(self.st.bays) do
		local id = self.bay_marks[i].id
		if on and bay.kind == "locked" then
			juice.pulse(id, 0.35, 0.35)
		else
			go.cancel_animations(id, "scale")
			go.set_scale(1, id)
		end
	end
end

function M:set_labels(visible)
	self.labels = visible and not self.opts.photo
	for id in pairs(self.buses) do self:paint(id) end
	self:paint_garages()
end

-- Screen tap -> raycast to bus mid-height in 3D space -> lot bus id
function M:pick(sx, sy)
	local L = self.L
	local wx, wy = camera3d.screen_to_plane(L.w, L.h, sx, sy, L.unit * 0.42)
	local lx, ly = layout.world_to_lot(L, wx, wy)
	local best, best_d
	for _, id in ipairs(self.st.order) do
		local bus = self.st.buses[id]
		if bus.state == "lot" and geometry.contains(bus.box, lx, ly, 0.28) then
			local d = (bus.box.x - lx) ^ 2 + (bus.box.y - ly) ^ 2
			if not best_d or d < best_d then best, best_d = id, d end
		end
	end
	return best
end

-- Screen tap -> raycast to ground plane -> bay index
function M:pick_bay(sx, sy)
	local L = self.L
	local wx, wy = camera3d.screen_to_plane(L.w, L.h, sx, sy, 0)
	for i, p in ipairs(L.bay_pos) do
		if math.abs(wx - p.x) < L.slot_w * 0.5 and math.abs(wy - p.y) < L.bays.h * 0.5 then return i end
	end
end

local SPEED = 26
local MIN_TIME, MAX_TIME = 0.40, 1.05

function M:route(id, bay)
	local bus, L = self.st.buses[id], self.L
	local x, y = layout.lot_to_world(L, bus.box.x, bus.box.y)
	local x1, y1 = layout.lot_to_world(L, self.st.lot.w, self.st.lot.h)
	local p = L.bay_pos[bay]
	return route.build({ x = x, y = y, ux = bus.box.ux, uy = bus.box.uy },
		{ x0 = L.lot_x, y0 = L.lot_y, x1 = x1, y1 = y1 },
		p, L.bay_unit * 3.2, L.unit * 0.8, L.unit * 0.7)
end

function M:travel_time(id, bay)
	local len = self:route(id, bay).length / self.L.unit
	return math.min(MAX_TIME, math.max(MIN_TIME, len / SPEED))
end

local function smooth(k) return k * k * (3 - 2 * k) end
local function accelerate(k) return k * k end

local function puff(self, x, y, size)
	local t = tile.new(self.L.unit * 0.22, "puff", "overlay")
	tile.set(t, { x = x, y = y, w = size, h = size, tint = vmath.vector4(0.92, 0.96, 1, 0.45) })
	local life = 0.35
	go.animate(t.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(1.7, 1.7, 1), go.EASING_OUTQUAD, life)
	go.animate(t.sprite, "tint.w", go.PLAYBACK_ONCE_FORWARD, 0, go.EASING_OUTQUAD, life, 0, function() tile.delete(t) end)
end

local function start_mover(self, id, m)
	local v = self.buses[id]
	m.v, m.t, m.puff_t = v, 0, 0
	m.half = config.SIZES[self.st.buses[id].size].len * 0.5
	self.movers[id] = m
	go.cancel_animations(v.root, "position")
	juice.squash(v.body, 1)
end

local function drive(self, id, time)
	local bus = self.st.buses[id]
	start_mover(self, id, { path = self:route(id, bus.bay), time = time, ease = smooth,
		unit_from = self.L.unit, unit_to = self.L.bay_unit })
end

local function depart(self, id, time)
	local L = self.L
	local bus = self.st.buses[id]
	local v = self.buses[id]
	local p = L.bay_pos[bus.bay]
	local bu = L.bay_unit
	local side = (not L.portrait) and 1 or (p.x < L.w * 0.5 and -1 or 1)
	local road_y = math.min(p.y - L.unit * 0.8, L.bays.y - L.unit * 0.5)
	set_size(self, id, bu)
	start_mover(self, id, { kind = "depart", v = v, bus = bus, side = side,
		p0 = { x = p.x, y = p.y }, p1 = { x = p.x, y = road_y },
		exit_x = side > 0 and (L.w + L.unit * 8) or (-L.unit * 8), p1_y = road_y,
		time = math.max(0.58, time or 0.58), t = 0, phase = 1, leaving = true })
	go.cancel_animations(v.root, "position")
	go.set_position(vmath.vector3(p.x, p.y, Z_GROUND), v.root)
	go.set(v.body, "euler.z", 90)
end

local function teleport(self, id, time)
	local v = self.buses[id]
	go.cancel_animations(v.root, "scale")
	go.animate(v.root, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(0.01, 0.01, 0.01), go.EASING_INBACK, time * 0.5, 0, function()
		if self.buses[id] then
			place(self, id)
			juice.pop(v.root, 1)
		end
	end)
end

local function update_depart(self, m, dt)
	m.t = m.t + dt
	local v = m.v
	local bu = self.L.bay_unit
	if m.phase == 1 then
		local t = m.time * 0.34
		local k = math.min(1, m.t / t)
		local e = smooth(k)
		local x = m.p0.x + (m.p1.x - m.p0.x) * e
		local y = m.p0.y + (m.p1.y - m.p0.y) * e
		go.set_position(vmath.vector3(x, y, Z_GROUND), v.root)
		m.puff_t = (m.puff_t or 0) - dt
		if m.puff_t <= 0 then
			m.puff_t = 0.07
			puff(self, x, y - m.half * bu, bu * 0.25)
		end
		if k >= 1 then
			m.phase, m.t = 2, 0
			m.target_deg = m.side > 0 and 0 or 180
		end
	elseif m.phase == 2 then
		local t = m.time * 0.18
		local k = math.min(1, m.t / t)
		local e = smooth(k)
		local deg = 90 + (m.target_deg - 90) * e
		go.set(v.body, "euler.z", deg)
		if k >= 1 then
			m.phase, m.t = 3, 0
			go.set(v.body, "euler.z", m.target_deg)
		end
	else
		local t = m.time * 0.48
		local k = math.min(1, m.t / t)
		local e = accelerate(k)
		local x = m.p1.x + (m.exit_x - m.p1.x) * e
		go.set_position(vmath.vector3(x, m.p1_y, Z_GROUND), v.root)
		m.puff_t = (m.puff_t or 0) - dt
		if m.puff_t <= 0 and k < 0.9 then
			m.puff_t = 0.07
			local back = m.half * bu + bu * 0.15
			puff(self, x - math.cos(math.rad(m.target_deg)) * back,
				m.p1_y - math.sin(math.rad(m.target_deg)) * back, bu * 0.25)
		end
		if k >= 1 then
			self.movers[m.bus.id] = nil
			go.delete(v.root, true)
		end
	end
end

function M:update(dt)
	self.time = self.time + dt
	go.set(GROUND, "clock", vmath.vector4(self.time, 0, 0, 0))
	self.air:update(dt)
	for id, m in pairs(self.movers) do
		if m.kind == "depart" then
			update_depart(self, m, dt)
		else
			local v = m.v
			m.t = m.t + dt
			local k = math.min(1, m.t / m.time)
			local x, y, a = m.path:at(m.ease(k) * m.path.length)
			go.set_position(vmath.vector3(x, y, Z_GROUND), v.root)
			local deg = math.deg(a)
			go.set(v.body, "euler.z", deg)
			local g = math.max(0, (k - 0.6) / 0.4)
			local u = m.unit_from + (m.unit_to - m.unit_from) * g
			local w = math.sin(m.t * 26) * 0.04 * (1 - k)
			go.set_scale(vmath.vector3(u * (1 + w), u * (1 - w), u), v.mesh)
			set_heights(v, self.st.buses[id].size, u)
			local arr_s = u * 0.66 / ROOF_PX
			go.set(url(v.top, "roof"), "scale", vmath.vector3(arr_s, arr_s, 1))
			m.puff_t = m.puff_t - dt
			if m.puff_t <= 0 and k < 0.92 then
				m.puff_t = 0.06
				local back = m.half * u + u * 0.15
				puff(self, x - math.cos(a) * back, y - math.sin(a) * back, u * 0.25)
			end
			if k >= 1 then
				self.movers[id] = nil
				if m.leaving then
					go.delete(v.root, true)
				elseif self.buses[id] then
					place(self, id)
					juice.squash(v.body, 1)
					local p = go.get_position(v.root)
					juice.confetti(p.x, p.y, 7, self.L.unit * 0.32, { palette.of(self.st.buses[id].color), palette.GOLD },
						function() return tile.new(self.L.bay_unit * 0.9, "star", "overlay").id end, 128)
				end
			end
		end
	end
end

function M:bus_world_pos(id)
	local v = self.buses[id]
	return v and go.get_position(v.root) or vmath.vector3(self.L.w * 0.5, self.L.h * 0.5, 0)
end

-- Passenger reaches the door: bright flash on 3D bus + expanding ring at the stop
function M:board_impact(id, color)
	local v = self.buses[id]
	if not v then return end
	juice.flash(url(v.mesh, "model"), palette.of(color))
	local p = go.get_position(v.root)
	local t = tile.new(self.L.bay_unit * 0.5, "ring", "overlay")
	local s = self.L.unit * 1.15
	tile.set(t, { x = p.x, y = p.y, w = s, h = s, tint = palette.of(color) })
	go.set_scale(0.25, t.id)
	go.animate(t.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(1.8, 1.8, 1), go.EASING_OUTQUAD, 0.24)
	go.animate(t.sprite, "tint.w", go.PLAYBACK_ONCE_FORWARD, 0, go.EASING_INQUAD, 0.24, 0, function() tile.delete(t) end)
end

function M:on_event(ev)
	local id = ev.bus
	local t = ev.type
	if t == "spawn" then
		self:spawn(id)
		place(self, id)
		juice.pop(self.buses[id].root, 1)
		self:paint_garages()
	elseif t == "reveal" or t == "recolor" then
		for _, bid in ipairs(ev.buses or { id }) do
			if self.buses[bid] then
				self:paint(bid)
				set_size(self, bid, self.L.unit)
				juice.pop(self.buses[bid].body, 1)
			end
		end
	elseif t == "turn" then
		local v = self.buses[id]
		if v then
			local deg = math.deg(ev.angle)
			go.cancel_animations(v.body, "euler.z")
			go.animate(v.body, "euler.z", go.PLAYBACK_ONCE_FORWARD, deg, go.EASING_INOUTQUAD, 0.3)
			-- over the roofs of the neighbours
			go.cancel_animations(v.body, "position.z")
			go.set(v.body, "position.z", 0)
			go.animate(v.body, "position.z", go.PLAYBACK_ONCE_PINGPONG, self.L.unit * 1.3, go.EASING_OUTQUAD, 0.34)
			juice.pop(url(v.top, "roof"), v.roof_scale or 1)
			audio.play("tap", 0.7, 0.5)
		end
	elseif t == "drive" or t == "teleport" then
		self:paint(id)
		if t == "drive" then drive(self, id, ev.time) else teleport(self, id, ev.time) end
		audio.play(t == "drive" and "go" or "vip")
	elseif t == "blocked" then
		local bus = self.st.buses[id]
		juice.lurch(self.buses[id].root, bus.box.ux, bus.box.uy, math.min(ev.dist * self.L.unit, self.L.unit * 0.5))
		juice.shake_screen(3)
		local blocker = ev.blocker and ev.blocker > 0 and self.buses[ev.blocker]
		if blocker then
			juice.shake(blocker.root, self.L.unit * 0.12)
			local b = self.st.buses[ev.blocker]
			juice.flash(url(blocker.mesh, "model"), b.hidden and palette.HIDDEN or palette.of(b.color))
		end
		audio.play("honk")
	elseif t == "no_bay" then
		for _, b in ipairs(self.bays) do juice.shake(b.id, self.L.unit * 0.1) end
		juice.shake_screen(4)
		audio.play("deny")
	elseif t == "board" then
		self:paint(id)
		juice.squash(self.buses[id].body, 1)
	elseif t == "full" then
		juice.flash(url(self.buses[id].mesh, "model"), palette.of(self.st.buses[id].color))
	elseif t == "depart" then
		depart(self, id, ev.time * 1.7)
		self.buses[id] = nil
		audio.play("depart")
	elseif t == "bay_unlocked" then
		self:paint_bays()
		juice.pop(self.bays[ev.bay].id, 1)
		audio.play("unlock")
	end
end

function M:delete()
	for _, m in pairs(self.movers) do
		if m.leaving then go.delete(m.v.root, true) end
	end
	for _, v in pairs(self.buses) do go.delete(v.root, true) end
	self.buses, self.movers = {}, {}
	for i in ipairs(self.bays) do tile.delete(self.bays[i]); tile.delete(self.bay_marks[i]) end
	for i, g in ipairs(self.garages) do
		if go.exists(g) then go.delete(g) end
		tile.delete(self.garage_labels[i])
		for _, chip in ipairs(self.garage_chips[i]) do tile.delete(chip) end
	end
	for _, list in ipairs(self.blocks) do
		for _, id in ipairs(list) do if go.exists(id) then go.delete(id) end end
	end
	for _, s in ipairs(self.spots) do tile.delete(s.t) end
	clear_props(self)
	self.air:delete()
end

return M
