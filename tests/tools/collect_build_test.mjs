// Collection mode outside the packages (specs/045-collection-mode, contracts/build.md): the switch, the files of
// Collect/, the installed copy and the rules of npm run check. Every folder here is a temporary one.
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import {
  ADDON_DIR, ROOT, TOC, addonLanguages, collectFiles, collectMissing, collectProblems, collectTextProblems, collectToc,
  collectWanted, envValue, installFiles, packageEntries,
} from "../../tools/addon.mjs";

// Runs fn(dir) in a new temporary folder, removed after it.
function inTemp(fn) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "okf-collect-"));
  try {
    return fn(dir);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

// Writes { "a/b.lua": text } under dir.
function write(dir, files) {
  for (const [file, text] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(dir, file)), { recursive: true });
    fs.writeFileSync(path.join(dir, file), text);
  }
}

// Every file under dir: { "a/b.lua": text }.
function read(dir, prefix = "", out = {}) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.isDirectory()) {
      read(path.join(dir, entry.name), `${prefix}${entry.name}/`, out);
    } else {
      out[prefix + entry.name] = fs.readFileSync(path.join(dir, entry.name), "utf8");
    }
  }
  return out;
}

const LOCALES = addonLanguages().filter((code) => code !== "enUS").map((code) => `Locales/${code}.lua`);
const FULL_SET = ["Locales/enUS.lua", ...LOCALES, "Mode.lua", "Reminder.lua", "Page.lua"];

