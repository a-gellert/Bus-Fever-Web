// Writes assets/fonts/main.font with every glyph the UI strings need.
// usage (from the project root): node tools/gen_font.js
// Glyphs: printable ASCII plus every other character used in modules/view/i18n.lua
// (all 5 store languages: en, ru, tr, de, es) and the letters player names are made of.
// Font: Nunito Black (SIL OFL 1.1, assets/fonts/LICENSE-Nunito.txt), rounded and soft.
const fs = require("fs");

let chars = "";
for (let c = 32; c < 127; c++) chars += String.fromCharCode(c);
const used = new Set([...fs.readFileSync("modules/view/i18n.lua", "utf8")].filter((ch) => ch.codePointAt(0) > 126));
// names of other players in the leaderboard: all of the Russian alphabet and Western European letters
for (let c = 0x410; c <= 0x44f; c++) used.add(String.fromCharCode(c));
for (let c = 0xc0; c <= 0xff; c++) if (c !== 0xd7 && c !== 0xf7) used.add(String.fromCharCode(c));
used.add("Ё").add("ё");
// upper and lower case of every letter stays safe for future strings
for (const ch of [...used]) {
	used.add(ch.toUpperCase());
	used.add(ch.toLowerCase());
}
chars += [...used].filter((ch) => ch.length === 1 && ch.codePointAt(0) > 126).sort().join("");

// protobuf text format: octal escapes for non-ASCII bytes, like the Defold editor writes
const esc = [...Buffer.from(chars, "utf8")]
	.map((b) => {
		if (b === 0x22) return '\\"';
		if (b === 0x5c) return "\\\\";
		if (b < 32 || b > 126) return "\\" + b.toString(8).padStart(3, "0");
		return String.fromCharCode(b);
	})
	.join("");

const font = [
	'font: "/assets/fonts/Nunito-Black.ttf"',
	'material: "/builtins/fonts/font-df.material"',
	"size: 40",
	"antialias: 1",
	"alpha: 1.0",
	"outline_alpha: 1.0",
	"outline_width: 4.0",
	"shadow_alpha: 0.0",
	"shadow_blur: 0",
	"output_format: TYPE_DISTANCE_FIELD",
	"render_mode: MODE_MULTI_LAYER",
	`characters: "${esc}"`,
	"",
].join("\n");
fs.writeFileSync("assets/fonts/main.font", font, "utf8");
console.log(`${[...chars].length} glyphs written to assets/fonts/main.font`);
