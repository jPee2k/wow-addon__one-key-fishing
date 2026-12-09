// tools/addon.mjs libsProblems and libsExtras: the third-party libraries under OneKeyFishing/Libs/ (constitution
// 1.8.0, spec 038): their TOC lines name a Lua file of one library's folder and come before the addon's own; the
// folder holds only those Lua files, each library's license file and Libs/README.md, which must exist. Run by
// tests/run.mjs (exports `tests`).
import assert from "node:assert/strict";
import { libsExtras, libsFiles, libsProblems } from "../../tools/addon.mjs";

const TOC = ["Libs/LibStub/LibStub.lua", "Libs/LibAHTab/LibAHTab.lua", "Core/Localization.lua", "Core/Core.lua"];
const FILES = ["Libs/LibAHTab/LICENSE", "Libs/LibAHTab/LibAHTab.lua", "Libs/LibStub/LibStub.lua", "Libs/README.md"];

export const tests = [
  {
    name: "the libraries first, with their license file and the README, are fine",
    fn: () => {
      assert.deepEqual(libsProblems(TOC, FILES), []);
    },
  },
  {
    name: "a library listed after a file of the addon is a problem",
    fn: () => {
      const toc = ["Libs/LibStub/LibStub.lua", "Core/Localization.lua", "Libs/LibAHTab/LibAHTab.lua"];
      const problems = libsProblems(toc, FILES);
      assert.deepEqual(problems.map((p) => p.file), ["Libs/LibAHTab/LibAHTab.lua"]);
      assert.match(problems[0].message, /Core\/Localization\.lua/);
    },
  },
  {
    name: "a TOC line under Libs/ that is not a Lua file of a library's folder is a problem",
    fn: () => {
      const problems = libsProblems(["Libs/LibStub.lua", "Libs/LibAHTab/LibAHTab.xml", ...TOC], FILES);
      assert.deepEqual(problems.map((p) => p.file), ["Libs/LibStub.lua", "Libs/LibAHTab/LibAHTab.xml"]);
    },
  },
  {
    name: "a file under Libs/ that is neither listed, a license file nor the README is a problem",
    fn: () => {
      const files = [...FILES, "Libs/LibAHTab/LibAHTab.toc", "Libs/LibAHTab/Unlisted.lua", "Libs/notes.txt"];
      assert.deepEqual(libsProblems(TOC, files).map((p) => p.file).sort(),
        ["Libs/LibAHTab/LibAHTab.toc", "Libs/LibAHTab/Unlisted.lua", "Libs/notes.txt"]);
    },
  },
  {
    name: "the README is missing while a library is there",
    fn: () => {
      const problems = libsProblems(TOC, FILES.filter((file) => file !== "Libs/README.md"));
      assert.deepEqual(problems.map((p) => p.file), ["Libs/README.md"]);
    },
  },
  {
    name: "no library: no problem",
    fn: () => {
      assert.deepEqual(libsProblems(["Core/Core.lua"], []), []);
    },
  },
  {
    name: "license files by their usual names, inside a library's folder only",
    fn: () => {
      const files = ["Libs/A/LICENSE", "Libs/B/License.txt", "Libs/C/LICENCE.md", "Libs/D/COPYING", "Libs/LICENSE",
        "Libs/README.md", "Libs/A/README.md"];
      assert.deepEqual(libsExtras(files), ["Libs/A/LICENSE", "Libs/B/License.txt", "Libs/C/LICENCE.md",
        "Libs/D/COPYING", "Libs/README.md"]);
    },
  },
  {
    name: "the addon's own Libs/ folder holds LibStub, LibAHTab with its license, and the README",
    fn: () => {
      assert.deepEqual(libsFiles(), FILES);
    },
  },
];
