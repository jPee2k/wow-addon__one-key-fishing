// Static checks for the addon (no Lua or luacheck needed):
//   Lua 5.1 syntax, undeclared and unused globals against .luacheckrc, line length (also of tests/*.lua),
//   ASCII-only Lua, TOC and XML files (translations and GameData/ strings excepted), GameData/ holds data only,
//   private tables stay in their folder, test files name their subject, the addon folder holds only packaged
//   files, the third-party libraries under Libs/ (only their packager keyword rule of the code rules), the repository root is packaged or ignored in .pkgmeta, TOC file list, locale keys, the version in
//   package.json vs CHANGELOG.md, every slash command in the player manual, and no Cyrillic in the docs.
//   Collect/ (collection mode, spec 045) is held to the addon's code rules and kept out of every package.
import fs from "node:fs";
import path from "node:path";
import luaparse from "luaparse";
import { ADDON, ROOT, ADDON_DIR, TOC, ADDON_EXTRAS, ROOT_EXTRAS, ADDON_FOLDERS, LOCALES_DIR, BASE_LOCALE, SEED_FILE,
  COMMANDS_FILE, LAYERS, ENTRY_LAYERS, FRAMES_OUTSIDE_UI, MAX_LINE_LENGTH, findMarkers, gameDataProblems, markerVerdict,
  MEDIA_DIR, mediaFiles, mediaProblems, isLibsFile, libsExtras, libsFiles, libsProblems, parseToc, privateProblems,
  testNameProblem, COLLECT_DIR, collectMissing, collectProblems, collectTextProblems, localeKeys }
  from "./addon.mjs";
import { MAX_SEED_BYTES, seedProblems } from "./harvest.mjs";

// --release (npm run build, the release workflow): open VERIFY markers are problems, not only a list.
// --release --force (npm run build -- --force, or a release tag whose message has --force): they ship, with a warning.
const release = process.argv.includes("--release");
const force = process.argv.includes("--force");
// Git-ignored local folders and files (editor settings, the local AddOns path) are not part of the project.
const SKIP_DIRS = new Set([".git", "node_modules", "dist", ".release", ".vscode", ".idea"]);
const SKIP_FILES = new Set([".env"]);
// Git-ignored folders of the repository root only: `static/` holds the author's temporary files (examples, drafts).
const SKIP_ROOT_DIRS = new Set(["static"]);
// Globals of the Lua runtime itself; WoW API names belong in .luacheckrc.
const LUA_BUILTINS = new Set(("_G assert error ipairs pairs next pcall print select tonumber tostring type unpack " +
  "math string table os coroutine setmetatable getmetatable rawget rawset rawequal xpcall").split(" "));

const NON_ASCII = /[^\x00-\x7f]/;

const problems = [];
const problem = (where, message) => problems.push(`${where}: ${message}`);
const rel = (file) => path.relative(ROOT, file).split(path.sep).join("/");
// Path inside the addon folder, as the TOC writes it.
const relAddon = (file) => path.relative(ADDON_DIR, file).split(path.sep).join("/");
const inAddon = (file) => rel(file).startsWith(`${ADDON}/`);
// Collection mode (spec 045): addon code that no package holds, above every layer. It may make frames.
const inCollect = (file) => rel(file).startsWith(`${COLLECT_DIR}/`);
// The Lua tests and their stubs (npm test) are the only other Lua files allowed outside the addon folder.
const inTests = (file) => rel(file).startsWith("tests/");
// The third-party libraries (constitution 1.8.0, tools/addon.mjs LIBS_DIR): unchanged copies, so of the code rules only
// the packager keyword rule applies to them.
const inLibs = (file) => inAddon(file) && isLibsFile(relAddon(file));

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (entry.isDirectory()) {
      if (!SKIP_DIRS.has(entry.name) && !(dir === ROOT && SKIP_ROOT_DIRS.has(entry.name))) {
        walk(path.join(dir, entry.name), out);
      }
    } else if (!SKIP_FILES.has(entry.name)) {
      out.push(path.join(dir, entry.name));
    }
  }
  return out;
}

