-- The interface over the world: header (settings, leaderboard, level with progress, coins, restart), booster
-- buttons, popups, toasts and the tutorial hand. Photo mode (store pictures) leaves out every letter and digit.
local palette = require("modules.view.palette")
local juice = require("modules.view.juice")
local tile = require("modules.view.tile")
local audio = require("modules.view.audio")
local i18n = require("modules.view.i18n")

local M = {}
M.__index = M

local Z = 0.2

-- order matches layout.button_pos
M.BOOSTERS = { "vip", "arrange", "jumble" }
local ICONS = { vip = "icon_vip", arrange = "icon_arrange", jumble = "icon_jumble" }

function M.booster_name(name)
	return i18n.get("BOOSTER_" .. name)
end

local function char_count(s)
	local n = 0
	for _ in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
	return n
end

-- Shrink the font when a localized label is longer than the box allows.
local function fit_px(text, base, max_w)
	if not text or text == "" or not max_w or max_w <= 0 then return base end
	return math.min(base, max_w / tile.text_width(text))
end

local function hit(r, x, y)
	return r and math.abs(x - r.x) <= r.w * 0.5 and math.abs(y - r.y) <= r.h * 0.5
end

function M.new(L, photo)
	local self = setmetatable({ buttons = {}, popup = nil, state = {}, leaderboard_available = false, photo = photo }, M)
	for _, name in ipairs(M.BOOSTERS) do
		self.buttons[name] = {
			bg = tile.new(Z, "ui_card", "hud"),
			icon = tile.new(Z + 0.02, ICONS[name], "hud"),
			badge = tile.new(Z + 0.03, "ui_badge", "hud"),
			lock = tile.new(Z + 0.03, "icon_lock", "hud"),
			txt = tile.new(Z + 0.03, nil, "hud"),
		}
	end
	self.title = tile.new(Z, "ui_pill", "hud")
	self.restart = { bg = tile.new(Z, "ui_pill", "hud"), icon = tile.new(Z + 0.01, "icon_restart", "hud") }
	self.settings = { bg = tile.new(Z, "ui_pill", "hud"), icon = tile.new(Z + 0.01, "icon_settings", "hud") }
	self.leaderboard = { bg = tile.new(Z, "ui_pill", "hud"), icon = tile.new(Z + 0.01, "icon_leaderboard", "hud") }
	self.title_txt = tile.new(Z + 0.03, nil, "hud")
	self.bar_bg = tile.new(Z + 0.01, "ui_bar", "hud")
	self.bar = tile.new(Z + 0.02, "ui_bar_fill", "hud")
	self.coin_bg = tile.new(Z, "ui_pill", "hud")
	self.coin = tile.new(Z + 0.01, "coin", "hud")
	self.coin_txt = tile.new(Z + 0.02, nil, "hud")
	self.coin_value = 0
	self.progress = 0
	self.hand = tile.new(0.92, "hand", "hud")
	tile.show(self.hand, false)
	self:relayout(L)
	return self
end

function M:set(state, title, leaderboard_available)
	self.state = state
	self.title_text = title
	if leaderboard_available ~= nil then self.leaderboard_available = leaderboard_available and true or false end
	self:relayout(self.L)
end

