-- The walkway as one mesh: paving rows, a raised kerb of alternating stones, round ends.
-- build() is pure (arrays of numbers), show() puts them into the mesh component of /walkway.
local M = {}

local PI = math.pi

-- c = { slab_a, slab_b, kerb_a, kerb_b } as {r, g, b}; row = length of one paving row
function M.build(path, width, row, c)
	local pos, nor, col = {}, {}, {}
	local n = 0
	local function vert(x, y, z, nx, ny, nz, k)
		pos[n * 3 + 1], pos[n * 3 + 2], pos[n * 3 + 3] = x, y, z
		nor[n * 3 + 1], nor[n * 3 + 2], nor[n * 3 + 3] = nx, ny, nz
		col[n * 4 + 1], col[n * 4 + 2], col[n * 4 + 3], col[n * 4 + 4] = k[1], k[2], k[3], 1
		n = n + 1
	end
	local function quad(a, b, d, e, nx, ny, nz, k) -- a b on one side, e d on the other
		vert(a[1], a[2], a[3], nx, ny, nz, k); vert(b[1], b[2], b[3], nx, ny, nz, k); vert(d[1], d[2], d[3], nx, ny, nz, k)
		vert(a[1], a[2], a[3], nx, ny, nz, k); vert(d[1], d[2], d[3], nx, ny, nz, k); vert(e[1], e[2], e[3], nx, ny, nz, k)
	end

	local half = width * 0.5
	local kerb = width * 0.085
	local low, high = width * 0.03, width * 0.075
	local inner = half - kerb

	-- centre line samples
	local steps = math.max(8, math.floor(path.length / (row * 0.5) + 0.5))
	local ds = path.length / steps
	local P = {}
	for i = 0, steps do
		local x, y = path:pos(i * ds)
		local a = path:heading(i * ds, math.min(ds, 6))
		P[i] = { x, y, -math.sin(a), math.cos(a), a }
	end
	local function side(p, d, z) return { p[1] + p[3] * d, p[2] + p[4] * d, z } end

	-- paving: rows of three slabs, every other one darker
	for i = 1, steps do
		local a, b = P[i - 1], P[i]
		local rowi = math.floor((i - 1) / 2)
		for k = 0, 2 do
			local d0, d1 = -inner + 2 * inner * k / 3, -inner + 2 * inner * (k + 1) / 3
			quad(side(a, d1, low), side(a, d0, low), side(b, d0, low), side(b, d1, low), 0, 0, 1, (rowi + k) % 2 == 0 and c[1] or c[2])
		end
	end

	-- outline of the kerb: along one side, round the head, back along the other, round the tail
	local ring = {}
	for i = 0, steps do ring[#ring + 1] = { P[i][1], P[i][2], P[i][3], P[i][4] } end
	local function cap(p, from)
		for j = 1, 9 do
			local a = from - PI * j / 10
			ring[#ring + 1] = { p[1], p[2], math.cos(a), math.sin(a) }
		end
	end
	cap(P[steps], P[steps][5] + PI * 0.5)
	for i = steps, 0, -1 do ring[#ring + 1] = { P[i][1], P[i][2], -P[i][3], -P[i][4] } end
	cap(P[0], P[0][5] - PI * 0.5)
	ring[#ring + 1] = ring[1]
	for i = 2, #ring do
		local a, b = ring[i - 1], ring[i]
		local k = math.floor(i / 2) % 2 == 0 and c[3] or c[4]
		local nx, ny = (a[3] + b[3]) * 0.5, (a[4] + b[4]) * 0.5
		quad(side(a, half, high), side(a, inner, high), side(b, inner, high), side(b, half, high), 0, 0, 1, k)
		quad(side(a, half, 0), side(a, half, high), side(b, half, high), side(b, half, 0), nx, ny, 0.2, k)
		quad(side(a, inner, high), side(a, inner, low), side(b, inner, low), side(b, inner, high), -nx, -ny, 0.2, k)
	end
	-- floor of the two round ends
	for _, e in ipairs({ { P[steps], P[steps][5] + PI * 0.5 }, { P[0], P[0][5] - PI * 0.5 } }) do
		local p, from = e[1], e[2]
		for j = 1, 10 do
			local a, b = from - PI * (j - 1) / 10, from - PI * j / 10
			vert(p[1], p[2], low, 0, 0, 1, c[1])
			vert(p[1] + math.cos(b) * inner, p[2] + math.sin(b) * inner, low, 0, 0, 1, c[1])
			vert(p[1] + math.cos(a) * inner, p[2] + math.sin(a) * inner, low, 0, 0, 1, c[1])
		end
	end
	return { n = n, position = pos, normal = nor, color = col, floor = low }
end

local serial, current = 0, nil

function M.show(url, mesh)
	local buf = buffer.create(mesh.n, {
		{ name = hash("position"), type = buffer.VALUE_TYPE_FLOAT32, count = 3 },
		{ name = hash("normal"), type = buffer.VALUE_TYPE_FLOAT32, count = 3 },
		{ name = hash("color"), type = buffer.VALUE_TYPE_FLOAT32, count = 4 },
	})
	for _, name in ipairs({ "position", "normal", "color" }) do
		local stream, data = buffer.get_stream(buf, hash(name)), mesh[name]
		for i = 1, #data do stream[i] = data[i] end
	end
	serial = serial + 1
	local path = "/walkway_" .. serial .. ".bufferc"
	local res = resource.create_buffer(path, { buffer = buf })
	go.set(url, "vertices", res)
	if current then resource.release(current) end
	current = path
end

return M
