-- Campaign: level number -> generator params on a sawtooth difficulty curve.
-- Every level is solvable without boosters (level_gen guarantee); peaks alternate with breathers.
-- Tune with tests/test_difficulty.lua (casual-player fail rates), not by feel alone.
-- Hand-made levels can override any number: put plain level data into HANDMADE[n].
local config = require("modules.config")
local level_gen = require("modules.sim.level_gen")

local M = {}

M.HANDMADE = {}

-- per-level seed offsets picked by tools/tune_levels.lua (missing file or level = raw seed)
local ok_seeds, seeds = pcall(require, "modules.meta.level_seeds")
M.SEEDS = ok_seeds and seeds or {}

-- 0..1 inside a 5-level tooth: 3 rising, 4 = peak, 5 = breather
local TOOTH = { 0.2, 0.4, 0.6, 1.0, 0.0 }

-- Gentle, well-paced first levels: tight lots with real blockers, smooth ramp into window=2 and VIP
local INTRO = {
	{ count = 8,  colors = 3, window = 1, lot = { w = 7,  h = 8  }, size_weights = { s = 5, m = 3, l = 0 } },
	{ count = 10, colors = 3, window = 2, lot = { w = 8,  h = 10 }, size_weights = { s = 4, m = 4, l = 0 } },
	{ count = 11, colors = 4, window = 2, lot = { w = 9,  h = 11 }, size_weights = { s = 3, m = 4, l = 1 } },
	{ count = 12, colors = 4, window = 2, lot = { w = 10, h = 12 }, size_weights = { s = 3, m = 4, l = 2 } },
}

-- 7 long, so shapes don't line up with the 5-level tooth
local SHAPES = { "grid", "frames", "diagonal", "rings", "grid", "fan", "diagonal" }

local MAX_COUNT = 42 -- dense late lots: long buses and up to 9 colours

-- returns d (0..1 overall), t (position in the tooth), peak (bool)
function M.difficulty(n)
	local base = math.min(1, (n - 1) / 80)
	local t = TOOTH[(n - 1) % #TOOTH + 1]
	-- the tooth dominates: a breather late in the game is still a breather
	return math.min(1, base * 0.45 + t * 0.55), t, t >= 1
end

function M.unlocked_vip(n) return n >= config.BOOSTERS.vip.unlock_level end

function M.params(n)
	local _, t, peak = M.difficulty(n)
	local base = math.min(1, (n - 1) / 80)
	local wide = peak and n >= 30 -- 3 vehicles mixed in the queue: only late peaks, with a 5th bay
	local p = {
		seed = 1000 + n * 7717 + (M.SEEDS[n] or 0),
		template = n <= 3 and "grid" or SHAPES[(n - 1) % #SHAPES + 1],
		count = math.min(MAX_COUNT, math.floor(11 + t * 11 + base * 15)),
		colors = math.min(9, math.floor(3 + t * 2.5 + base * 2.5)),
		window = wide and 3 or 2,
		hidden = (n >= 6) and (0.04 + t * 0.10) or 0,
		garages = (n >= 10 and (n == 10 or t >= 0.6)) and ((n >= 24 and peak) and 2 or 1) or 0,
		garage_depth = n >= 35 and 4 or 3,
		belt_garages = n >= 20,
		turners = (n >= 16 and t >= 0.6) and 0.05 or 0,
		max_turners = n >= 30 and 2 or 1,
		barriers = (n >= 8 and (n == 8 or t >= 0.4)) and ((n >= 45 and t >= 0.6) and 2 or 1) or 0,
		bays = {
			open = config.BAYS_OPEN + (wide and 1 or 0),
			locked = n <= 3 and 1 or config.BAYS_LOCKED,
			vip = M.unlocked_vip(n),
		},
	}
	if wide then p.colors = math.max(p.colors, 6) end
	local intro = INTRO[n]
	if intro then
		p.count, p.colors, p.window = intro.count, intro.colors, intro.window
		p.hidden, p.turners, p.barriers, p.garages = 0, 0, 0, 0
		p.lot = intro.lot
	elseif p.count <= 10 then
		p.lot = { w = 8, h = 10 }
	elseif p.count <= 17 then
		p.lot = { w = 11, h = 14 }
	elseif p.count <= 30 then
		p.lot = { w = 13, h = 17 }
	else
		p.lot = { w = 15, h = 20 }
	end
	-- long party buses from level 12; limo-sized only on big lots
	p.size_weights = { s = 3, m = 4, l = 2 }
	if p.lot.w >= 11 and n >= 12 then p.size_weights.xl = 1.1 end
	if p.lot.w >= 15 and n >= 28 then p.size_weights.limo = 0.5 end
	if intro then p.size_weights = intro.size_weights end
	return p
end

function M.get(n)
	if M.HANDMADE[n] then return M.HANDMADE[n] end
	local level = level_gen.generate(M.params(n))
	level.number = n
	return level
end

return M
