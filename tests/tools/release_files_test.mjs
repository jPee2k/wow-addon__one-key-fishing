// tools/addon.mjs packageEntries (specs/027-import-export, FR-016): a package holds only the TOC, the files it
// lists, Bindings.xml, the player manual and the Media sounds, plus LICENSE and CHANGELOG.md; a Lua file in the
// addon folder that the TOC does not list never ships. Spec 038: the libraries' license files and Libs/README.md ship
// without a TOC line.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { ADDON_DIR, TOC, packageEntries } from "../../tools/addon.mjs";

const TOC_TEXT = ["## Interface: 16001", "## Title: OneKeyFishing", "Core\\Core.lua", "UI\\Settings.lua", ""]
  .join("\n");

export const tests = [
  {
    name: "the package is the TOC, its files, the extras and the sounds",
    fn() {
      const media = ["Media/Sounds/Bell.ogg", "Media/notes.txt"];
      const files = packageEntries(TOC_TEXT, media, []).map((entry) => entry.to).sort();
      assert.deepEqual(files, ["Bindings.xml", "CHANGELOG.md", "Core/Core.lua", "LICENSE", "Media/Sounds/Bell.ogg",
        "OneKeyFishing.toc", "README.md", "UI/Settings.lua"].sort());
    },
  },
  {
    name: "a Lua file the TOC does not list is not packaged",
    fn() {
      const libs = ["Libs/LibStub/LibStub.lua", "Libs/LibStub/Extra.lua"];
      const lua = packageEntries(TOC_TEXT, [], libs).map((entry) => entry.to).filter((file) => file.endsWith(".lua"));
      assert.deepEqual(lua.sort(), ["Core/Core.lua", "UI/Settings.lua"], "only the TOC's Lua files");
    },
  },
  {
    name: "the libraries ship their TOC files, license files and Libs/README.md, nothing else of Libs/",
    fn() {
      const toc = ["## Interface: 16001", "Libs\\LibAHTab\\LibAHTab.lua", "Core\\Core.lua", ""].join("\n");
      const libs = ["Libs/LibAHTab/LICENSE", "Libs/LibAHTab/LibAHTab.lua", "Libs/LibAHTab/LibAHTab.toc",
        "Libs/LibAHTab/README.md", "Libs/README.md"];
      const files = packageEntries(toc, [], libs).map((entry) => entry.to).filter((file) => file.startsWith("Libs/"));
      assert.deepEqual(files.sort(), ["Libs/LibAHTab/LICENSE", "Libs/LibAHTab/LibAHTab.lua", "Libs/README.md"]);
    },
  },
  {
    name: "the real package holds the libraries' files",
    fn() {
      const files = packageEntries(fs.readFileSync(path.join(ADDON_DIR, TOC), "utf8")).map((entry) => entry.to);
      for (const file of ["Libs/LibStub/LibStub.lua", "Libs/LibAHTab/LibAHTab.lua", "Libs/LibAHTab/LICENSE",
        "Libs/README.md"]) {
        assert.ok(files.includes(file), file);
      }
    },
  },
];