export const tests = [
  {
    name: "a setting comes from the environment, then from the last line of the file, without quotes",
    fn: () => inTemp((dir) => {
      const file = path.join(dir, "settings");
      const name = "OKF_TEST_SETTING";
      assert.equal(envValue(name, file), null, "no file");
      fs.writeFileSync(file, `# ${name}=0\r\n${name}=1\r\n ${name} = "a b" \r\nX${name}=2\r\n`);
      assert.equal(envValue(name, file), "a b");
      process.env[name] = "env";
      try {
        assert.equal(envValue(name, file), "env");
      } finally {
        delete process.env[name];
      }
      assert.equal(envValue("OKF_TEST_OTHER", file), null, "not in the file");
      fs.writeFileSync(file, `${name}=\n`);
      assert.equal(envValue(name, file), null, "empty");
    }),
  },
  {
    name: "the files of the mode come in load order; a part of them or no folder gives what exists",
    fn: () => inTemp((dir) => {
      assert.deepEqual(collectFiles(dir), []);
      assert.deepEqual(collectMissing(dir), FULL_SET);
      write(dir, { "Collect/Page.lua": "", "Collect/Mode.lua": "", "Collect/Locales/enUS.lua": "" });
      assert.deepEqual(collectFiles(dir), ["Locales/enUS.lua", "Mode.lua", "Page.lua"]);
      assert.deepEqual(collectMissing(dir), [...LOCALES, "Reminder.lua"]);
      write(dir, Object.fromEntries(FULL_SET.map((file) => [`Collect/${file}`, ""])));
      assert.deepEqual(collectFiles(dir), FULL_SET);
      assert.deepEqual(collectMissing(dir), []);
    }),
  },
  {
    name: "a Lua file the mode does not know is an error that names it",
    fn: () => {
      for (const file of ["Spike.lua", "Locales/xxXX.lua"]) {
        inTemp((dir) => {
          write(dir, { [`Collect/${file}`]: "" });
          assert.throws(() => collectFiles(dir), (error) => error.message.includes(file));
        });
      }
    },
  },
  {
    name: "the installed TOC gets the mode's lines at its end, with its own line ends",
    fn: () => {
      for (const eol of ["\n", "\r\n"]) {
        const toc = ["## Title: X", "Core\\Core.lua", ""].join(eol);
        for (const text of [toc, toc.slice(0, -eol.length)]) {
          const lines = collectToc(text, ["Locales/enUS.lua", "Mode.lua"]).split(eol);
          assert.deepEqual(lines.slice(0, 2), ["## Title: X", "Core\\Core.lua"]);
          assert.ok(lines[2].startsWith("# "), "a comment line");
          assert.deepEqual(lines.slice(3), ["Collect\\Locales\\enUS.lua", "Collect\\Mode.lua", ""]);
          assert.ok(!lines.some((line) => /[\r\n]/.test(line)), "no mixed line ends");
        }
      }
    },
  },
  {
    name: "a package of the real TOC holds nothing of the mode, and no packaging tool knows it",
    fn: () => {
      const entries = packageEntries(fs.readFileSync(path.join(ADDON_DIR, TOC), "utf8"));
      assert.ok(entries.length > 100);
      assert.ok(!entries.some(({ from, to }) => /collect\//i.test(from) || /collect\//i.test(to)));
      for (const tool of ["build.mjs", "link.mjs"]) {
        assert.doesNotMatch(fs.readFileSync(path.join(ROOT, "tools", tool), "utf8"), /collect/i, tool);
      }
      assert.doesNotMatch(packageEntries.toString(), /collect/i);
    },
  },
  {
    name: "only the value 1 asks for the mode",
    fn: () => inTemp((dir) => {
      const old = process.env.OKF_COLLECT;
      delete process.env.OKF_COLLECT;
      try {
        const file = path.join(dir, "env");
        assert.equal(collectWanted(file), false);
        for (const [value, wanted] of [["1", true], ["0", false], ["", false], ["true", false]]) {
          fs.writeFileSync(file, `OKF_COLLECT=${value}\n`);
          assert.equal(collectWanted(file), wanted, value);
        }
      } finally {
        if (old !== undefined) {
          process.env.OKF_COLLECT = old;
        }
      }
    }),
  },
  {
    name: "an installed copy is the built one; with the mode only Collect/ and the TOC's last lines are more",
    fn: () => inTemp((dir) => {
      const built = { [TOC]: "## Title: X\nCore\\Core.lua\n", "Core/Core.lua": "core", "Media/a.ogg": "a" };
      write(path.join(dir, "dist"), built);
      const mode = Object.fromEntries(FULL_SET.map((file) => [`Collect/${file}`, `-- ${file}`]));
      write(dir, mode);
      const source = path.join(dir, "dist");
      const target = path.join(dir, "game");
      write(target, { "Old.lua": "an earlier version's file" });
      installFiles(source, target);
      assert.deepEqual(read(target), built);
      installFiles(source, target, dir);
      assert.deepEqual(read(target), { ...built, ...mode, [TOC]: collectToc(built[TOC], FULL_SET) });
      installFiles(source, target);
      assert.deepEqual(read(target), built, "nothing of it stays");
      assert.deepEqual(read(source), built, "dist/ is not touched");
    }),
  },
  {
    name: "an incomplete mode is refused before the target is touched",
    fn: () => inTemp((dir) => {
      write(dir, { [`dist/${TOC}`]: "", "Collect/Mode.lua": "", "game/Old.lua": "old" });
      assert.throws(() => installFiles(path.join(dir, "dist"), path.join(dir, "game"), dir),
        (error) => error.message.includes("Page.lua") && !error.message.includes("Mode.lua"));
      assert.deepEqual(read(path.join(dir, "game")), { "Old.lua": "old" });
    }),
  },
  {
    name: "the check refuses each way into a package and names the file",
    fn: () => {
      const good = { tocFiles: ["Core/Core.lua"], addonFiles: ["Core/Core.lua"], ignored: new Set(["Collect"]),
        sources: { "Core/Core.lua": "ns.Collection = ns.CollectAll" } };
      assert.deepEqual(collectProblems(good), []);
      const cases = [
        [{ tocFiles: ["../Collect/Mode.lua"] }, `OneKeyFishing/${TOC}`],
        [{ addonFiles: ["collect/Mode.lua"] }, "OneKeyFishing/collect/Mode.lua"],
        [{ ignored: new Set(["tools"]) }, ".pkgmeta"],
        [{ sources: { "UI/A.lua": "if ns.Collect then" } }, "OneKeyFishing/UI/A.lua"],
        [{ sources: { "UI/B.lua": 'local c = ns["Collect"]' } }, "OneKeyFishing/UI/B.lua"],
      ];
      for (const [change, file] of cases) {
        assert.deepEqual(collectProblems({ ...good, ...change }).map((found) => found.file), [file]);
      }
    },
  },
  {
    name: "the check finds an unknown, an unused, a repeated and a missing text, with its key and language",
    fn: () => {
      const good = { "Mode.lua": 'L["Own"] L["Addon"]', "Locales/enUS.lua": 'L["Own"] = true',
        "Locales/deDE.lua": 'L["Own"] = "Eigen"' };
      const addon = new Set(["Addon"]);
      assert.deepEqual(collectTextProblems(good, addon), []);
      const cases = [
        [{ "Mode.lua": 'L["Own"] L["New"]' }, "Collect/Mode.lua", "New"],
        [{ "Mode.lua": 'L["Addon"]' }, "Collect/Locales/enUS.lua", "Own"],
        [{ "Mode.lua": 'L["Own"] L["Addon"]', "Locales/enUS.lua": 'L["Own"] = true L["Addon"] = true',
          "Locales/deDE.lua": 'L["Own"] = "a" L["Addon"] = "b"' }, "Collect/Locales/enUS.lua", "Addon"],
        [{ "Locales/deDE.lua": "" }, "Collect/Locales/deDE.lua", "Own"],
        [{ "Locales/deDE.lua": 'L["Own"] = "a" L["Old"] = "b"' }, "Collect/Locales/deDE.lua", "Old"],
      ];
      for (const [change, file, key] of cases) {
        const found = collectTextProblems({ ...good, ...change }, addon);
        assert.equal(found.length, 1, JSON.stringify(found));
        assert.equal(found[0].file, file);
        assert.ok(found[0].message.includes(`L["${key}"]`), found[0].message);
      }
    },
  },
];