function M:relayout(L)
	self.L = L
	tile.max_panel = L.restart_size * 1.3
	local bw, bh = L.button_size.w, L.button_size.h
	for i, name in ipairs(M.BOOSTERS) do
		local b = self.buttons[name]
		local p = L.button_pos[i]
		local st = self.state[name] or { count = 0, unlocked = false, unlock_level = 0 }
		b.rect = { x = p.x, y = p.y, w = bw, h = bh }
		b.enabled = st.unlocked
		local anim = st.unlocked and (st.active and "ui_btn_gold" or "ui_card") or "ui_card_off"
		local label = st.active and i18n.get("TAP_BUS")
			or (st.unlocked and M.booster_name(name) or i18n.get("LV", { n = st.unlock_level }))
		if self.photo then label = "" end
		tile.set(b.bg, { x = p.x, y = p.y, w = bw, h = bh, anim = anim, tint = palette.WHITE })
		local s = math.min(bh * (self.photo and 0.92 or 0.80), bw * 0.60)
		tile.set(b.icon, { x = p.x, y = p.y + bh * (self.photo and 0.04 or 0.15), w = s, h = s,
			tint = vmath.vector4(1, 1, 1, st.unlocked and 1 or 0.55) })
		tile.set(b.txt, { x = p.x, y = p.y - bh * 0.27, text = label, text_px = fit_px(label, bh * 0.22, bw * 0.86), text_color = palette.WHITE })
		local bs = bh * 0.36
		tile.set(b.badge, { x = p.x + bw * 0.43, y = p.y + bh * 0.41, w = bs, h = bs,
			tint = st.count > 0 and palette.BADGE or palette.BUTTON_OK,
			text = st.count > 0 and tostring(st.count) or "+", text_px = bs * 0.68, text_color = palette.WHITE })
		tile.show(b.badge, st.unlocked and not self.popup and not self.photo)
		tile.set(b.lock, { x = p.x + bw * 0.36, y = p.y + bh * 0.30, w = bs * 1.05, h = bs * 1.05, tint = palette.WHITE })
		tile.show(b.lock, not st.unlocked)
		if self.popup then tile.text(b.txt, "", 12) end
	end
	local hs, face = L.restart_size, L.header_face
	local function round_button(b, pos, visible)
		tile.set(b.bg, { x = pos.x, y = pos.y, w = face, h = face, tint = palette.WHITE })
		tile.set(b.icon, { x = pos.x, y = pos.y, w = hs * 0.58, h = hs * 0.58, tint = palette.WHITE })
		tile.show(b.bg, visible)
		tile.show(b.icon, visible)
		b.rect = { x = pos.x, y = pos.y, w = hs, h = math.max(48, hs) }
	end
	round_button(self.settings, L.settings_pos, true)
	round_button(self.leaderboard, L.leaderboard_pos, self.leaderboard_available)
	round_button(self.restart, L.restart_pos, true)
	local title = (self.popup or self.photo) and "" or (self.title_text or "")
	tile.set(self.title, { x = L.title_pos.x, y = L.title_pos.y, w = L.title_w, h = face, tint = palette.WHITE })
	tile.set(self.title_txt, { x = L.title_pos.x, y = L.title_pos.y + hs * 0.13, text = title,
		text_px = fit_px(title, hs * 0.44, L.title_w * 0.86), text_color = palette.CREAM })
	self:set_progress(self.progress)
	self:set_coins(self.coin_value)
	if self.popup then
		if self.popup.kind == "leaderboard" then
			self:show_leaderboard(self.popup.view, self.popup.options)
		else
			self:show_popup(self.popup.title, self.popup.options, self.popup.info)
		end
	end
	if self.hand_target then self:point(self.hand_target.x, self.hand_target.y) end
end

function M:set_coins(n)
	local prev = self.coin_value
	self.coin_value = n or 0
	local L = self.L
	local s = L.coin_size.h * 0.86
	local pill_w, pill_h = L.coin_size.w, L.coin_size.h
	local cx, y = L.coin_pos.x, L.coin_pos.y
	tile.set(self.coin_bg, { x = cx, y = y, w = pill_w, h = pill_h, tint = palette.WHITE })
	tile.set(self.coin, { x = self.photo and cx or cx - pill_w * 0.5 + s * 0.52, y = y, w = s, h = s, tint = palette.WHITE })
	local text = self.photo and "" or tostring(math.min(self.coin_value, 9999))
	tile.set(self.coin_txt, { x = cx + s * 0.42, y = y, text = text, text_px = fit_px(text, pill_h * 0.60, pill_w - s * 1.15), text_color = palette.CREAM })
	local visible = not self.popup
	tile.show(self.coin_bg, visible)
	tile.show(self.coin, visible)
	tile.show(self.coin_txt, visible)
	if visible and prev and self.coin_value > prev then juice.pop(self.coin_bg.id, 1) end
