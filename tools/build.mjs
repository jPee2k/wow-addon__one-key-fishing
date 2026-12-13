// Packages the addon into dist/OneKeyFishing/ and dist/OneKeyFishing-<version>.zip.
//   --dev      files from the working folder, version "<package version>-dev+<commit>"
//   --release  files from the last commit, version from package.json; refuses uncommitted changes, then
//              runs tools/check.mjs --release (which also refuses open VERIFY markers) and the tests
//   --force    with --release (`npm run build -- --force`): open VERIFY markers ship, listed as a warning; every
//              other refusal stays
// Only the TOC, the files it lists, Bindings.xml, the .ogg sounds and .tga textures under Media/ and LICENSE /
// README.md / CHANGELOG.md are packaged (tools/addon.mjs), so nothing else can slip in.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { zipSync } from "fflate";
import { ADDON, ROOT, DIST, TOC, LIBS_DIR, MEDIA_DIR, libsFiles, mediaFiles, packageEntries, fail } from "./addon.mjs";

const mode = process.argv[2];
const force = process.argv.slice(3).includes("--force");
if ((mode !== "--dev" && mode !== "--release") || (force && mode !== "--release")) {
  fail("usage: node tools/build.mjs --dev | --release [--force]");
}
const release = mode === "--release";

function git(...args) {
  return execFileSync("git", args, { cwd: ROOT, maxBuffer: 64 * 1024 * 1024 });
}

function gitText(...args) {
  return git(...args).toString("utf8").trim();
}

// Runs another script of the project; its output goes straight to the terminal, a failure stops the build.
function runScript(script, ...args) {
  try {
    execFileSync(process.execPath, [path.join(ROOT, script), ...args], { cwd: ROOT, stdio: "inherit" });
  } catch {
    fail(`${script} failed`);
  }
}

let readFile;
let version;
if (release) {
  if (gitText("status", "--porcelain") !== "") {
    fail("there are uncommitted changes; commit them first (or use `npm run dev`)");
  }
  // Also refuses open VERIFY markers; with --force they ship, listed as a warning.
  runScript("tools/check.mjs", "--release", ...(force ? ["--force"] : []));
  runScript("tests/run.mjs");
  readFile = (file) => git("show", `HEAD:${file}`);
  version = JSON.parse(readFile("package.json").toString("utf8")).version;
} else {
  readFile = (file) => fs.readFileSync(path.join(ROOT, file));
  let commit = "nogit";
  try {
    commit = gitText("rev-parse", "--short", "HEAD");
  } catch {
    // Not a git checkout: the dev version just has no commit.
  }
  version = `${JSON.parse(readFile("package.json").toString("utf8")).version}-dev+${commit}`;
}

// The sound and texture files under Media/ and the libraries' files under Libs/ (their license files and README are packaged
// without a TOC line): in a release from the last commit, like every other file, so the list and the contents come
// from the same place; in a dev build from the working folder.
const committed = (folder) => gitText("ls-tree", "-r", "--name-only", "HEAD", "--", `${ADDON}/${folder}`)
  .split(/\r?\n/).filter(Boolean).map((file) => file.slice(ADDON.length + 1));
const media = release ? committed(MEDIA_DIR) : mediaFiles();
const libs = release ? committed(LIBS_DIR) : libsFiles();
const files = packageEntries(readFile(`${ADDON}/${TOC}`).toString("utf8"), media, libs);
const contents = {};
for (const { from, to } of files) {
  let data;
  try {
    data = readFile(from);
  } catch {
    fail(`"${from}" is listed for packaging but cannot be read`);
  }
  // Like the release packager: in every text file, not only the TOC (check.mjs keeps it out of the others).
  if (/\.(toc|lua|xml)$/.test(to)) {
    data = Buffer.from(data.toString("utf8").replaceAll("@project-version@", version), "utf8");
  }
  contents[to] = data;
}

fs.rmSync(DIST, { recursive: true, force: true });
const folder = path.join(DIST, ADDON);
const zipEntries = {};
for (const [file, data] of Object.entries(contents)) {
  const target = path.join(folder, ...file.split("/"));
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, data);
  zipEntries[`${ADDON}/${file}`] = new Uint8Array(data);
}

const zipName = `${ADDON}-${version.replace(/[^0-9A-Za-z.-]/g, "-")}.zip`;
fs.writeFileSync(path.join(DIST, zipName), zipSync(zipEntries, { level: 9 }));

console.log(`Built ${ADDON} ${version} (${release ? "release, from HEAD" : "dev, from the working folder"}):`);
console.log(`  dist/${ADDON}/  (${files.length} files)`);
console.log(`  dist/${zipName}`);
