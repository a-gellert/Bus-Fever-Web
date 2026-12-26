// Writes the prefabs that differ only by their model: vehicles, passengers, props, and the factories in level.go.
// Usage: node tools/gen_entities.js        (after adding a model in tools/blender/gen_models.py)
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const models = fs.readdirSync(path.join(ROOT, 'assets/models')).filter((f) => f.endsWith('.glb')).map((f) => f.slice(0, -4))
  .filter((n) => n !== 'passenger' && n !== 'barrier'); // models of the first version, not used
const write = (file, text) => {
  fs.mkdirSync(path.dirname(path.join(ROOT, file)), { recursive: true });
  fs.writeFileSync(path.join(ROOT, file), text);
};

// glTF is Y-up, the game is Z-up
const modelGo = (name, material = 'toy') => `embedded_components {
  id: "model"
  type: "model"
  data: "mesh: \\"/assets/models/${name}.glb\\"\\n"
  "name: \\"${name}\\"\\n"
  "materials {\\n"
  "  name: \\"default\\"\\n"
  "  material: \\"/assets/materials/${material}.material\\"\\n"
  "}\\n"
  ""
  rotation {
    x: 0.70710677
    y: 0.0
    z: 0.0
    w: 0.70710677
  }
}
`;

const factories = [];
for (const name of models) {
  if (name === 'ground') write('entities/ground/ground.go', modelGo(name, 'ground'));
  else if (name.startsWith('bus_')) write(`entities/bus/bus_mesh_${name.slice(4)}.go`, modelGo(name));
  else {
    const file = name.startsWith('passenger') ? `entities/passenger/${name}.go` : `entities/prop/${name}.go`;
    write(file, modelGo(name));
    factories.push([name, 'factory', '/' + file]);
  }
}

const LAYERS = [['', 'tile/tile', 'panel/panel'], ['overlay_', 'overlay/overlay_tile', 'overlay/overlay_panel'], ['hud_', 'hud/hud_tile', 'hud/hud_panel']];
const all = [
  ...['s', 'm', 'l', 'limo', 'xl'].map((s) => [`bus_${s}`, 'collectionfactory', `/entities/bus/bus_${s}.collection`]),
  ...LAYERS.flatMap(([p, tile, panel]) => [[p + 'tile', 'factory', `/entities/${tile}.go`], [p + 'panel', 'factory', `/entities/${panel}.go`]]),
  ...factories,
];
write('entities/level/level.go', `components {
  id: "level"
  component: "/entities/level/level.script"
}
` + all.map(([id, type, proto]) => `embedded_components {
  id: "${id}_factory"
  type: "${type}"
  data: "prototype: \\"${proto}\\"\\n"
  ""
}
`).join(''));
console.log(`${models.length} models, ${all.length} factories`);
