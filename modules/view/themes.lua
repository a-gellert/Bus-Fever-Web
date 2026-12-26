-- Locations: colours of the ground, road, lot and walkway, light, decor and what drifts in the air.
-- A location lasts LEVELS_EACH levels. Pure data plus one lookup (hex strings, turned into vectors by the views).
local M = {}

M.LEVELS_EACH = 5
M.ORDER = { "park", "beach", "autumn", "sakura", "desert", "winter", "candy", "night" }

-- Decor entry: model, r = radius on the ground (model units), h = height, s = {min, max} scale, w = weight,
-- tint = colours for the painted parts, face = looks at the camera, max = at most so many per level
local GREENS = { "4fae3f", "5fbf4a", "3f9c48" }

M.LIST = {
	park = {
		ground = { "8edb5a", "7fd050" }, pattern = { 3.2, 0.6, 1.5, 0.55 }, tiles = { 1, 0 },
		speck = { "ffffff", "ffe37a", density = 0.10, cell = 1.05, r = 0.085, stretch = 0 },
		road = "667388", edge = "f3f6fb", line = "ffffff",
		lot = { "e3ebf4", "dbe4ef", "ffffff" },
		walk = { "fff3da", "f8e6c2", "ffffff", "ff8f6b" },
		sun = { "9a917b", "9aa6b8", "6f7f66" }, clouds = 0.10,
		block = "block_hedge", block_tint = "4fae3f",
		center = { { "fountain", r = 0.92, s = 1.15 }, { "tree_round", r = 0.62, s = 1.25, tint = GREENS } },
		decor = {
			{ "tree_round", r = 0.60, h = 1.6, s = { 0.75, 1.05 }, w = 3, tint = GREENS },
			{ "tree_tall", r = 0.36, h = 1.7, s = { 0.7, 0.95 }, w = 2, tint = { "3f9c48", "57b25a" } },
			{ "bush", r = 0.50, h = 0.6, s = { 0.7, 1.0 }, w = 4, tint = GREENS },
			{ "flowers", r = 0.42, h = 0.3, s = { 0.8, 1.15 }, w = 4, tint = { "5fbf4a" } },
			{ "bench", r = 0.55, h = 0.6, s = { 0.9, 1.0 }, w = 1, face = true, max = 2 },
			{ "lamp", r = 0.2, h = 1.6, s = { 0.75, 0.85 }, w = 1, max = 3 },
			{ "mushroom", r = 0.35, h = 0.5, s = { 0.5, 0.7 }, w = 1, max = 2 },
		},
		air = { "petal", { "ffffff", "ffe37a" }, n = 6, size = 0.22, fall = 0.5, drift = 0.7 },
	},
	beach = {
		ground = { "ffe2a4", "f8d48c" }, pattern = { 2.6, 0.8, 0.9, 0.16 }, tiles = { 1, 0 },
		speck = { "fff6dd", "e9b872", density = 0.16, cell = 0.95, r = 0.08, stretch = 0.6 },
		road = "7b8ba3", edge = "fff8e8", line = "ffffff",
		lot = { "dff2f7", "d3ebf3", "ffffff" },
		walk = { "f0c48c", "e4b275", "fffdf5", "36bfd6" },
		sun = { "a69a78", "9caab8", "8f8262" }, clouds = 0.06, water = "35c3e6",
		block = "block_logs",
		center = { { "sandcastle", r = 0.56, s = 1.35 }, { "parasol", r = 0.80, s = 1.1, tint = { "ff5a5f" }, face = true } },
		decor = {
			{ "palm", r = 0.45, h = 1.5, s = { 0.9, 1.25 }, w = 4, tint = { "43b04a", "57c04e" } },
			{ "parasol", r = 0.80, h = 1.2, s = { 0.75, 0.9 }, w = 3, tint = { "ff5a5f", "2fa8ff", "ff9f1f", "2fc77a" }, face = true },
			{ "beach_ball", r = 0.26, h = 0.5, s = { 0.8, 1.1 }, w = 2, max = 4 },
			{ "surfboard", r = 0.5, h = 0.1, s = { 0.9, 1.0 }, w = 1, tint = { "ff7ab0", "36c5b0", "ffb52e" }, max = 2 },
			{ "sandcastle", r = 0.56, h = 0.8, s = { 0.7, 0.8 }, w = 1, max = 1 },
			{ "rock", r = 0.55, h = 0.4, s = { 0.45, 0.7 }, w = 2, tint = { "c9b79b", "b8aa98" } },
			{ "kiosk", r = 0.62, h = 1.3, s = { 1.0, 1.1 }, w = 1, tint = { "ff7ab0" }, face = true, max = 1 },
		},
		air = { "puff", { "ffffff" }, n = 5, size = 0.16, fall = 0.15, drift = 1.0 },
	},
	autumn = {
		ground = { "e6b45a", "d99f49" }, pattern = { 2.8, 0.8, 1.5, 0.30 }, tiles = { 1, 0 },
		speck = { "e2622d", "f7d047", density = 0.42, cell = 0.80, r = 0.12, stretch = 0.8 },
		road = "6d6b7a", edge = "f7ecdc", line = "ffe9c4",
		lot = { "efe6da", "e7dccd", "ffffff" },
		walk = { "f6dcc0", "ecc9a3", "fff6ea", "c8553d" },
		sun = { "a88c66", "a39c9c", "7d6a52" }, clouds = 0.10,
		block = "block_logs",
		center = { { "tree_round", r = 0.62, s = 1.35, tint = { "ef6a2a" } }, { "pumpkin", r = 0.34, s = 1.8 } },
		decor = {
			{ "tree_round", r = 0.60, h = 1.6, s = { 0.8, 1.1 }, w = 4, tint = { "ef6a2a", "f2a02c", "d9482f", "f4c234" } },
			{ "tree_tall", r = 0.36, h = 1.7, s = { 0.75, 1.0 }, w = 2, tint = { "f4c234", "ef7f2a" } },
			{ "bush", r = 0.50, h = 0.6, s = { 0.6, 0.9 }, w = 2, tint = { "d9482f", "f2a02c" } },
			{ "pumpkin", r = 0.34, h = 0.5, s = { 0.7, 1.15 }, w = 3 },
			{ "mushroom", r = 0.42, h = 0.5, s = { 0.6, 0.95 }, w = 3 },
			{ "log", r = 0.55, h = 0.4, s = { 0.8, 1.0 }, w = 1, max = 2 },
			{ "bench", r = 0.55, h = 0.6, s = { 0.9, 1.0 }, w = 1, face = true, max = 1 },
		},
		air = { "leaf", { "ef6a2a", "f4c234", "d9482f" }, n = 12, size = 0.34, fall = 0.9, drift = 0.5 },
	},
	sakura = {
		ground = { "a9dc86", "98d078" }, pattern = { 3.0, 0.7, 1.4, 0.25 }, tiles = { 1, 0 },
		speck = { "ffb7d2", "ffe1ec", density = 0.38, cell = 0.80, r = 0.10, stretch = 0.6 },
		road = "77748a", edge = "fff3f7", line = "ffdce8",
		lot = { "f3ebf3", "ecdfeb", "ffffff" },
		walk = { "f1eadf", "e2d7c8", "ffffff", "f2789f" },
		sun = { "a08f88", "a3a5b8", "7f7a72" }, clouds = 0.08,
		block = "block_hedge", block_tint = "f58ab0",
		center = { { "torii", r = 0.72, s = 1.35, face = true }, { "tree_round", r = 0.62, s = 1.35, tint = { "ff9ec2" } } },
		decor = {
			{ "tree_round", r = 0.60, h = 1.6, s = { 0.8, 1.15 }, w = 5, tint = { "ff9ec2", "ffb3cf", "f988b4" } },
			{ "bamboo", r = 0.35, h = 1.2, s = { 0.8, 1.05 }, w = 3, tint = { "6fbf4f", "86cf5c" } },
			{ "stone_lantern", r = 0.36, h = 1.2, s = { 0.7, 0.9 }, w = 2, max = 3 },
			{ "bush", r = 0.50, h = 0.6, s = { 0.6, 0.9 }, w = 2, tint = { "f58ab0", "6fbf4f" } },
			{ "rock", r = 0.55, h = 0.4, s = { 0.45, 0.7 }, w = 2, tint = { "aeb4bd", "9da5b0" } },
			{ "flowers", r = 0.42, h = 0.3, s = { 0.8, 1.0 }, w = 2, tint = { "7cc75f" } },
		},
		air = { "petal", { "ffc1d8", "ff9ec2", "ffffff" }, n = 14, size = 0.26, fall = 0.7, drift = 0.8 },
	},
	desert = {
		ground = { "f3b56b", "e7a157" }, pattern = { 3.4, 0.9, 1.1, 0.22 }, tiles = { 1, 0 },
		speck = { "ffd79a", "c97f3e", density = 0.14, cell = 1.1, r = 0.09, stretch = 0.4 },
		road = "80706e", edge = "ffe9c9", line = "ffd98a",
		lot = { "f7e5c9", "f0d9b6", "fff7e6" },
		walk = { "e98f5e", "dc7c4b", "fff0d4", "2fb7ae" },
		sun = { "ab946a", "a59a94", "90704f" }, clouds = 0.0,
		block = "block_stripes",
		center = { { "cactus", r = 0.50, s = 1.5, tint = { "3fae6a" }, face = true }, { "rock", r = 0.58, s = 1.5, tint = { "cf7b4a" } } },
		decor = {
			{ "cactus", r = 0.46, h = 1.2, s = { 0.8, 1.15 }, w = 4, tint = { "3fae6a", "57b85a" }, face = true },
			{ "cactus_ball", r = 0.42, h = 0.5, s = { 0.7, 1.05 }, w = 4, tint = { "57b85a", "3fae6a" } },
			{ "rock", r = 0.55, h = 0.4, s = { 0.6, 1.25 }, w = 5, tint = { "cf7b4a", "b9673f", "dd9a63" } },
			{ "log", r = 0.55, h = 0.4, s = { 0.7, 0.9 }, w = 1, max = 2 },
		},
		air = { "puff", { "ffe3b3" }, n = 8, size = 0.14, fall = 0.05, drift = 1.8 },
	},
	winter = {
		ground = { "f2f8ff", "dceaf8" }, pattern = { 3.0, 0.8, 1.4, 0.10 }, tiles = { 1, 0 },
		speck = { "c4daf0", "ffffff", density = 0.16, cell = 0.95, r = 0.10, stretch = 0.3 },
		road = "6e83a1", edge = "ffffff", line = "e6f2ff",
		lot = { "d7e6f6", "cbdef2", "ffffff" },
		walk = { "c98d5f", "b97b4f", "ffffff", "e5484d" },
		sun = { "8d8c8c", "a4b2c8", "8c9bb2" }, clouds = 0.0,
		block = "block_candy",
		center = { { "fir", r = 0.60, s = 1.6, tint = { "2f9a72" } }, { "snowman", r = 0.42, s = 1.5, face = true } },
		decor = {
			{ "fir", r = 0.56, h = 1.4, s = { 0.8, 1.2 }, w = 6, tint = { "2f9a72", "3aa880", "e8f4fb" } },
			{ "snowman", r = 0.38, h = 1.3, s = { 0.8, 1.0 }, w = 2, face = true, max = 2 },
			{ "gift", r = 0.36, h = 0.6, s = { 0.6, 0.95 }, w = 3, tint = { "ff5a5f", "2fa8ff", "35c46a", "9b5de5" }, max = 6 },
			{ "rock", r = 0.55, h = 0.4, s = { 0.5, 0.9 }, w = 2, tint = { "e8f2fb" } },
			{ "candy_cane", r = 0.25, h = 1.0, s = { 0.8, 1.0 }, w = 2, face = true, max = 4 },
			{ "lamp", r = 0.2, h = 1.6, s = { 0.75, 0.85 }, w = 1, max = 2 },
		},
		air = { "puff", { "ffffff" }, n = 26, size = 0.17, fall = 1.1, drift = 0.35 },
	},
	candy = {
		ground = { "ffc4dd", "ffb2d2" }, pattern = { 3.0, 0.3, 1.2, 0.75 }, tiles = { 1, 0 },
		speck = { "ffffff", "fff2a8", density = 0.26, cell = 1.0, r = 0.10, stretch = 0 },
		road = "9a7bc8", edge = "fff5fb", line = "ffffff",
		lot = { "fff3d9", "ffe9c4", "ffffff" },
		walk = { "c4f0e4", "a9e6d6", "ffffff", "ff6fa8" },
		sun = { "9d9086", "aca6bc", "9a7f94" }, clouds = 0.0,
		block = "block_candy",
		center = { { "cupcake", r = 0.36, s = 2.0, tint = { "ff8fbd" } }, { "donut", r = 0.48, s = 1.6, tint = { "ff7ab0" } } },
		decor = {
			{ "lollipop", r = 0.38, h = 1.4, s = { 0.9, 1.25 }, w = 4, tint = { "ff5f9e", "4bb8ff", "ffb01f", "8a6bff", "35c98a" }, face = true },
			{ "donut", r = 0.48, h = 0.4, s = { 0.7, 1.0 }, w = 3, tint = { "ff7ab0", "8a5a44", "6fd0c0" } },
			{ "cupcake", r = 0.34, h = 0.8, s = { 0.9, 1.2 }, w = 3, tint = { "ff8fbd", "8fd8ff", "ffe08a" } },
			{ "gumdrop", r = 0.42, h = 0.4, s = { 0.7, 1.1 }, w = 4, tint = { "8a6bff", "35c98a", "ff9f1f", "ff5f9e" } },
			{ "candy_cane", r = 0.25, h = 1.0, s = { 0.9, 1.2 }, w = 3, face = true },
			{ "tree_round", r = 0.60, h = 1.6, s = { 0.8, 1.0 }, w = 1, tint = { "b48cff", "8be0d0" }, max = 3 },
		},
		air = { "star", { "ffffff" }, n = 6, size = 0.22, fall = 0.4, drift = 0.5 },
	},
	night = {
		ground = { "3d4a80", "374374" }, pattern = { 4.0, 0.5, 1.5, 0.0 }, tiles = { 1.15, 0.14 },
		speck = { "6f83c8", "ffe08a", density = 0.0, cell = 1.0, r = 0.08, stretch = 0 },
		road = "2f3760", edge = "8e9ce0", line = "ffd96a",
		lot = { "5a6aa8", "53629d", "b9c6ff" },
		walk = { "8b9ae0", "7a89d2", "e4e9ff", "ff6fd0" },
		sun = { "6b6a86", "9aa0cc", "6a6fa0" }, clouds = 0.0, dark = true,
		block = "block_stripes",
		center = { { "fountain", r = 0.92, s = 1.15 }, { "kiosk", r = 0.70, s = 1.35, tint = { "ff5fa8" }, face = true } },
		decor = {
			{ "lamp", r = 0.22, h = 1.6, s = { 0.95, 1.05 }, w = 3, glow = "ffd98a", max = 7 },
			{ "planter", r = 0.42, h = 0.9, s = { 0.8, 1.0 }, w = 4, tint = { "3aa06a", "4a8fd0", "b05fc8" } },
			{ "neon_sign", r = 0.45, h = 1.2, s = { 0.9, 1.05 }, w = 2, tint = { "ff5fd0", "4be0ff", "8dff6a" }, face = true, max = 3, glow = "ff7fe0" },
			{ "kiosk", r = 0.62, h = 1.3, s = { 1.0, 1.1 }, w = 1, tint = { "ff5fa8", "35c9c0" }, face = true, max = 1 },
			{ "traffic_light", r = 0.2, h = 1.4, s = { 0.9, 1.0 }, w = 1, face = true, max = 2 },
			{ "hydrant", r = 0.2, h = 0.6, s = { 0.9, 1.1 }, w = 1, max = 3 },
			{ "bench", r = 0.55, h = 0.6, s = { 0.9, 1.0 }, w = 1, face = true, max = 2 },
		},
		air = { "glow", { "ffe9a8", "9be8ff" }, n = 10, size = 0.30, fall = -0.15, drift = 0.3 },
	},
}

function M.key(level)
	return M.ORDER[math.floor((level - 1) / M.LEVELS_EACH) % #M.ORDER + 1]
end

function M.get(level)
	return M.LIST[M.key(level)]
end

-- first level of a new location (not the very first one)
function M.is_new(level)
	return level > 1 and (level - 1) % M.LEVELS_EACH == 0
end

return M