// Names inside `globals = { ... }` and `read_globals = { ... }`.
function declaredGlobals() {
  const rc = fs.readFileSync(path.join(ROOT, ".luacheckrc"), "utf8");
  const names = new Map();
  for (const block of rc.matchAll(/^(globals|read_globals)\s*=\s*\{([\s\S]*?)^\}/gm)) {
    const body = block[2].replace(/--[^\n]*/g, "");
    for (const match of body.matchAll(/"([A-Za-z_][A-Za-z0-9_]*)"/g)) {
      if (names.has(match[1])) {
        problem(".luacheckrc", `"${match[1]}" is declared twice`);
      }
      names.set(match[1], block[1]);
    }
  }
  return names;
}

const files = walk(ROOT);
const luaFiles = files.filter((file) => file.endsWith(".lua") && inAddon(file));
// The addon's own Lua files: every rule below; the libraries' only the packager keyword rule (and the TOC).
const ownLuaFiles = luaFiles.filter((file) => !inLibs(file));
const collectLuaFiles = files.filter((file) => file.endsWith(".lua") && inCollect(file));
try {
  for (const file of collectMissing()) {
    problem(`${COLLECT_DIR}/${file}`, "missing (the set of collection mode: tools/addon.mjs)");
  }
} catch (error) {
  problem(COLLECT_DIR, error.message);
}
for (const file of files.filter((f) => f.endsWith(".lua") && !inAddon(f) && !inCollect(f) && !inTests(f))) {
  problem(rel(file), `Lua file outside ${ADDON}/`);
}
const declared = declaredGlobals();
const used = new Set();

// The release packager (BigWigsMods/packager) replaces keywords such as @project-version@ or @file-hash@ and
// strips or comments out --@debug@ / --@retail@ ... --@end-...@ blocks in every packaged file, not only in the
// TOC, so the release would differ from the working folder. Only the TOC may use them.
const PACKAGER_KEYWORD = /@(project|file)-[a-z-]+@|--\s*@(end-)?[a-z-]+@/;

function checkPackagerKeywords(file, lines) {
  lines.forEach((line, i) => {
    if (PACKAGER_KEYWORD.test(line)) {
      problem(`${rel(file)}:${i + 1}`, "packager keyword or directive (the release build would change it)");
    }
  });
}

