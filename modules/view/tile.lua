-- Tile helper: flat pictures and labels in three layers:
--   "ground" (default): on the ground, under the 3D models
--   "overlay":          above the models, in the same 3D space
--   "hud":              the interface, in window pixels
local M = {}

local FACTORIES = {
	ground  = { panel = "/level#panel_factory",         tile = "/level#tile_factory" },
	overlay = { panel = "/level#overlay_panel_factory", tile = "/level#overlay_tile_factory" },
	hud     = { panel = "/level#hud_panel_factory",     tile = "/level#hud_tile_factory" },
}
local FONT_PX = 40
M.MIN_TEXT = 12

-- Pictures stretched by 9 slices (tools/gen_sprites.js): the corners grow with the panel up to MAX_CORNER
local PANELS = {
	round = true, ui_card = true, ui_card_off = true, ui_pill = true,
	ui_modal = true, ui_modal_head = true, ui_btn_green = true, ui_btn_red = true,
	ui_btn_grey = true, ui_btn_gold = true, ui_bar = true, ui_bar_fill = true,
	slot = true, slot_vip = true, slot_locked = true, spot = true,
}
local PANEL_PX = 128
M.max_panel = 128 -- a panel larger than this keeps the corners of this size (set from the layout)

local SIZES = { spark = 32, puff = 64, leaf = 48, petal = 48, icon_vip = 192, icon_arrange = 192, icon_jumble = 192 }

local function img_size(anim)
	return SIZES[anim] or 128
end

function M.new(z, anim, layer)
	local panel = anim == nil or PANELS[anim] == true
	local f = FACTORIES[layer or "ground"] or FACTORIES.ground
	local id = factory.create(panel and f.panel or f.tile, vmath.vector3(0, 0, z or 0))
	local t = { id = id, sprite = msg.url(nil, id, "sprite"), label = msg.url(nil, id, "label"),
		anim = "round", panel = panel, visible = true }
	if anim and anim ~= "round" then M.anim(t, anim) end
	return t
end

function M.anim(t, anim)
	if t.anim ~= anim then
		sprite.play_flipbook(t.sprite, anim)
		t.anim = anim
	end
end

local function size(t, w, h)
	if not w then
		go.set(t.sprite, "scale", vmath.vector3(0, 0, 0))
	elseif t.panel then
		local k = math.min(w, h, M.max_panel) / PANEL_PX
		if k <= 0 then k = 0.001 end
		go.set(t.sprite, "size", vmath.vector3(w / k, h / k, 0))
		go.set(t.sprite, "scale", vmath.vector3(k, k, 1))
	else
		local i = img_size(t.anim)
		go.set(t.sprite, "scale", vmath.vector3(w / i, h / i, 1))
	end
end

-- o = {x, y, w, h, tint, text, text_px, text_color, rot (deg), anim, z}
function M.set(t, o)
	if o.anim then M.anim(t, o.anim) end
	local p = go.get_position(t.id)
	go.set_position(vmath.vector3(o.x, o.y, o.z or p.z), t.id)
	size(t, o.w, o.h)
	if o.tint then go.set(t.sprite, "tint", o.tint) end
	go.set(t.id, "euler.z", o.rot or 0)
	M.text(t, o.text or "", o.text_px or (o.h and o.h * 0.42) or 24, o.text_color)
end

function M.text(t, s, px, color)
	go.set(t.label, "text", s or "")
	local k = math.max(M.MIN_TEXT, px or 24) / FONT_PX
	go.set(t.label, "scale", vmath.vector3(k, k, 1))
	if color then go.set(t.label, "color", color) end
end

-- Width of a line at a text size of 1
local font
function M.text_width(s)
	if not font then
		local t = M.new(0, nil, "hud")
		font = go.get(t.label, "font")
		M.delete(t)
	end
	return resource.get_text_metrics(font, s).width / FONT_PX
end

-- Dark words on a light window: no outline
function M.plain(t)
	go.set(t.label, "outline", vmath.vector4(0, 0, 0, 0))
end

function M.show(t, visible)
	if t.visible == visible then return end
	t.visible = visible
	msg.post(t.id, visible and "enable" or "disable")
end

function M.delete(t)
	if t and t.id and go.exists(t.id) then
		t.alive = false
		go.delete(t.id)
	end
end

return M
