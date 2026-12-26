-- Colour ids (sim) -> tints (view). Bright toy plastic.
local M = {}

local function hex(s, a)
	return vmath.vector4(tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, a or 1)
end
M.hex = hex

-- Buses and passengers: nine colours that stay apart on a small screen
M.COLORS = {
	hex("ff3b4e"), -- coral red
	hex("1f80ff"), -- blue
	hex("ffbd00"), -- sunshine yellow
	hex("2fc24a"), -- green
	hex("9b51e0"), -- vivid purple
	hex("ff5ca8"), -- candy pink
	hex("ff7b1c"), -- tangerine orange
	hex("19cfc6"), -- turquoise
	hex("eef2f7"), -- pearl cream
}
M.HIDDEN = hex("333a45")
M.WHITE = hex("ffffff")
M.HIDDEN_MARK = hex("aab6c8")

M.GOLD = hex("ffb800")
M.BADGE = hex("ff3b4e")
M.CREAM = hex("ffffff")
M.INK = hex("33415c") -- words on light windows
M.DIM = vmath.vector4(0.08, 0.12, 0.18, 0.72)

M.BUTTONS = { vip = hex("ff9f1a"), arrange = hex("4fa3ff"), jumble = hex("2ed573") }
M.BUTTON_OFF = hex("94a3b8")
M.BUTTON_OK = hex("2ed573")
M.BUTTON_NEUTRAL = hex("475569")

function M.of(id) return M.COLORS[id] or M.HIDDEN end

return M