// A font file set with SetFont draws only the scripts that file has (also through a variable or
// STANDARD_TEXT_FONT); the game's font objects (GameFontNormal, ... through a template or SetFontObject) pick a
// Korean, Chinese or Cyrillic font when the text needs it, so the translations stay readable.
const SET_FONT = /[:.]SetFont\s*\(/;

function checkFontPaths(file, lines) {
  lines.forEach((line, i) => {
    if (SET_FONT.test(line)) {
      problem(`${rel(file)}:${i + 1}`, "SetFont (use the game's font objects: a template or SetFontObject)");
    }
  });
}

// Lua 5.1 syntax and line length (and packager keywords and font paths in addon files); returns the parsed
// chunk, or null after a syntax error.
function parseLua(file) {
  const source = fs.readFileSync(file, "utf8");
  const lines = source.split(/\r?\n/);
  lines.forEach((line, i) => {
    if (line.length > MAX_LINE_LENGTH) {
      problem(`${rel(file)}:${i + 1}`, `line is ${line.length} characters long (max ${MAX_LINE_LENGTH})`);
    }
  });
  if (inAddon(file) || inCollect(file)) {
    checkPackagerKeywords(file, lines);
    checkFontPaths(file, lines);
  }
  try {
    return luaparse.parse(source, { luaVersion: "5.1", scope: true });
  } catch (err) {
    problem(rel(file), `syntax error: ${err.message}`);
    return null;
  }
}

const seedPath = path.join(ADDON_DIR, SEED_FILE);
let seedAst = null;
for (const file of luaFiles.filter(inLibs)) {
  checkPackagerKeywords(file, fs.readFileSync(file, "utf8").split(/\r?\n/));
}
for (const file of [...ownLuaFiles, ...collectLuaFiles]) {
  const ast = parseLua(file);
  if (file === seedPath) {
    seedAst = ast;
  }
  for (const name of new Set(ast ? ast.globals.map((g) => g.name) : [])) {
    used.add(name);
    if (!declared.has(name) && !LUA_BUILTINS.has(name)) {
      problem(rel(file), `undeclared global "${name}" (add it to .luacheckrc)`);
    }
  }
}

// The tests run in fengari with their own stub globals: syntax and line length only.
for (const file of files.filter((f) => f.endsWith(".lua") && inTests(f))) {
  parseLua(file);
}

for (const [name, kind] of declared) {
  if (!used.has(name)) {
    problem(".luacheckrc", `${kind} "${name}" is not used by any file`);
  }
}

for (const file of files.filter((f) => f.endsWith(".xml") && inAddon(f))) {
  checkPackagerKeywords(file, fs.readFileSync(file, "utf8").split(/\r?\n/));
}

// Lua, TOC and XML files are plain ASCII (constitution, Technical Constraints). The exceptions: Locales/<code>.lua
// (all but enUS.lua) is UTF-8 text in its own language; so are the translated TOC fields (## Notes-deDE: ...),
// which the game shows in the addon list in the client's language; and the data files in GameData/ may hold
// official game names per client language (NPC names) in their string literals, while their code, keys and
// comments stay ASCII.
const isTranslation = (file) => [ADDON, COLLECT_DIR].some((folder) =>
  rel(file).startsWith(`${folder}/${LOCALES_DIR}/`) && rel(file) !== `${folder}/${BASE_LOCALE}`);
const isGameData = (file) => inAddon(file) && relAddon(file).startsWith("GameData/");
const TRANSLATED_TOC_FIELDS = ["Notes", "Category"];
const TRANSLATED_TOC_LINE = new RegExp(`^##\\s*(?:${TRANSLATED_TOC_FIELDS.join("|")})-[a-z]{2}[A-Z]{2}\\s*:`);
// A Lua line without its quoted string literals (a GameData line may hold non-ASCII only inside them). Read left to
// right, so quotes inside a comment stay part of the comment, and a bracketed key (["..."] =) stays too: both are
// checked.
const STRING_OR_KEEP = /--.*$|\[\s*(?:"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')\s*\]|"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/g;
const withoutStrings = (line) =>
  line.replace(STRING_OR_KEEP, (match) => (match.startsWith("--") || match.startsWith("[") ? match : '""'));
for (const file of files) {
  if (![".lua", ".toc", ".xml"].includes(path.extname(file).toLowerCase()) || isTranslation(file) || inLibs(file)) {
    continue;
  }
  const isToc = path.extname(file).toLowerCase() === ".toc";
  const gameData = isGameData(file);
  fs.readFileSync(file, "utf8").split(/\r?\n/).forEach((line, i) => {
    const checked = gameData ? withoutStrings(line) : line;
    if (NON_ASCII.test(checked) && !(isToc && TRANSLATED_TOC_LINE.test(line))) {
      problem(`${rel(file)}:${i + 1}`, gameData
        ? "non-ASCII character outside a string literal (GameData/ allows it only inside strings)"
        : "non-ASCII character (Lua, TOC and XML files are plain ASCII)");
    }
  });
}

// GameData/ holds data only: no function, no L lookup, no module but ns.GameData (tools/addon.mjs gameDataProblems).
for (const file of files.filter((f) => f.endsWith(".lua") && isGameData(f))) {
  for (const found of gameDataProblems(fs.readFileSync(file, "utf8"))) {
    problem(`${rel(file)}:${found.line}`, found.message);
  }
}

// TOC: every listed file exists, the addon folder holds nothing that is not packaged, the version is filled
// in at build time.
const tocName = `${ADDON}/${TOC}`;
const tocPath = path.join(ADDON_DIR, TOC);
if (!fs.existsSync(tocPath)) {
  problem(tocName, "missing");
} else {
  const toc = parseToc(fs.readFileSync(tocPath, "utf8"));
  const libs = libsFiles();
  const packaged = new Set([TOC, ...toc.files, ...ADDON_EXTRAS, ...libsExtras(libs)]);
  for (const file of [...toc.files, ...ADDON_EXTRAS]) {
    if (!fs.existsSync(path.join(ADDON_DIR, file))) {
      problem(tocName, `"${ADDON}/${file}" does not exist`);
    }
  }
  for (const file of ROOT_EXTRAS) {
    if (!fs.existsSync(path.join(ROOT, file))) {
      problem(file, "missing (it is packaged with the addon)");
    }
  }
  // The sound files under Media/ are packaged without a TOC line (constitution 1.5.4); mediaProblems reports any
  // other file there and a master without its volume steps.
  const media = mediaFiles();
  for (const { file, message } of mediaProblems(media)) {
    problem(`${ADDON}/${file}`, message);
  }
  for (const file of files.filter(inAddon)) {
    const addonPath = relAddon(file);
    if (!packaged.has(addonPath) && !addonPath.startsWith(`${MEDIA_DIR}/`)) {
      problem(rel(file), `not listed in ${TOC}, so it would not be packaged`);
    }
  }
  // The libraries: first in the TOC, and nothing under Libs/ but their TOC files, license files and README.
  for (const { file, message } of libsProblems(toc.files, libs)) {
    problem(`${ADDON}/${file}`, message);
  }
  // One folder per area (docs/architecture/): nothing but the TOC and the extras at the root of the addon folder.
  for (const file of toc.files.filter((f) => !isLibsFile(f))) {
    if (!file.includes("/") || !ADDON_FOLDERS.includes(file.split("/")[0])) {
      problem(tocName, `"${file}" is not in one of the area folders (${ADDON_FOLDERS.join(", ")})`);
    }
  }
  for (const field of ["Interface", "Title", "Notes", "Category", "Author", "Version"]) {
    if (!toc.fields[field]) {
      problem(tocName, `missing "## ${field}"`);
    }
  }
  // The translated fields: one per shipped translation that a game client can use (English is the plain
  // field; there is no Ukrainian client, so the game would never show a ukUA field), and nothing else.
  const NO_CLIENT_LOCALE = new Set(["enUS", "ukUA"]);
  const localesDir = path.join(ADDON_DIR, "Locales");
  const clientCodes = (fs.existsSync(localesDir) ? fs.readdirSync(localesDir) : [])
    .filter((f) => f.endsWith(".lua"))
    .map((f) => f.slice(0, -4))
    .filter((code) => !NO_CLIENT_LOCALE.has(code));
  for (const field of TRANSLATED_TOC_FIELDS) {
    for (const code of clientCodes) {
      if (!toc.fields[`${field}-${code}`]) {
        problem(tocName, `missing "## ${field}-${code}" (Locales/${code}.lua is shipped)`);
      }
    }
  }
  for (const key of Object.keys(toc.fields)) {
    const match = key.match(/^(\w+)-([a-z]{2}[A-Z]{2})$/);
    if (match && !(TRANSLATED_TOC_FIELDS.includes(match[1]) && clientCodes.includes(match[2]))) {
      problem(tocName, `"## ${key}": only ${TRANSLATED_TOC_FIELDS.join(" and ")} are translated, `
        + "for the shipped languages a game client can use");
    }
  }
  if (toc.fields.Version && toc.fields.Version !== "@project-version@") {
    problem(tocName, `"## Version" must be @project-version@ (the version comes from package.json)`);
  }
}

// The release packager copies the whole repository root into the package folder (package-as and move-folders
// share the name), so every root entry must be packaged on purpose or listed in the .pkgmeta ignore list.
// Dotfiles are skipped by the packager itself, git-ignored folders are not in its checkout.
const pkgmeta = fs.readFileSync(path.join(ROOT, ".pkgmeta"), "utf8");
const ignoreBlock = pkgmeta.match(/^ignore:\s*\n((?:[ \t]+-[^\n]*\n?)*)/m);
const ignored = new Set(ignoreBlock ? [...ignoreBlock[1].matchAll(/-\s*(\S+)/g)].map((m) => m[1]) : []);
const packagedRoot = new Set([ADDON, ...ROOT_EXTRAS]);
for (const entry of fs.readdirSync(ROOT)) {
  if (entry.startsWith(".") || SKIP_DIRS.has(entry) || SKIP_ROOT_DIRS.has(entry) || SKIP_FILES.has(entry)) {
    continue;
  }
  if (!packagedRoot.has(entry) && !ignored.has(entry)) {
    problem(entry, "would be packaged: add it to the ignore list in .pkgmeta");
  }
}
for (const entry of packagedRoot) {
  if (ignored.has(entry)) {
    problem(".pkgmeta", `"${entry}" is packaged, it must not be ignored`);
  }
}

// The layers (tools/addon.mjs LAYERS): `ns.<Name>` defined at the start of a line (`ns.Name = ...`,
// `function ns.Name(`) belongs to the layer of its file's folder; a file may name only what its own layer and the
// layers below define. So no module outside UI/ (and Core/Commands.lua) names a frame module, Core names no module
// of an area, and the game layer (Fishing/, Catch/) knows nothing of the catch database or the exchange.
const DEFINITION = /^(?:function\s+ns\.([A-Za-z_]\w*)\s*\(|ns\.([A-Za-z_]\w*)\s*=[^=])/gm;
const REFERENCE = /\bns\.([A-Za-z_]\w*)/g;
const folderLayer = (file) => LAYERS[relAddon(file).split("/")[0]];
const readerLayer = (file) => ENTRY_LAYERS[relAddon(file)] ?? folderLayer(file);
const sources = new Map(ownLuaFiles.map((file) => [file, fs.readFileSync(file, "utf8")]));
const definedIn = new Map(); // name -> { file, layer } (the highest layer when several files define it)
for (const [file, source] of sources) {
  for (const match of source.matchAll(DEFINITION)) {
    const name = match[1] || match[2];
    const layer = folderLayer(file);
    if (layer === undefined) {
      continue; // not in an area folder: reported with the TOC
    }
    if (!definedIn.has(name) || definedIn.get(name).layer < layer) {
      definedIn.set(name, { file, layer });
    }
  }
}
for (const [file, source] of sources) {
  const layer = readerLayer(file);
  if (layer === undefined) {
    continue;
  }
  const reported = new Set();
  for (const match of source.matchAll(REFERENCE)) {
    const owner = definedIn.get(match[1]);
    if (owner && owner.file !== file && owner.layer > layer && !reported.has(match[1])) {
      reported.add(match[1]);
      problem(rel(file), `uses ns.${match[1]} of ${rel(owner.file)}, a higher layer (docs/architecture/core.md, Layers)`);
    }
  }
  if (!relAddon(file).startsWith("UI/") && !FRAMES_OUTSIDE_UI.includes(relAddon(file)) && /\bCreateFrame\s*\(/.test(source)) {
    problem(rel(file), "CreateFrame outside UI/ (frames are the view's; tools/addon.mjs FRAMES_OUTSIDE_UI lists the exceptions)");
  }
}

// A module's private table is read only by the files of its own folder (and by the tests).
const folderOfModule = (name) => {
  if (name === COLLECT_DIR) {
    return COLLECT_DIR; // ns.Collect
  }
  return definedIn.has(name) ? relAddon(definedIn.get(name).file).split("/")[0] : undefined;
};
for (const [file, source] of sources) {
  for (const found of privateProblems(source, relAddon(file).split("/")[0], folderOfModule)) {
    problem(`${rel(file)}:${found.line}`, found.message);
  }
}
for (const file of collectLuaFiles) {
  for (const found of privateProblems(fs.readFileSync(file, "utf8"), COLLECT_DIR, folderOfModule)) {
    problem(`${rel(file)}:${found.line}`, found.message);
  }
}

// Test files name their subject, not a module of their area (tools/addon.mjs testNameProblem).
const moduleFiles = (folder) => {
  const dir = path.join(folder === COLLECT_DIR ? ROOT : ADDON_DIR, folder);
  return fs.existsSync(dir) ? fs.readdirSync(dir).filter((f) => f.endsWith(".lua")).map((f) => f.slice(0, -4)) : [];
};
for (const file of files.filter((f) => f.endsWith("_test.lua") && inTests(f))) {
  const found = testNameProblem(rel(file).slice("tests/".length), moduleFiles);
  if (found) {
    problem(rel(file), found);
  }
}

// Locales: every L["..."] used in the code is listed in enUS.lua, and every listed key is used.
// Other locales may only translate keys that exist in enUS.lua.
const keysIn = (file) => localeKeys(fs.readFileSync(file, "utf8"));
const baseLocale = path.join(ADDON_DIR, BASE_LOCALE);
const baseName = rel(baseLocale);
const isLocale = (file) => relAddon(file).startsWith(`${LOCALES_DIR}/`);
if (!fs.existsSync(baseLocale)) {
  problem(baseName, "missing");
} else {
  const baseKeys = keysIn(baseLocale);
  const usedKeys = new Set();
  for (const file of ownLuaFiles.filter((f) => !isLocale(f))) {
    for (const key of keysIn(file)) {
      usedKeys.add(key);
      if (!baseKeys.has(key)) {
        problem(rel(file), `L["${key}"] is not listed in ${baseName}`);
      }
    }
  }
  for (const key of baseKeys) {
    if (!usedKeys.has(key)) {
      problem(baseName, `L["${key}"] is not used by any file`);
    }
  }
  for (const file of ownLuaFiles.filter((f) => isLocale(f) && f !== baseLocale)) {
    for (const key of keysIn(file)) {
      if (!baseKeys.has(key)) {
        problem(rel(file), `L["${key}"] does not exist in ${baseName}`);
      }
    }
  }
  const relCollect = (file) => rel(file).slice(COLLECT_DIR.length + 1);
  const texts = Object.fromEntries(collectLuaFiles.map((file) => [relCollect(file), fs.readFileSync(file, "utf8")]));
  for (const found of collectTextProblems(texts, baseKeys)) {
    problem(found.file, found.message);
  }
}

// Collection mode stays out of every package (spec 045, FR-003).
for (const found of collectProblems({
  tocFiles: fs.existsSync(tocPath) ? parseToc(fs.readFileSync(tocPath, "utf8")).files : [],
  addonFiles: files.filter(inAddon).map(relAddon),
  ignored,
  sources: Object.fromEntries([...sources].map(([file, text]) => [relAddon(file), text])),
})) {
  problem(found.file, found.message);
}

// The bundled seed (written by npm run harvest; the format is defined in tools/harvest.mjs). It is always
// committed, so a missing one is a problem, not a silently skipped check.
if (!fs.existsSync(seedPath)) {
  problem(`${ADDON}/${SEED_FILE}`, "missing (the bundled seed; npm run harvest writes it)");
} else {
  const bytes = fs.statSync(seedPath).size;
  if (bytes > MAX_SEED_BYTES) {
    problem(rel(seedPath), `${bytes} bytes, more than the 1 MB limit`);
  }
  // No AST: the syntax error is reported above.
  for (const message of seedAst ? seedProblems(seedAst, { requireShared: true }) : []) {
    problem(rel(seedPath), message);
  }
}

// The newest CHANGELOG entry matches package.json.
const version = JSON.parse(fs.readFileSync(path.join(ROOT, "package.json"), "utf8")).version;
const changelogPath = path.join(ROOT, "CHANGELOG.md");
if (fs.existsSync(changelogPath)) {
  const top = fs.readFileSync(changelogPath, "utf8").match(/^## \[(?!Unreleased)([^\]]+)\]/im);
  if (!top || top[1] !== version) {
    problem("CHANGELOG.md", `newest entry is ${top ? top[1] : "missing"}, package.json says ${version}`);
  }
}

// The player manual (OneKeyFishing/README.md, shipped in the package) documents every slash command: the
// `name = "..."` entries of Core/Commands.lua, the one place commands are declared. A command whose declaration
// is marked VERIFY (temporary, removed before a release) is not expected there.
const manualPath = path.join(ADDON_DIR, "README.md");
const commandsPath = path.join(ADDON_DIR, COMMANDS_FILE);
if (!fs.existsSync(commandsPath)) {
  problem(`${ADDON}/${COMMANDS_FILE}`, "missing (every slash command is declared there)");
} else if (fs.existsSync(manualPath)) {
  const manual = fs.readFileSync(manualPath, "utf8");
  const COMMAND = /\{\s*name\s*=\s*"([a-z]+)"/g;
  for (const file of [commandsPath]) {
    const source = fs.readFileSync(file, "utf8");
    for (const match of source.matchAll(COMMAND)) {
      // The comment lines right above the declaration (and the declaration's own line).
      const before = source.slice(0, match.index).split(/\r?\n/);
      let comment = source.slice(match.index).split(/\r?\n/)[0];
      while (before.length > 0 && /^\s*(--.*)?$/.test(before[before.length - 1])) {
        comment = before.pop() + "\n" + comment;
      }
      const temporary = /VERIFY\(/.test(comment);
      if (!temporary && !manual.includes(`\`/okf ${match[1]}\``)) {
        problem(rel(manualPath), `the command "/okf ${match[1]}" (${rel(file)}) is not in the player manual`);
      }
    }
  }
} else {
  problem(rel(manualPath), "missing (the player manual is packaged with the addon)");
}

// English is the development language: no Cyrillic in the Markdown files, except the language name in the
// language setting (translations live in Locales/<code>.lua).
const CYRILLIC = /[Ѐ-ӿ]+/g;
for (const file of files.filter((f) => f.endsWith(".md"))) {
  fs.readFileSync(file, "utf8").split(/\r?\n/).forEach((line, i) => {
    for (const match of line.matchAll(CYRILLIC)) {
      if (match[0] !== "Українська") {
        problem(`${rel(file)}:${i + 1}`, `Cyrillic text "${match[0]}" (documentation is written in English)`);
      }
    }
  });
}

// Verification debt (findMarkers and markerVerdict in addon.mjs): listed; with --release they are problems, unless
// --force ships them with a warning.
const markers = luaFiles.flatMap((file) => findMarkers(fs.readFileSync(file, "utf8"))
  .map((m) => `${rel(file)}:${m.line} ${m.id} ${m.what}`.trimEnd()));
const verdict = markerVerdict(markers, { release, force });
problems.push(...verdict.problems);
const listed = verdict.list.map((m) => `  ${m}`).join("\n");
if (verdict.forced) {
  console.warn(`WARNING: --force: releasing with ${verdict.list.length} open verification marker(s), each an ` +
    `assumption not confirmed in game:\n${listed}`);
} else if (verdict.list.length > 0) {
  console.log(`open verification markers (${verdict.list.length}):\n${listed}`);
}

if (problems.length > 0) {
  console.error(problems.join("\n"));
  console.error(`\n${problems.length} problem(s) found.`);
  process.exit(1);
}
console.log(`OK: ${luaFiles.length} Lua files, ${declared.size} declared globals, version ${version}.`);
