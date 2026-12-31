// Shared helpers for the check, build, install and link scripts.
// Repository layout: the addon itself lives in OneKeyFishing/ (exactly what goes into Interface/AddOns);
// tools, docs and project files stay in the repository root.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import luaparse from "luaparse";

export const ADDON = "OneKeyFishing";
export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
export const ADDON_DIR = path.join(ROOT, ADDON);
export const DIST = path.join(ROOT, "dist");
export const TOC = `${ADDON}.toc`;

// Packaged next to the files listed in the TOC: from the addon folder (Bindings.xml is loaded by the client
// by its name; README.md is the player manual) and from the repository root (the root README.md is the
// developer page and stays out of the package).
export const ADDON_EXTRAS = ["Bindings.xml", "README.md"];
export const ROOT_EXTRAS = ["LICENSE", "CHANGELOG.md"];

// The addon's folders, one per area of docs/architecture/ (and of tests/); every TOC file is under one of them.
export const ADDON_FOLDERS = [
  "Core", "Locales", "GameData", "Fishing", "Catch", "Pools", "CatchDB", "Exchange", "Catalog", "Contest", "UI",
];
// The layers (docs/architecture/core.md, "Layers"): a file may use the module tables (`ns.<Name>`) of its own
// layer and the ones below. Core/Commands.lua is the entry that may open a window, so it sees everything;
// Core/Debug.lua reports on every module but the UI. What a file defines counts with its folder.
export const LAYERS = {
  Core: 0, Locales: 0, GameData: 0, Fishing: 1, Catch: 1, Pools: 1, CatchDB: 2, Exchange: 2, Catalog: 2, Contest: 2,
  UI: 3,
};
export const ENTRY_LAYERS = { "Core/Commands.lua": 3, "Core/Debug.lua": 2 };
// Frames are the UI's; outside UI/ only these make one: the event frame, the secure button and its state handler
// (the controller must own them) and the scanning tooltip.
export const FRAMES_OUTSIDE_UI = ["Core/Core.lua", "Fishing/Action.lua", "Fishing/Gear.lua", "Pools/Hover.lua"];
// Files the tools name on their own (paths inside the addon folder, forward slashes).
export const LOCALES_DIR = "Locales";
export const BASE_LOCALE = "Locales/enUS.lua";
export const SEED_FILE = "CatchDB/SeedData.lua"; // written by npm run harvest
export const COMMANDS_FILE = "Core/Commands.lua"; // ns.COMMANDS, every slash command

export const MAX_LINE_LENGTH = 120;

// Verification debt: `-- VERIFY(<id>): <what>` marks addon code built on an assumption not yet checked in game
// (the feature's verification.md lists them). `npm run check` lists them; `npm run check -- --release` (run by
// `npm run build` and the release workflow) fails on them.
const VERIFY_MARKER = /VERIFY\(([^)]+)\):?\s*(.*)$/;

// The markers of one file's text: { line, id, what }.
export function findMarkers(text) {
  const markers = [];
  text.split(/\r?\n/).forEach((line, index) => {
    const match = line.match(VERIFY_MARKER);
    if (match) {
      markers.push({ line: index + 1, id: match[1], what: match[2] });
    }
  });
  return markers;
}

// What the open markers mean for one check (each marker a string "file:line id what"):
//   a normal check lists them; --release makes each one a problem; --release --force (the author releases with the
//   assumptions still open) ships them and lists them as a warning instead.
// Returns { problems, list, forced }: the problems to report, the markers to print, whether --force let them pass.
export function markerVerdict(markers, { release = false, force = false } = {}) {
  if (release && !force) {
    return { problems: markers.map((m) => `${m}: open VERIFY marker: close the verification debt before a release`),
      list: [], forced: false };
  }
  return { problems: [], list: markers, forced: release && force && markers.length > 0 };
}

