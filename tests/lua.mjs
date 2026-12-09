// A small wrapper around fengari (Lua 5.3 in JavaScript), so the tests can run the addon's Lua without a game.
import fengari from "fengari";

const { lua, lauxlib, lualib, to_luastring } = fengari;

export function newState() {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  return L;
}

// How many Lua instructions run between two checks of the limits (a check costs a clock and a memory read).
const LIMIT_STEP = 100000;

// Stops a runaway test file: every LIMIT_STEP instructions a count hook (coroutines inherit it) compares the time since
// this call with `seconds` and the process's resident memory with `megabytes`. The resident memory also holds what
// V8's heap limit does not count: fengari keeps Lua strings in Uint8Arrays outside the heap, so an endless loop
// could take all the machine's memory before Node stopped it. Past a limit the hook raises a Lua error, with a
// traceback at the loop, and raises it again at every later check, so the rest of the file fails fast. A pcall
// catches the error (fengari's protected call catches every error), so a loop around a pcall (ns.Safe, test()) would
// go on: from the second raise the hook runs at every instruction, and the code that caught the error stops at once.
// Returns a function that tells which limit was passed, or null.
export function setLimits(L, { seconds, megabytes }) {
  const deadline = Date.now() + seconds * 1000;
  const maxBytes = megabytes * 1024 * 1024;
  let passed = null;
  let raised = 0;
  const hook = (state) => {
    if (!passed) {
      if (Date.now() > deadline) {
        passed = `the file ran longer than ${seconds} s`;
      } else if (process.memoryUsage.rss() > maxBytes) {
        passed = `the test process grew past ${megabytes} MB`;
      }
    }
    if (passed) {
      raised += 1;
      if (raised > 1) {
        // The first error was caught and the code went on: every instruction raises now (a coroutine has its own
        // hook, so the running thread and the main one both).
        lua.lua_sethook(L, hook, lua.LUA_MASKCOUNT, 1);
        lua.lua_sethook(state, hook, lua.LUA_MASKCOUNT, 1);
      }
      lauxlib.luaL_error(state, to_luastring("test limit: %s (an endless loop?)"), to_luastring(passed));
    }
  };
  lua.lua_sethook(L, hook, lua.LUA_MASKCOUNT, LIMIT_STEP);
  return () => passed;
}

// The error value on top of the stack as text, whatever its type; pops it.
function popError(L) {
  lauxlib.luaL_tolstring(L, -1); // pushes the value converted like tostring()
  const message = lua.lua_tojsstring(L, -1);
  lua.lua_pop(L, 2); // the converted string and the error value
  return message;
}

// Runs a chunk of Lua; throws with the Lua error message (and traceback) if it fails.
export function run(L, code, chunkName) {
  const buffer = to_luastring(code);
  if (lauxlib.luaL_loadbuffer(L, buffer, buffer.length, to_luastring(chunkName)) !== lua.LUA_OK) {
    throw new Error(popError(L));
  }
  lua.lua_getglobal(L, to_luastring("debug"));
  lua.lua_getfield(L, -1, to_luastring("traceback"));
  lua.lua_remove(L, -2);
  lua.lua_insert(L, -2); // traceback below the chunk, as the message handler
  const status = lua.lua_pcall(L, 0, 0, -2);
  if (status !== lua.LUA_OK) {
    const message = popError(L);
    lua.lua_pop(L, 1); // the traceback function
    throw new Error(message);
  }
  lua.lua_pop(L, 1);
}

export function setGlobalString(L, name, value) {
  lua.lua_pushstring(L, to_luastring(value));
  lua.lua_setglobal(L, to_luastring(name));
}

export function setGlobalNumber(L, name, value) {
  lua.lua_pushnumber(L, value);
  lua.lua_setglobal(L, to_luastring(name));
}

// Sets a global Lua array of strings.
export function setGlobalList(L, name, values) {
  lua.lua_createtable(L, values.length, 0);
  values.forEach((value, i) => {
    lua.lua_pushstring(L, to_luastring(value));
    lua.lua_rawseti(L, -2, i + 1);
  });
  lua.lua_setglobal(L, to_luastring(name));
}

export function getGlobalNumber(L, name) {
  lua.lua_getglobal(L, to_luastring(name));
  const value = lua.lua_tonumber(L, -1);
  lua.lua_pop(L, 1);
  return value;
}

// Sets a global Lua function `name(text)` that returns what `fn(text)` returns (a string, or nil).
export function setGlobalStringFunction(L, name, fn) {
  lua.lua_pushcfunction(L, (state) => {
    const result = fn(lauxlib.luaL_checkstring(state, 1) ? lua.lua_tojsstring(state, 1) : "");
    if (typeof result === "string") {
      lua.lua_pushstring(state, to_luastring(result));
    } else {
      lua.lua_pushnil(state);
    }
    return 1;
  });
  lua.lua_setglobal(L, to_luastring(name));
}
