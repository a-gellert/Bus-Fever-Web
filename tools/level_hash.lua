-- Prints a fingerprint of every campaign level (modules/meta/fingerprint.lua).
local fingerprint = require("modules.meta.fingerprint")
for n = tonumber(os.getenv("START") or 1), tonumber(os.getenv("END") or 200) do print(fingerprint.of(n)) end
