// tools/addon.mjs mediaProblems and packageEntries: the sound files under OneKeyFishing/Media/ (constitution 1.5.4,
// spec 013 research R5): .ogg sounds, every master with its nine volume steps, every step with its master; the .tga
// textures of Media/Textures/ (constitution 1.9.0, spec 025); both packaged without a TOC line. tools/textures.mjs
// writes the same texture on every run. Run by tests/run.mjs (exports `tests`).
import assert from "node:assert/strict";
import { mediaProblems, packageEntries, VOLUME_STEPS } from "../../tools/addon.mjs";
import { contestArea } from "../../tools/textures.mjs";

const master = "Media/Sounds/bell.ogg";
const steps = VOLUME_STEPS.map((step) => `Media/Sounds/Volume${step}/bell.ogg`);

export const tests = [
  {
    name: "a master with all its steps is fine",
    fn: () => {
      assert.deepEqual(mediaProblems([master, ...steps]), []);
    },
  },
  {
    name: "a master without a step is a problem that names the step",
    fn: () => {
      const problems = mediaProblems([master, ...steps.filter((file) => !file.includes("Volume30"))]);
      assert.equal(problems.length, 1);
      assert.equal(problems[0].file, master);
      assert.match(problems[0].message, /30/);
    },
  },
  {
    name: "a step without its master and a step that is not a step are problems",
    fn: () => {
      const files = mediaProblems(["Media/Sounds/Volume20/hook.ogg", "Media/Sounds/Volume15/bell.ogg", master,
        ...steps]);
      assert.deepEqual(files.map((p) => p.file).sort(),
        ["Media/Sounds/Volume15/bell.ogg", "Media/Sounds/Volume20/hook.ogg"]);
    },
  },
  {
    name: "any file type but .ogg under Media/ is a problem",
    fn: () => {
      const problems = mediaProblems(["Media/notes.txt", "Media/Sounds/x.wav"]);
      assert.deepEqual(problems.map((p) => p.file), ["Media/notes.txt", "Media/Sounds/x.wav"]);
    },
  },
  {
    name: "a master in another letter case or a file in another folder of Media/Sounds is a problem",
    fn: () => {
      const problems = mediaProblems(["Media/Sounds/Bell.OGG", "Media/Sounds/Extra/x.ogg", master, ...steps]);
      assert.deepEqual(problems.map((p) => p.file).sort(), ["Media/Sounds/Bell.OGG", "Media/Sounds/Extra/x.ogg"]);
    },
  },
  {
    name: "the .ogg files are packaged next to the TOC files, nothing else from Media/",
    fn: () => {
      const toc = "## Interface: 16001\nCore\\Core.lua\n";
      const entries = packageEntries(toc, [master, ...steps, "Media/notes.txt"]);
      const targets = entries.map((entry) => entry.to);
      assert.ok(targets.includes(master), "the master");
      assert.ok(targets.includes(steps[0]), "a step");
      assert.ok(!targets.includes("Media/notes.txt"), "no other file");
      assert.ok(targets.includes("Core/Core.lua"), "the TOC files");
      assert.deepEqual(entries.find((entry) => entry.to === master),
        { from: `OneKeyFishing/${master}`, to: master });
    },
  },
  {
    name: "a lower-case .tga in Media/Textures/ is fine; another place, case or type is a problem",
    fn: () => {
      assert.deepEqual(mediaProblems(["Media/Textures/contest_area.tga"]), []);
      const bad = ["Media/Textures/area.png", "Media/Textures/Area.tga", "Media/area.tga", "Media/Sounds/area.tga",
        "Media/Textures/area.ogg"];
      assert.deepEqual(mediaProblems(bad).map((p) => p.file).sort(), [...bad].sort());
    },
  },
  {
    name: "the textures are packaged next to the sounds",
    fn: () => {
      const toc = "## Interface: 16001\nCore\\Core.lua\n";
      const targets = packageEntries(toc, ["Media/Textures/contest_area.tga", "Media/Textures/area.png"])
        .map((entry) => entry.to);
      assert.ok(targets.includes("Media/Textures/contest_area.tga"), "the texture");
      assert.ok(!targets.includes("Media/Textures/area.png"), "no other file");
    },
  },
  {
    name: "the contest area texture: a 64 x 64 TGA of 32 bits, white, opaque in the centre, clear at the edge",
    fn: () => {
      const image = contestArea();
      assert.deepEqual(image, contestArea(), "the same bytes on every run");
      assert.equal(image.length, 18 + 64 * 64 * 4);
      assert.equal(image[2], 2, "uncompressed true colour");
      assert.equal(image.readUInt16LE(12), 64);
      assert.equal(image.readUInt16LE(14), 64);
      assert.equal(image[16], 32);
      assert.equal(image[17] & 0x0f, 8, "8 alpha bits");
      const alpha = (x, y) => image[18 + (y * 64 + x) * 4 + 3];
      assert.ok(alpha(31, 31) > 250, "opaque centre");
      assert.equal(alpha(0, 0), 0, "clear corner");
      assert.ok(alpha(31, 10) < alpha(31, 20), "a falloff");
      assert.equal(image[18], 255, "white");
    },
  },
];
