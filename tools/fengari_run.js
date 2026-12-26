// Fallback Lua for machines without LuaJIT: node tools/fengari_run.js file.lua
const { lua, lauxlib, lualib, to_luastring } = require('fengari');

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);
lauxlib.luaL_dostring(L, to_luastring(`package.path = "./?.lua;" .. package.path
  if not math.pow then math.pow = function(a, b) return a ^ b end end`));
if (lauxlib.luaL_dofile(L, to_luastring(process.argv[2])) !== lua.LUA_OK) {
  console.error(lua.lua_tojsstring(L, -1));
  process.exit(1);
}
