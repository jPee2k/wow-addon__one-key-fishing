// tests/lua.mjs setLimits: a Lua test file that runs too long or makes the process too big fails with a Lua error
// instead of taking the machine's memory (docs/development.md). Run by tests/run.mjs (exports `tests`).
import assert from "node:assert/strict";
import { newState, run, setLimits } from "../lua.mjs";

export const tests = [
  {
    name: "an endless loop stops at the time limit, with the limit in the error",
    fn: () => {
      const L = newState();
      const passed = setLimits(L, { seconds: 0.2, megabytes: 1e6 });
      assert.throws(() => run(L, "while true do end", "@loop"), /test limit: the file ran longer than 0.2 s/);
      assert.match(passed(), /longer than/);
    },
  },
  {
    name: "a process past the memory limit stops the Lua code, also inside pcall and coroutines",
    fn: () => {
      const L = newState();
      const passed = setLimits(L, { seconds: 1e6, megabytes: 1 }); // any process is past 1 MB
      assert.throws(() => run(L, "local co = coroutine.wrap(function() while true do end end) co()", "@co"),
        /test limit: the test process grew past 1 MB/);
      // Past the limit it raises again at every check: a pcall that swallowed it does not let the loop go on.
      assert.throws(() => run(L, "for _ = 1, 3 do pcall(function() while true do end end) end while true do end",
        "@again"), /test limit/);
      assert.match(passed(), /MB/);
    },
  },
  {
    name: "a loop around a pcall that swallows the limit's error stops too",
    fn: () => {
      const L = newState();
      setLimits(L, { seconds: 0.2, megabytes: 1e6 });
      // Without the stop the loop runs on until its own bound and raises "loop went on".
      assert.throws(() => run(L, "local n = 0 while true do n = n + 1 "
        + "pcall(function() for _ = 1, 200000 do end end) "
        + "if n > 1000 then error('loop went on') end end", "@swallowed"), /test limit/);
    },
  },
  {
    name: "code within the limits runs as before",
    fn: () => {
      const L = newState();
      const passed = setLimits(L, { seconds: 60, megabytes: 1e6 });
      run(L, "local n = 0 for _ = 1, 1000000 do n = n + 1 end assert(n == 1000000)", "@count");
      assert.equal(passed(), null);
    },
  },
];
