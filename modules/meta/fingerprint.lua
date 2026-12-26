-- One number per campaign level. The browser build, LuaJIT and fengari must agree on it: levels are tuned
-- in LuaJIT and played in the browser (tools/level_hash.lua and tools/web_smoke.js compare them).
local levels = require("modules.meta.levels")

local M = {}

function M.of(n)
	local lv = levels.get(n)
	local h = 7.0 -- a float: fengari integers wrap at 32 bits
	local function add(v) h = (h * 131 + math.floor(v * 100 + 0.5) + 100000) % 2147483647 end
	for _, list in ipairs({ lv.buses, lv.garages, lv.barriers }) do
		for _, o in ipairs(list) do
			add(o.x) add(o.y) add(o.angle) add(o.color or 0) add(o.len or 0) add(#(o.size or ""))
			add(o.turning and 1 or 0) add(o.hidden and 1 or 0)
		end
	end
	for _, c in ipairs(lv.queue) do add(c) end
	return string.format("%d:%.0f", n, h)
end

return M