end

function M:set_progress(f)
	self.progress = math.max(0, math.min(1, f or 0))
	local L = self.L
	local w, h = L.bar_w, L.bar_h
	local y = L.bar_pos.y
	if self.photo then y, h = L.title_pos.y, h * 1.6 end
	tile.set(self.bar_bg, { x = L.bar_pos.x, y = y, w = w, h = h, tint = vmath.vector4(1, 1, 1, 0.24) })
	local fw = math.max(h, w * self.progress)
	tile.set(self.bar, { x = L.bar_pos.x - w * 0.5 + fw * 0.5, y = y, w = fw, h = h, tint = palette.WHITE })
	tile.show(self.bar_bg, not self.popup)
	tile.show(self.bar, not self.popup and self.progress > 0)
end

function M:ripple(x, y)
	local s = math.max(36, (self.L.unit or 30) * 1.4)
	local t = tile.new(0.95, "ring", "hud")
	tile.set(t, { x = x, y = y, w = s, h = s, tint = vmath.vector4(1, 1, 1, 0.55) })
	go.set_scale(0.35, t.id)
	go.animate(t.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(1.1, 1.1, 1), go.EASING_OUTQUAD, 0.3)
	go.animate(t.sprite, "tint.w", go.PLAYBACK_ONCE_FORWARD, 0, go.EASING_INQUAD, 0.3, 0, function() tile.delete(t) end)
end

function M:praise(text, x, y)
	if self.photo then return end
	local L = self.L
	local px = math.max(22, math.min(L.w * 0.08, L.h * 0.05))
	local star = tile.new(0.85, "star", "hud")
	tile.set(star, { x = x, y = y, w = px * 2.2, h = px * 2.2, tint = vmath.vector4(1, 1, 1, 0.92) })
	if self.praised then
		for _, o in ipairs(self.praised) do tile.delete(o) end
	end
	local t = tile.new(0.86, nil, "hud")
	tile.set(t, { x = x, y = y, text = text, text_px = px, text_color = palette.GOLD })
	self.praised = { t, star }
	for _, o in ipairs({ t, star }) do
		juice.pop(o.id, 1)
		go.animate(o.id, "position.y", go.PLAYBACK_ONCE_FORWARD, y + px * 1.6, go.EASING_OUTQUAD, 0.9)
	end
	go.animate(star.id, "euler.z", go.PLAYBACK_ONCE_FORWARD, 120, go.EASING_OUTQUAD, 0.9)
	timer.delay(0.7, false, function()
		for _, o in ipairs({ t, star }) do
			if o.alive ~= false and self.praised and (self.praised[1] == o or self.praised[2] == o) then
				go.animate(o.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(0.01, 0.01, 1), go.EASING_INBACK, 0.25, 0,
					function() tile.delete(o) end)
			end
		end
	end)
end

function M:pick(x, y)
	if self.popup then
		for _, o in ipairs(self.popup.items) do
			if hit(o.rect, x, y) then
				juice.pop(o.bg.id, 1)
				audio.play("tap")
				return o.action
			end
		end
		return "popup_miss"
	end
	if hit(self.settings.rect, x, y) then
		juice.pop(self.settings.bg.id, 1)
		audio.play("tap")
		return "settings"
	end
	if self.leaderboard_available and hit(self.leaderboard.rect, x, y) then
		juice.pop(self.leaderboard.bg.id, 1)
		audio.play("tap")
		return "leaderboard"
	end
	if hit(self.restart.rect, x, y) then
		juice.pop(self.restart.bg.id, 1)
		audio.play("tap")
		return "restart"
	end
	for _, name in ipairs(M.BOOSTERS) do
		local b = self.buttons[name]
		if hit(b.rect, x, y) then
			juice.pop(b.bg.id, 1)
			if b.enabled then
				audio.play("tap")
				return name
			end
			audio.play("deny")
			return "locked"
		end
	end