// GameData/ holds data only (docs/architecture/game-data.md): its code has no function, no call, no L lookup and
// names no module but ns.GameData. Only the code is read: string literals and comments (line and block) are left out, so
// official names and explanations may say anything. Returns { line, message } per offending line.
const GAMEDATA_MESSAGE = "GameData/ holds data only (no function, no call, no ns.L, no other module)";
const LUA_TOKEN = /--\[(=*)\[[\s\S]*?\]\1\]|--[^\n]*|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'|\[(=*)\[[\s\S]*?\]\2\]/g;
const LUA_KEYWORDS = new Set(["and", "or", "not", "return", "in", "then", "do", "else", "elseif", "until", "local"]);
export function gameDataProblems(text) {
  // Blank every comment and string, keeping the line breaks so the line numbers stay.
  const code = text.replace(LUA_TOKEN, (token) =>
    token.startsWith("--") ? token.replace(/[^\n]/g, " ") : `""${token.replace(/[^\n]/g, "")}`);
  const problems = [];
  code.split(/\r?\n/).forEach((line, index) => {
    const modules = [...line.matchAll(/\bns\.([A-Za-z_]\w*)/g)].map((match) => match[1]);
    // A call: a name, a field or a closing bracket followed by "(", or by a table or a string (Lua's calls without
    // brackets: f{...}, f"x"), or a method (a:b). Data puts "=" or "," before every table and string.
    const call = [...line.matchAll(/([A-Za-z_]\w*|[\])])\s*(?:[({]|"")/g)].some((m) => !LUA_KEYWORDS.has(m[1]))
      || /\w\s*:\s*[A-Za-z_]/.test(line);
    if (/\bfunction\b/.test(line) || call || /(^|[^\w.])L\s*\[/.test(line) || /\bns\s*\[/.test(line)
      || modules.some((name) => name !== "GameData")) {
      problems.push({ line: index + 1, message: GAMEDATA_MESSAGE });
    }
  });
  return problems;
}

// A module's private table (`<Module>.private`) holds what the files of that module share and what only the tests
// read (docs/development.md); no file of another folder reads it. folderOf(name) gives the folder that defines the
// module `ns.<name>`, or undefined. Returns { line, message } per offending use. The file is parsed (luaparse), so
// comments and strings are not read, and a read through a local alias (`local C = ns.CatchDB` ... `C.private`) or a
// bracketed name (`ns["CatchDB"].private`, `C["private"]`) is found too (spec 012). A file that does not parse gives no problems:
// the check's own parse step reports it.
export function privateProblems(text, folder, folderOf) {
  if (!text.includes("private")) {
    return []; // no read is possible: spares a second parse of most files (the bundled seed among them)
  }
  let ast;
  try {
    ast = luaparse.parse(text, { luaVersion: "5.1", locations: true, comments: false });
  } catch {
    return [];
  }
  const aliases = new Map(); // local name -> module name
  const stringValue = (node) => node.type === "StringLiteral" ? node.raw.slice(1, -1) : undefined;
  // The module a value names: `X` (a known module or an alias), `ns.X` or `ns["X"]`; else undefined.
  const moduleOf = (node) => {
    if (!node) {
      return undefined;
    }
    if (node.type === "Identifier") {
      return aliases.get(node.name) ?? (folderOf(node.name) !== undefined ? node.name : undefined);
    }
    const isNs = node.base && node.base.type === "Identifier" && node.base.name === "ns";
    if (node.type === "MemberExpression" && node.indexer === "." && isNs) {
      return folderOf(node.identifier.name) !== undefined ? node.identifier.name : undefined;
    }
    if (node.type === "IndexExpression" && isNs) {
      const name = stringValue(node.index);
      return name !== undefined && folderOf(name) !== undefined ? name : undefined;
    }
    return undefined;
  };
  const problems = [];
  const visit = (node) => {
    if (!node || typeof node !== "object") {
      return;
    }
    if (Array.isArray(node)) {
      node.forEach(visit);
      return;
    }
    if (node.type === "LocalStatement" || node.type === "AssignmentStatement") {
      node.init.forEach(visit);
      node.variables.forEach((variable, i) => {
        if (variable.type === "Identifier") {
          const name = moduleOf(node.init[i]);
          if (name !== undefined) {
            aliases.set(variable.name, name);
          } else {
            aliases.delete(variable.name);
          }
        } else {
          visit(variable);
        }
      });
      return;
    }
    const readsPrivate = (node.type === "MemberExpression" && node.identifier.name === "private")
      || (node.type === "IndexExpression" && stringValue(node.index) === "private");
    if (readsPrivate) {
      const name = moduleOf(node.base);
      const owner = name !== undefined ? folderOf(name) : undefined;
      if (owner !== undefined && owner !== folder) {
        problems.push({ line: node.loc.start.line,
          message: `reads ${name}.private of ${owner}/ (a module's private table is not an API)` });
      }
    }
    for (const [key, value] of Object.entries(node)) {
      if (key !== "loc" && key !== "range") {
        visit(value);
      }
    }
  };
  visit(ast.body);
  return problems;
}

// The tests are grouped by area (docs/development.md): a test folder names its addon folder, and a test file names
// its subject, never a module of that folder (`fishing/lure_skill_test.lua`, not `fishing/bags_test.lua`).
export const TEST_FOLDERS = {
  core: "Core", fishing: "Fishing", catch: "Catch", catchdb: "CatchDB", catalog: "Catalog", exchange: "Exchange",
  ui: "UI", gamedata: "GameData", contest: "Contest", pools: "Pools", collect: "Collect",
};
const TEST_NAME_MESSAGE = "test named after a module of its area; name its subject (docs/development.md)";
// testPath: relative to tests/ with forward slashes; moduleFiles(folder): the .lua base names of an addon folder (or of
// Collect/).
// Returns the problem text or null.
export function testNameProblem(testPath, moduleFiles) {
  const match = testPath.match(/^([^/]+)\/(?:.*\/)?([^/]+)_test\.lua$/);
  const folder = match && TEST_FOLDERS[match[1]];
  if (!folder) {
    return null;
  }
  // Without `_` and letter case: best_places_test.lua is BestPlaces.lua's name too.
  const name = match[2].replace(/_/g, "").toLowerCase();
  return moduleFiles(folder).some((file) => file.toLowerCase() === name) ? TEST_NAME_MESSAGE : null;
}

// Parses a TOC: `## Key: Value` metadata and the list of files (as forward-slash paths).
export function parseToc(text) {
  const fields = {};
  const files = [];
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (line === "") {
      continue;
    }
    const field = line.match(/^##\s*([^:]+):\s*(.*)$/);
    if (field) {
      fields[field[1].trim()] = field[2].trim();
    } else if (!line.startsWith("#")) {
      files.push(line.replace(/\\/g, "/"));
    }
  }
  return { fields, files };
}

// The addon's sound files (constitution 1.5.4, spec 013): `.ogg`, under Media/, packaged without a TOC line.
// Each master Media/Sounds/<name>.ogg has a copy per volume step in Media/Sounds/Volume<step>/ (npm run sounds),
// because PlaySoundFile has no volume argument.
export const MEDIA_DIR = "Media";
export const SOUNDS_DIR = "Media/Sounds";
// The addon's textures (constitution 1.9.0, spec 025): `.tga` only, lower-case names, under Media/Textures/, written
// by npm run textures and packaged without a TOC line.
export const TEXTURES_DIR = "Media/Textures";
const TEXTURE_PATTERN = new RegExp(`^${TEXTURES_DIR}/[a-z0-9_]+\\.tga$`);
export const VOLUME_STEPS = [10, 20, 30, 40, 50, 60, 70, 80, 90];

// Every file under a folder of the given one (the addon folder), as forward-slash paths relative to it, sorted.
function filesUnder(addonDir, folder) {
  const out = [];
  const walk = (dir, prefix) => {
    if (!fs.existsSync(dir)) {
      return;
    }
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const rel = `${prefix}/${entry.name}`;
      if (entry.isDirectory()) {
        walk(path.join(dir, entry.name), rel);
      } else {
        out.push(rel);
      }
    }
  };
  walk(path.join(addonDir, folder), folder);
  return out.sort();
}

// Every file under OneKeyFishing/Media/, as a forward-slash path relative to the addon folder, sorted.
export function mediaFiles(addonDir = ADDON_DIR) {
  return filesUnder(addonDir, MEDIA_DIR);
}

// The rules for Media/ (npm run check): .ogg sounds, and .tga textures in Media/Textures/ only; a master in
// Media/Sounds/ has all its volume steps; a step has its master. files: forward-slash paths relative to the addon
// folder. Returns [{ file, message }].
export function mediaProblems(files) {
  const problems = [];
  const set = new Set(files);
  // Lower-case names only: Fishing/Sound.lua builds each path from its event's name.
  const stepPattern = new RegExp(`^${SOUNDS_DIR}/Volume(\\d+)/([a-z0-9_]+\\.ogg)$`);
  const masterPattern = new RegExp(`^${SOUNDS_DIR}/([a-z0-9_]+\\.ogg)$`);
  for (const file of files) {
    if (!file.startsWith(`${MEDIA_DIR}/`) || TEXTURE_PATTERN.test(file)) {
      continue;
    }
    if (file.toLowerCase().endsWith(".tga")) {
      problems.push({ file, message: "a texture is a lower-case .tga in Media/Textures/ (npm run textures)" });
      continue;
    }
    if (!file.endsWith(".ogg") || file.startsWith(`${TEXTURES_DIR}/`)) {
      problems.push({ file, message: "only .ogg sounds and .tga textures (lower-case extension) belong in Media/" });
      continue;
    }
    const master = file.match(masterPattern);
    if (master) {
      const missing = VOLUME_STEPS.filter((step) => !set.has(`${SOUNDS_DIR}/Volume${step}/${master[1]}`));
      if (missing.length > 0) {
        problems.push({ file, message: `missing volume steps ${missing.join(", ")}: run npm run sounds` });
      }
      continue;
    }
    const step = file.match(stepPattern);
    if (step) {
      if (!VOLUME_STEPS.includes(Number(step[1]))) {
        problems.push({ file, message: `Volume${step[1]} is not a volume step (${VOLUME_STEPS.join(", ")})` });
      } else if (!set.has(`${SOUNDS_DIR}/${step[2]}`)) {
        problems.push({ file, message: "a volume step without its master sound in Media/Sounds/" });
      }
    } else if (file.startsWith(`${SOUNDS_DIR}/`)) {
      problems.push({ file, message: "Media/Sounds/ holds only masters and their Volume<step>/ copies" });
    }
  }
  return problems;
}

// Third-party libraries (constitution 1.8.0): unchanged copies under Libs/<Library>/, loaded first in the TOC, below
// the addon's layers. The folder holds only the Lua files the TOC lists, each library's license file (a library whose
// license is stated in its Lua file's header, as LibStub's, has none) and Libs/README.md, which names each library,
// its source, commit and license; the license files and the README are packaged without a TOC line. npm run check
// skips their style, layer, ASCII, line-length and localization rules, and keeps the packager keyword rule.
export const LIBS_DIR = "Libs";
export const LIBS_README = `${LIBS_DIR}/README.md`;
const LIBS_LICENSE = new RegExp(`^${LIBS_DIR}/[^/]+/(?:LICEN[CS]E|COPYING)(?:\\.(?:md|txt))?$`, "i");
const LIBS_LUA = new RegExp(`^${LIBS_DIR}/[^/]+/[^/]+\\.lua$`);

// Whether a path relative to the addon folder (forward slashes) is under Libs/.
export function isLibsFile(file) {
  return file.startsWith(`${LIBS_DIR}/`);
}

// Every file under OneKeyFishing/Libs/, as forward-slash paths relative to the addon folder, sorted.
export function libsFiles(addonDir = ADDON_DIR) {
  return filesUnder(addonDir, LIBS_DIR);
}

// The files under Libs/ packaged without a TOC line: the license files and Libs/README.md.
export function libsExtras(files) {
  return files.filter((file) => file === LIBS_README || LIBS_LICENSE.test(file));
}

// The rules for Libs/ (npm run check). tocFiles: the TOC's files in order; files: every file under Libs/ (forward
// slashes, relative to the addon folder). A TOC line under Libs/ names a Lua file of one library's folder and comes
// before every line of the addon's own folders; nothing else is under Libs/ but the TOC's Lua files, the license
// files and the README, which must exist once a library does. Returns [{ file, message }].
export function libsProblems(tocFiles, files) {
  const problems = [];
  const listed = new Set(tocFiles);
  let ownSeen = null; // the first TOC line of the addon's own folders
  for (const file of tocFiles) {
    if (!isLibsFile(file)) {
      ownSeen = ownSeen ?? file;
    } else if (!LIBS_LUA.test(file)) {
      problems.push({ file, message: `a TOC line under ${LIBS_DIR}/ names a Lua file of one library's folder ` +
        `(${LIBS_DIR}/<Library>/<file>.lua)` });
    } else if (ownSeen) {
      problems.push({ file, message: `the libraries load first: listed after "${ownSeen}" in the TOC` });
    }
  }
  const extras = new Set(libsExtras(files));
  for (const file of files) {
    if (!listed.has(file) && !extras.has(file)) {
      problems.push({ file, message: `${LIBS_DIR}/ holds only the Lua files the TOC lists, each library's ` +
        `license file and ${LIBS_README}` });
    }
  }
  if ((files.length > 0 || tocFiles.some(isLibsFile)) && !files.includes(LIBS_README)) {
    problems.push({ file: LIBS_README, message: "missing (it names each library, its source, commit and license)" });
  }
  return problems;
}

// Every packaged file: `from` is relative to the repository root, `to` to the addon folder in the package.
export function packageEntries(tocText, media = mediaFiles(), libs = libsFiles()) {
  const addonFiles = [TOC, ...parseToc(tocText).files, ...ADDON_EXTRAS,
    ...media.filter((file) => file.toLowerCase().endsWith(".ogg") || TEXTURE_PATTERN.test(file)),
    ...libsExtras(libs)];
  return [
    ...addonFiles.map((file) => ({ from: `${ADDON}/${file}`, to: file })),
    ...ROOT_EXTRAS.map((file) => ({ from: file, to: file })),
  ];
}

export function fail(message) {
  console.error(`error: ${message}`);
  process.exit(1);
}

// Collection mode (spec 045, docs/architecture/collect.md): a folder of the repository root that no package holds. Only
// tools/install.mjs adds it to the installed copy, and only with OKF_COLLECT=1.
export const COLLECT_DIR = "Collect";
const COLLECT_BASE = "Locales/enUS.lua"; // its keys; first, because it makes ns.Collect
const COLLECT_MODULES = ["Mode.lua", "Reminder.lua", "Page.lua"]; // in load order, after its Locales/

// The codes of the addon's languages (its Locales/ files), sorted.
export function addonLanguages(addonDir = ADDON_DIR) {
  return fs.readdirSync(path.join(addonDir, LOCALES_DIR)).filter((file) => file.endsWith(".lua"))
    .map((file) => file.slice(0, -4)).sort();
}

// The full set of Collect/ in load order, relative to it.
function collectSet() {
  const locales = addonLanguages().map((code) => `Locales/${code}.lua`).filter((file) => file !== COLLECT_BASE);
  return [COLLECT_BASE, ...locales, ...COLLECT_MODULES];
}

// The Lua files of <root>/Collect/ that exist, in load order, relative to it. A Lua file outside the set is an error:
// it would never load.
export function collectFiles(root = ROOT) {
  const set = collectSet();
  const files = filesUnder(root, COLLECT_DIR).map((file) => file.slice(COLLECT_DIR.length + 1))
    .filter((file) => file.toLowerCase().endsWith(".lua"));
  const unknown = files.filter((file) => !set.includes(file));
  if (unknown.length > 0) {
    throw new Error(`${COLLECT_DIR}/${unknown[0]} is not a file of collection mode (tools/addon.mjs COLLECT_MODULES)`);
  }
  return set.filter((file) => files.includes(file));
}

// The files of the full set that <root>/Collect/ lacks.
export function collectMissing(root = ROOT) {
  const files = collectFiles(root);
  return collectSet().filter((file) => !files.includes(file));
}

// The installed copy's TOC: the addon's with the mode's files at its end, its line ends kept.
export function collectToc(tocText, files) {
  const eol = tocText.includes("\r\n") ? "\r\n" : "\n";
  const lines = ["# Collection mode (only in a copy installed with OKF_COLLECT=1)",
    ...files.map((file) => `${COLLECT_DIR}\\${file.replace(/\//g, "\\")}`)];
  const start = tocText === "" || tocText.endsWith("\n") ? tocText : tocText + eol;
  return start + lines.map((line) => line + eol).join("");
}

// Whether the installed copy gets collection mode: only the value 1.
export function collectWanted(envFile) {
  return envValue("OKF_COLLECT", envFile) === "1";
}

// Copies the built addon into `target`, emptied first. collectRoot: the root whose Collect/ is added, with its TOC lines;
// null: the plain addon. An incomplete Collect/ is an error, found before the target is touched.
export function installFiles(source, target, collectRoot = null) {
  if (collectRoot) {
    const missing = collectMissing(collectRoot);
    if (missing.length > 0) {
      throw new Error(`${COLLECT_DIR}/ is not complete, nothing was installed: ${missing.join(", ")}`);
    }
  }
  fs.rmSync(target, { recursive: true, force: true });
  fs.cpSync(source, target, { recursive: true });
  if (collectRoot) {
    const files = collectFiles(collectRoot);
    for (const file of files) {
      fs.cpSync(path.join(collectRoot, COLLECT_DIR, file), path.join(target, COLLECT_DIR, file));
    }
    const toc = path.join(target, TOC);
    fs.writeFileSync(toc, collectToc(fs.readFileSync(toc, "utf8"), files));
  }
}

// What could let the mode into a package (npm run check). tocFiles: the TOC's files; addonFiles: every file of the addon
// folder, relative to it; ignored: the .pkgmeta ignore list (a Set); sources: { file: text } of the addon's Lua files.
// Returns [{ file, message }].
export function collectProblems({ tocFiles, addonFiles, ignored, sources }) {
  const inFolder = (file) => file.toLowerCase().split("/").includes(COLLECT_DIR.toLowerCase());
  const problems = [];
  for (const file of tocFiles.filter(inFolder)) {
    problems.push({ file: `${ADDON}/${TOC}`, message: `lists "${file}": collection mode is never released` });
  }
  for (const file of addonFiles.filter(inFolder)) {
    problems.push({ file: `${ADDON}/${file}`, message: "collection mode lives in the repository root, or it would ship" });
  }
  if (!ignored.has(COLLECT_DIR)) {
    problems.push({ file: ".pkgmeta", message: `"${COLLECT_DIR}" must be in the ignore list, or it would ship` });
  }
  for (const [file, text] of Object.entries(sources)) {
    if (/\bns\s*(?:\.\s*Collect\b|\[\s*["']Collect["']\s*\])/.test(text)) {
      problems.push({ file: `${ADDON}/${file}`, message: "names ns.Collect, which no released copy has" });
    }
  }
  return problems;
}

// The keys of every L["..."] in a Lua text.
export function localeKeys(text) {
  return new Set([...text.matchAll(/\bL\["((?:[^"\\]|\\.)*)"\]/g)].map((match) => match[1]));
}

// The texts of collection mode (npm run check). files: { file: text } of Collect/, relative to it; addonKeys: the keys of
// the addon's enUS.lua. A key the code uses is in one of the two lists; a key of the mode's list is used and not the
// addon's too; every translation has every key of the mode's list and no other. Returns [{ file, message }].
export function collectTextProblems(files, addonKeys) {
  const problems = [];
  const report = (file, message) => problems.push({ file: `${COLLECT_DIR}/${file}`, message });
  const own = localeKeys(files[COLLECT_BASE] ?? "");
  const used = new Set();
  for (const [file, text] of Object.entries(files)) {
    if (file.startsWith(`${LOCALES_DIR}/`)) {
      continue;
    }
    for (const key of localeKeys(text)) {
      used.add(key);
      if (!own.has(key) && !addonKeys.has(key)) {
        report(file, `L["${key}"] is not listed in ${COLLECT_DIR}/${COLLECT_BASE}`);
      }
    }
  }
  for (const key of own) {
    if (!used.has(key)) {
      report(COLLECT_BASE, `L["${key}"] is not used by any file of ${COLLECT_DIR}/`);
    }
    if (addonKeys.has(key)) {
      report(COLLECT_BASE, `L["${key}"] is the addon's text already`);
    }
  }
  for (const [file, text] of Object.entries(files)) {
    if (!file.startsWith(`${LOCALES_DIR}/`) || file === COLLECT_BASE) {
      continue;
    }
    const keys = localeKeys(text);
    for (const key of own) {
      if (!keys.has(key)) {
        report(file, `no translation of L["${key}"]`);
      }
    }
    for (const key of keys) {
      if (!own.has(key)) {
        report(file, `L["${key}"] does not exist in ${COLLECT_DIR}/${COLLECT_BASE}`);
      }
    }
  }
  return problems;
}

// A value of the local settings: the environment's, else the last matching line of the git-ignored `.env` file in the
// repository root (see `.env.example`), without quotes; null when neither has it.
export function envValue(name, envFile = path.join(ROOT, ".env")) {
  let value = process.env[name];
  if (!value && fs.existsSync(envFile)) {
    const pattern = new RegExp(`^\\s*${name}\\s*=\\s*(.*?)\\s*$`);
    for (const line of fs.readFileSync(envFile, "utf8").split(/\r?\n/)) {
      const match = line.match(pattern);
      if (match) {
        value = match[1].replace(/^(["'])(.*)\1$/, "$2");
      }
    }
  }
  return value || null;
}

// The game's Interface/AddOns folder: WOW_ADDONS_DIR (envValue). With `optional`, null when it is not set.
export function addonsDir({ optional = false } = {}) {
  let dir = envValue("WOW_ADDONS_DIR");
  if (!dir) {
    if (optional) {
      return null;
    }
    fail("set WOW_ADDONS_DIR in a .env file (copy .env.example) or in the environment");
  }
  dir = path.resolve(dir);
  if (!fs.existsSync(dir) || !fs.statSync(dir).isDirectory()) {
    fail(`WOW_ADDONS_DIR "${dir}" is not a folder`);
  }
  // Only ever touch a folder inside a real AddOns folder.
  if (path.basename(dir).toLowerCase() !== "addons" || path.basename(path.dirname(dir)).toLowerCase() !== "interface") {
    fail(`WOW_ADDONS_DIR "${dir}" does not look like .../Interface/AddOns`);
  }
  return dir;
}

// Interface/AddOns/OneKeyFishing, checked not to be (or contain) the repository.
export function installTarget() {
  const target = path.join(addonsDir(), ADDON);
  const relToTarget = path.relative(target, ROOT);
  if (relToTarget === "" || (!relToTarget.startsWith("..") && !path.isAbsolute(relToTarget))) {
    fail(`"${target}" is the repository (or contains it); point WOW_ADDONS_DIR at the game's AddOns folder`);
  }
  return target;
}

export function isLink(file) {
  try {
    return fs.lstatSync(file).isSymbolicLink();
  } catch {
    return false;
  }
}
