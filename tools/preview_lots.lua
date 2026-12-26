-- Prints lots as JSON for tools/preview_lots.js. MODE=shapes: every template as drawn; MODE=levels: levels START..END.
local templates = require("modules.sim.templates")
local levels = require("modules.meta.levels")
local config = require("modules.config")
local rng = require("modules.sim.rng")

local function num(v) return string.format("%.2f", v) end
local function emit(title, lot, buses, garages, barriers)
	local out = {}
	local function add(list, kind)
		for _, b in ipairs(list or {}) do
			local s = config.SIZES[b.size] or {}
			out[#out + 1] = string.format('[%s,%s,%.3f,%s,%s,%d,"%s"]', num(b.x), num(b.y), b.angle, num(b.len or s.len), num(b.wid or s.wid),
				b.color or 0, b.turning and "turn" or b.hidden and "hidden" or kind)
		end
	end
	add(buses, "bus") add(garages, "garage") add(barriers, "barrier")
	print(string.format('{"title":"%s","w":%s,"h":%s,"items":[%s]}', title, num(lot.w), num(lot.h), table.concat(out, ",")))
end

if os.getenv("MODE") == "levels" then
	for n = tonumber(os.getenv("START") or 1), tonumber(os.getenv("END") or 40) do
		local lv = levels.get(n)
		emit(n .. " " .. (lv.template or "") .. " " .. #lv.buses .. " -" .. lv.dropped, lv.lot, lv.buses, lv.garages, lv.barriers)
	end
else
	local w = tonumber(os.getenv("W") or 15)
	local lot = { w = w, h = math.floor(w / 1.14 * 2 + 0.5) / 2 }
	for i, name in ipairs(templates.NAMES) do
		local slots = templates[name](rng.new(100 + i), lot, { sizes = config.SIZES, size_weights = { s = 3, m = 4, l = 2, xl = 1 } })
		emit(name .. " " .. #slots, lot, slots)
	end
end