end

local function truncate(text, max_chars)
	if char_count(text) <= max_chars then return text end
	local out, c = {}, 0
	for ch in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
		if c >= max_chars - 3 then break end
		out[#out + 1] = ch
		c = c + 1
	end
	out[#out + 1] = "..."
	return table.concat(out)
end

-- Leaderboard modal: own table for Yandex (in-game leaderboards type)
function M:show_leaderboard(view, options)
	self:hide_popup(true)
	self:drop_banner()
	local L = self.L
	options = options or {}
	view = view or { status = "loading" }
	local w = math.min(L.w * 0.86, L.h * 0.70)
	local h = math.max(40, math.min(L.h * 0.062, w * 0.134))
	local options_h = #options * h * 1.2
	local row_slot = math.max(28, h * 0.80)
	local n_rows = 8
	local function total_for(n) return h * 1.58 + n * row_slot + h * 0.12 + options_h + h * 0.05 end
	while n_rows > 3 and total_for(n_rows) + h * 0.9 > L.h * 0.92 do n_rows = n_rows - 1 end
	local status = view.status or "loading"
	local entries = view.entries
	local rows = {}
	if status == "ok" and type(entries) == "table" then
		for i = 1, math.min(#entries, n_rows) do rows[#rows + 1] = entries[i] end
		if #rows == 0 then status = "empty" end
	end
	local list_slots = (status == "ok") and #rows or 1
	local total = total_for(list_slots)
	local dim = tile.new(0.45, nil, "hud")
	tile.set(dim, { x = L.w * 0.5, y = L.h * 0.5, w = L.w * 1.3, h = L.h * 1.3, tint = palette.DIM })
	local panel = tile.new(0.48, "ui_modal", "hud")
	tile.set(panel, { x = L.w * 0.5, y = L.h * 0.5, w = w + 38, h = total + h * 0.9, tint = palette.WHITE })
	local top = L.h * 0.5 + total * 0.5
	local cx = L.w * 0.5
	local head = tile.new(0.50, "ui_modal_head", "hud")
	local title = i18n.get("LEADERBOARD")
	tile.set(head, { x = cx, y = top - h * 0.55, w = w + 12, h = h * 0.96, tint = palette.WHITE,
		text = title, text_px = fit_px(title, h * 0.48, w * 0.86), text_color = palette.WHITE })
	local extra = {}
	local sub_text = i18n.get("LEADERBOARD_SUB")
	local sub = tile.new(0.50, nil, "hud")
	tile.set(sub, { x = cx, y = top - h * 1.30, text = sub_text, text_px = fit_px(sub_text, h * 0.30, w * 0.84),
		text_color = palette.INK })
	tile.plain(sub)
	extra[#extra + 1] = sub
	local row_top = top - h * 1.58
	local rows_h = list_slots * row_slot
	local rows_bottom = row_top - rows_h
	if status == "ok" then
		for i, e in ipairs(rows) do
			local y = row_top - (i - 0.5) * row_slot
			local rank = tonumber(e.rank) or i
			local score = math.floor(tonumber(e.score) or 0)
			local me = view.me_id ~= nil and e.id ~= nil and tostring(e.id) == tostring(view.me_id)
			local bg = tile.new(0.52, me and "ui_btn_gold" or "ui_btn_grey", "hud")
			tile.set(bg, { x = cx, y = y, w = w * 0.94, h = row_slot * 0.86, tint = palette.WHITE })
			extra[#extra + 1] = bg
			local rank_text = "#" .. tostring(rank)
			local rank_color = palette.WHITE
			if rank == 1 then rank_color = palette.GOLD
			elseif rank == 2 then rank_color = palette.hex("e2e8f0")
			elseif rank == 3 then rank_color = palette.hex("fbbf24") end
			local rk = tile.new(0.53, nil, "hud")
			tile.set(rk, { x = cx - w * 0.40, y = y, text = rank_text,
				text_px = fit_px(rank_text, row_slot * 0.44, w * 0.14), text_color = rank_color })
			extra[#extra + 1] = rk
			local name = tostring(e.name or "")
			if name == "" then name = i18n.get("LB_PLAYER") end
			local name_px = row_slot * 0.46
			local name_w = w * 0.48
			name = truncate(name, math.max(4, math.floor(name_w / (0.58 * name_px))))
			local nm = tile.new(0.53, nil, "hud")
			tile.set(nm, { x = cx - w * 0.03, y = y, text = name,
				text_px = fit_px(name, name_px, name_w), text_color = palette.WHITE })
			extra[#extra + 1] = nm
			local score_text = i18n.get("LB_LEVELS", { n = score })
			local sc = tile.new(0.53, nil, "hud")
			tile.set(sc, { x = cx + w * 0.355, y = y, text = score_text,
				text_px = fit_px(score_text, row_slot * 0.42, w * 0.22), text_color = palette.WHITE })
			extra[#extra + 1] = sc
		end
	else
		local key = status == "loading" and "LB_LOADING" or (status == "error" and "LB_ERROR" or "LB_EMPTY")
		local text = i18n.get(key)
		local msg = tile.new(0.52, nil, "hud")
		tile.set(msg, { x = cx, y = row_top - row_slot * 0.5, text = text,
			text_px = fit_px(text, row_slot * 0.44, w * 0.86), text_color = palette.INK })
		tile.plain(msg)
		extra[#extra + 1] = msg
	end
	local items = {}
	for i, o in ipairs(options) do
		local y = rows_bottom - h * 0.12 - h * 0.5 - (i - 1) * h * 1.2
		local anim = o.style or ((i == 1) and "ui_btn_green" or "ui_btn_grey")
		local bg = tile.new(0.52, anim, "hud")
		local opt_w = w - (o.icon and h * 1.75 or w * 0.14)
		tile.set(bg, { x = cx, y = y, w = w, h = h, tint = palette.WHITE,
			text = o.text, text_px = fit_px(o.text, h * 0.40, opt_w), text_color = palette.WHITE })
		local icon
		if o.icon then
			icon = tile.new(0.54, o.icon, "hud")
			tile.set(icon, { x = cx - w * 0.5 + h * 0.6, y = y + 2, w = h * 0.58, h = h * 0.58, tint = palette.WHITE })
		end
		juice.pop(bg.id, 1)
		items[i] = { bg = bg, icon = icon, action = o.action, rect = { x = cx, y = y, w = w, h = h } }
	end
	self.popup = { kind = "leaderboard", view = view, options = options, items = items, dim = dim, panel = panel, head = head, extra = extra }
	self:relayout_labels()
end

function M:show_popup(title, options, info)
	self:hide_popup(true)
	self:drop_banner()
	local L = self.L
	local w = math.min(L.w * 0.80, L.h * 0.62)
	local lead = info and 1.65 or 1.28 -- from the top edge to the first button, in buttons
	local units = 1.25 * #options + lead + 0.05 + (info and 2.1 + 0.62 * #info.lines or 0)
	local h = math.min(math.max(48, math.min(L.h * 0.075, w * 0.167)), (L.h * 0.94 - 38) / units) -- never taller than the window
	local items = {}
	local dim = tile.new(0.45, nil, "hud")
	tile.set(dim, { x = L.w * 0.5, y = L.h * 0.5, w = L.w * 1.3, h = L.h * 1.3, tint = palette.DIM })
	local info_h = info and h * (2.1 + 0.62 * #info.lines) or 0
	local total = h * units
	local panel = tile.new(0.48, "ui_modal", "hud")
	tile.set(panel, { x = L.w * 0.5, y = L.h * 0.5, w = w + 38, h = total + 38, tint = palette.WHITE })
	juice.pop(panel.id, 1)
	local top = L.h * 0.5 + total * 0.5
	local head = tile.new(0.50, "ui_modal_head", "hud")
	tile.set(head, { x = L.w * 0.5, y = top - h * 0.55, w = w + 12, h = h * 0.96, tint = palette.WHITE,
		text = title, text_px = fit_px(title, h * 0.48, w * 0.86), text_color = palette.WHITE })
	local extra = {}
	if info then
		local s = h * 1.5
		local well = tile.new(0.49, "ui_pill", "hud")
		tile.set(well, { x = L.w * 0.5, y = top - h * 1.4 - s * 0.5, w = s * 1.3, h = s * 1.3, tint = palette.hex("e2e8f0", 0.45) })
		extra[#extra + 1] = well
		local icon = tile.new(0.51, info.icon, "hud")
		tile.set(icon, { x = L.w * 0.5, y = top - h * 1.4 - s * 0.5, w = s, h = s, tint = palette.WHITE })
		juice.pulse(icon.id, 0.08, 0.5)
		extra[#extra + 1] = icon
		local lines_y = top - h * 1.65 - s * 1.15
		local box_h = h * (0.65 * #info.lines + 0.25)
		local box = tile.new(0.49, "ui_pill", "hud")
		tile.set(box, { x = L.w * 0.5, y = lines_y - box_h * 0.5 + h * 0.25, w = w * 0.92, h = box_h, tint = palette.WHITE })
		extra[#extra + 1] = box
		for i, line in ipairs(info.lines) do
			local t = tile.new(0.51, nil, "hud")
			tile.set(t, { x = L.w * 0.5, y = lines_y - (i - 0.5) * h * 0.58, text = line,
				text_px = fit_px(line, info.big and h * 0.62 or h * 0.36, w * 0.88), text_color = info.big and palette.GOLD or palette.WHITE })
			extra[#extra + 1] = t
		end
	end
	for i, o in ipairs(options) do
		local y = top - h * lead - info_h - (i - 0.5) * h * 1.25
		local anim = o.style or ((i == 1) and (o.icon == "icon_ad" and "ui_btn_gold" or "ui_btn_green") or "ui_btn_grey")
		local bg = tile.new(0.52, anim, "hud")
		local opt_w = w - (o.icon and h * 1.75 or w * 0.14)
		tile.set(bg, { x = L.w * 0.5, y = y, w = w, h = h, tint = palette.WHITE,
			text = o.text, text_px = fit_px(o.text, h * 0.40, opt_w), text_color = palette.WHITE })
		local icon
		if o.icon then
			icon = tile.new(0.54, o.icon, "hud")
			tile.set(icon, { x = L.w * 0.5 - w * 0.5 + h * 0.6, y = y + 2, w = h * 0.58, h = h * 0.58, tint = palette.WHITE })
		end
		juice.pop(bg.id, 1)
		items[i] = { bg = bg, icon = icon, action = o.action, rect = { x = L.w * 0.5, y = y, w = w, h = h } }
	end
	self.popup = { title = title, options = options, info = info, items = items, dim = dim, panel = panel, head = head, extra = extra }
	self:relayout_labels()
end

function M:hide_popup(silent)
	if not self.popup then return end
	for _, o in ipairs(self.popup.items) do tile.delete(o.bg); tile.delete(o.icon) end
	tile.delete(self.popup.dim); tile.delete(self.popup.panel); tile.delete(self.popup.head)
	for _, t in ipairs(self.popup.extra or {}) do tile.delete(t) end
	self.popup = nil
	if not silent then self:relayout(self.L) end
end

function M:relayout_labels()
	for _, name in ipairs(M.BOOSTERS) do
		local b = self.buttons[name]
		tile.text(b.txt, "", 12)
		tile.show(b.badge, false)
	end
	go.set(self.title_txt.label, "text", "")
	tile.show(self.coin_bg, false)
	tile.show(self.coin, false)
	tile.show(self.coin_txt, false)
	tile.show(self.bar_bg, false)
	tile.show(self.bar, false)
end

function M:is_modal() return self.popup ~= nil end

function M:pulse_booster(name, on)
	local b = self.buttons[name]
	if not b then return end
	if on then
		juice.pulse(b.bg.id, 0.08, 0.5)
	else
		go.cancel_animations(b.bg.id, "scale")
		go.set_scale(1, b.bg.id)
	end
end

function M:toast(text, x, y, color)
	if self.photo then return end
	local L = self.L
	local px = fit_px(text, math.max(18, math.min(L.w * 0.055, L.h * 0.034)), L.w * 0.9)
	local t = tile.new(0.90, nil, "hud")
	tile.set(t, { x = x, y = y, text = text, text_px = px, text_color = color or palette.CREAM })
	juice.pop(t.id, 1)
	go.animate(t.id, "position.y", go.PLAYBACK_ONCE_FORWARD, y + px * 1.4, go.EASING_OUTQUAD, 0.95)
	timer.delay(0.75, false, function()
		if t.alive == false or not go.exists(t.id) then return end
		go.animate(t.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(0.01, 0.01, 1), go.EASING_INBACK, 0.22, 0,
			function() tile.delete(t) end)
	end)
end

function M:point(x, y)
	if not x or self.photo then
		self.hand_target = nil
		tile.show(self.hand, false)
		return
	end
	local s = math.max(38, self.L.unit and self.L.unit * 1.75 or 50)
	local first = not self.hand_target
	self.hand_target = { x = x, y = y }
	tile.show(self.hand, true)
	tile.set(self.hand, { x = x + s * 0.24, y = y - s * 0.52, w = s, h = s, tint = palette.WHITE })
	if first then juice.pulse(self.hand.id, 0.12, 0.45) end
end

-- a window has opened: the big words must not lie over it
function M:drop_banner()
	if self.banner_tile and self.banner_tile.alive ~= false then tile.delete(self.banner_tile) end
	self.banner_tile = nil
end

function M:banner(text, color)
	if self.photo then return end
	local L = self.L
	local t = tile.new(0.88, nil, "hud")
	tile.set(t, { x = L.w * 0.5, y = L.h * 0.55, text = text,
		text_px = fit_px(text, math.min(L.w * 0.085, L.h * 0.065), L.w * 0.9), text_color = color or palette.GOLD })
	juice.pop(t.id, 1)
	self.banner_tile = t
	timer.delay(1.2, false, function()
		if t.alive == false or not go.exists(t.id) then return end
		go.animate(t.id, "scale", go.PLAYBACK_ONCE_FORWARD, vmath.vector3(0.01, 0.01, 1), go.EASING_INBACK, 0.3, 0,
			function() tile.delete(t) end)
	end)
end

function M:delete()
	self:hide_popup(true)
	for _, b in pairs(self.buttons) do
		tile.delete(b.bg); tile.delete(b.icon); tile.delete(b.badge); tile.delete(b.lock); tile.delete(b.txt)
	end
	tile.delete(self.title); tile.delete(self.title_txt); tile.delete(self.hand)
	tile.delete(self.restart.bg); tile.delete(self.restart.icon); tile.delete(self.bar_bg); tile.delete(self.bar)
	tile.delete(self.settings.bg); tile.delete(self.settings.icon)
	tile.delete(self.leaderboard.bg); tile.delete(self.leaderboard.icon)
	tile.delete(self.coin_bg); tile.delete(self.coin); tile.delete(self.coin_txt)
end

return M
