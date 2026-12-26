-- Campaign: level number -> generator params on a sawtooth difficulty curve.
-- Every level is solvable without boosters (level_gen guarantee); peaks alternate with breathers.
-- Tune with tests/test_difficulty.lua (casual-player fail rates), not by feel alone.
-- Hand-made levels can override any number: put plain level data into HANDMADE[n].
local config = require("modules.config")
local level_gen = require("modules.sim.level_gen")

local M = {}

M.HANDMADE = {}

-- Per-level seed offsets picked by tools/tune_levels.lua. A plain require on purpose: the Defold builder
-- packs only the modules it finds in such lines, inside pcall(require, ...) it misses the file.
M.SEEDS = require("modules.meta.level_seeds")

-- 0..1 inside a 5-level tooth: 3 rising, 4 = peak, 5 = breather
local TOOTH = { 0.2, 0.4, 0.6, 1.0, 0.0 }

-- Gentle, well-paced first levels: tight lots with real blockers, smooth ramp into window=2 and VIP
local INTRO = {
	{ template = "grid",     count = 8,  colors = 3, window = 1, size_weights = { s = 5, m = 3 } },
	{ template = "windmill", count = 10, colors = 3, window = 2, size_weights = { s = 4, m = 4 } },
	{ template = "frames",   count = 11, colors = 4, window = 2, size_weights = { s = 3, m = 4, l = 1 } },
	{ template = "diagonal", count = 12, colors = 4, window = 2, size_weights = { s = 3, m = 4, l = 2 } },
}

-- 23 shapes: a prime number, so a shape meets every step of the 5-level tooth and every location.
-- Neighbours differ in kind: straight lanes, round shapes, slanted rows, figures.
local SHAPES = { "rings", "herringbone", "hexagon", "basket", "heart", "carpark", "galaxy", "diagonal", "wheel", "arrows",
	"clover", "grid", "spiral", "bowtie", "windmill", "rainbow", "diamond", "zigzag", "sun", "frames", "star", "waves", "fan" }
M.SHAPES = SHAPES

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
		template = SHAPES[(n - 5) % #SHAPES + 1],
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
		p.template, p.count, p.colors, p.window = intro.template, intro.count, intro.colors, intro.window
		p.hidden, p.turners, p.barriers, p.garages = 0, 0, 0, 0
	end
	-- long party buses from level 12, limousines from 28
	p.size_weights = { s = 3, m = 4, l = 2 }
	if n >= 12 then p.size_weights.xl = 1.1 end
	if n >= 28 then p.size_weights.limo = 0.5 end
	if intro then p.size_weights = intro.size_weights end
	return p
end

-- The curve is flat after level 81, so shapes and teeth repeat every 23 * 5 levels. Past the tuned
-- range the last such lap is played again: nobody meets a level with an unchecked fail rate.
local LAP = #SHAPES * #TOOTH
function M.source(n)
	local tuned = #M.SEEDS
	if n <= tuned or tuned < 81 + LAP - 1 then return n end
	return tuned - LAP + 1 + (n - tuned - 1) % LAP
end

function M.get(n)
	if M.HANDMADE[n] then return M.HANDMADE[n] end
	local level = level_gen.generate(M.params(M.source(n)))
	level.number = n
	return level
end

return M
