// tools/harvest.mjs: saved files in a temporary game tree -> seed/contributions.json and OneKeyFishing/CatchDB/SeedData.lua
// in a temporary output folder. Run by tests/run.mjs (exports `tests`).
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import zlib from "node:zlib";
import luaparse from "luaparse";
import { checkCell, checkKnowledge, cleanReport, contestPoint, contestSquares, foldCase, harvest, parseArgs, parseSeed,
  patchReport, poolCheckReport, problemReport, proofStep, reportStackLine, reportText, seedProblems,
  seedText } from "../../tools/harvest.mjs";

// A JS value as Lua source, the way the game writes saved variables (string and number keys in brackets).
function toLua(value) {
  if (value === null || value === undefined) {
    return "nil";
  }
  if (typeof value === "string") {
    return JSON.stringify(value);
  }
  if (typeof value !== "object") {
    return String(value);
  }
  if (Array.isArray(value)) {
    return `{ ${value.map(toLua).join(", ")} }`;
  }
  const fields = Object.entries(value).map(([key, field]) =>
    `[${/^(0|[1-9]\d*)$/.test(key) ? key : JSON.stringify(key)}] = ${toLua(field)}`);
  return `{\n${fields.join(",\n")}\n}`;
}

function savedFile(records) {
  const db = { schema: 2, shared: { myID: Object.keys(records)[0] || "", mine: {}, records } };
  return `OneKeyFishingDB = ${toLua(db)}\nOneKeyFishingCharDB = nil\n`;
}

const cell = (c, m, items, extra = {}) => ({ c, m, t: (c + m) * 10, i: items, ...extra });
// Link `seq` of a version chain of 4096 links made from `secret` (specs/004-public-channel-sync, data-model.md "The
// version chain"): link 4096 is proofStep(secret), every lower link the step of the one above.
const chains = new Map();
function proofFor(secret, seq) {
  if (!chains.has(secret)) {
    const chain = [];
    chain[4096] = proofStep(secret);
    for (let i = 4095; i >= 0; i -= 1) {
      chain[i] = proofStep(chain[i + 1]);
    }
    chains.set(secret, chain);
  }
  return chains.get(secret)[seq];
}
// A record whose proof is its owner's (the secret is its ID).
const record = (id, epoch, seq, builds) => ({ id, epoch, seq, proof: proofFor(id, seq), builds });
// A record with one cell under game version 1.60.1.
const oneCell = (id, epoch, seq, key, value) => record(id, epoch, seq, { "1.60.1": { [key]: value } });

const A = "aaaaaaaa";
const B = "bbbbbbbb";
const F = "ffffffff";
const BAD = "xxxxxxx2";

// A seed as the writer takes it, with item entries in the cells and in every kind of part.
const sharedSeed = () => ({ epoch: 3, built: "2026-12-01", build: "1.60.1", absorbed: { [A]: { 0: 3 } }, resets: {},
  cells: {
    "1415:3:47": { c: 14, m: 3, t: 170, k: 1, i: { 6291: [10, 12], 6303: [2, 2] },
      q: { 1: { c: 2, m: 0, k: 1, i: { 6303: [1, 1] } } }, p: { c: 2, m: 1, i: { 6303: [1, 1] } },
      l: { 2: { c: 1, i: { 6303: [2, 3] } } } },
    "1416:2:x": { c: 12, m: 0, t: 120, k: 1, i: { 6291: [10, 2], 6303: [2, 2], 6358: [3, 3] } },
    "1417:2:x": { c: 1, m: 0, t: 10, k: 1, i: { 6291: [1, 1] } },
  } });
// The same file as versions before the shared entries wrote it: no P, every entry in its place.
function oldLayout(text) {
  const [, list] = text.match(/^local P = \{([^;]*?) \}\nns\.SeedData/m);
  const entries = list.match(/\{ \d+, \d+ \}/g);
  return text.replace(/^-- P: .*\n/m, "").replace(/^local P = [^;]*?\nns\.SeedData/m, "ns.SeedData")
    .replace(/P\[(\d+)\]/g, (_, n) => entries[n - 1]);
}
const problemsOf = (text, options) => seedProblems(luaparse.parse(text, { luaVersion: "5.1" }), options);

// A game tree with two accounts, plus a friend's file (one good record, one with impossible numbers) and a file
// that is not Lua at all.
function setup() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-"));
  const addonsDir = path.join(root, "Game", "Interface", "AddOns");
  fs.mkdirSync(addonsDir, { recursive: true });
  const write = (file, text) => {
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.writeFileSync(file, text);
  };
  const account = (name, records) =>
    write(path.join(root, "Game", "WTF", "Account", name, "SavedVariables", "OneKeyFishing.lua"), savedFile(records));
  account("ONE", { [A]: record(A, 0, 3, { "1.60.1": { "1415:3:47": cell(10, 1, { 6291: [6, 7], 6303: [4, 4] },
    { px: 4300, py: 7800 }) } }) });
  account("TWO", { [B]: record(B, 0, 1, { "1.60.1": { "1415:3:47": cell(5, 0, { 6291: [5, 5] }),
    "1416:2:x": cell(3, 0, { 6358: [3, 3] }) } }) });
  const friend = path.join(root, "friend.lua");
  write(friend, savedFile({
    [F]: oneCell(F, 0, 2, "1415:3:47", cell(2, 0, { 6291: [2, 2] }, { p: { c: 1, i: { 6291: [1, 1] } } })),
    [BAD]: record(BAD, 0, 1, { "1.60.1": { "1415:3:47": { c: 900, m: 0, t: 120, i: {} } } }),
  }));
  const broken = path.join(root, "broken.lua");
  write(broken, "OneKeyFishingDB = { this is not lua");
  const outDir = path.join(root, "out");
  return { root, addonsDir, friend, broken, outDir };
}

function readSeed(outDir) {
  const text = fs.readFileSync(path.join(outDir, "OneKeyFishing", "CatchDB", "SeedData.lua"), "utf8");
  return { text, store: JSON.parse(fs.readFileSync(path.join(outDir, "seed", "contributions.json"), "utf8")) };
}

// The seed's cells, read back from the written Lua with the harvest's own reader; item and pool entries as
// [catches, pieces] arrays.
function seedCells(text) {
  const items = (table) => Object.fromEntries(Object.entries(table).map(([id, entry]) => [id, [entry[1], entry[2]]]));
  return Object.fromEntries(Object.entries(parseSeed(text).cells).map(([key, cell]) => [key, {
    ...cell, i: items(cell.i), ...(cell.p ? { p: { ...cell.p, i: items(cell.p.i) } } : {}),
  }]));
}

const NOW = new Date("2026-12-01T12:00:00Z");

function run(env, extra = {}) {
  return harvest({ addonsDir: env.addonsDir, files: [env.friend, env.broken], outDir: env.outDir, now: NOW, ...extra });
}

// A minimal CBOR encoder (RFC 8949) for the size check of part 4: maps, arrays, unsigned and negative integers and
// text strings, the subset a record uses. Map keys that are whole numbers in text ("1519") are encoded as integers,
// as the game encodes a Lua table's number keys. The game's encoder may differ by a few bytes; V18 confirms the size
// in game.
function cborHead(major, value) {
  if (value < 24) {
    return Buffer.from([(major << 5) | value]);
  }
  const sizes = [[0xff, 24, 1], [0xffff, 25, 2], [0xffffffff, 26, 4]];
  for (const [max, info, bytes] of sizes) {
    if (value <= max) {
      const out = Buffer.alloc(1 + bytes);
      out[0] = (major << 5) | info;
      out.writeUIntBE(value, 1, bytes);
      return out;
    }
  }
  throw new Error(`too large for this encoder: ${value}`);
}

function cbor(value) {
  if (typeof value === "number") {
    if (!Number.isInteger(value)) {
      throw new Error(`not an integer: ${value}`);
    }
    return value >= 0 ? cborHead(0, value) : cborHead(1, -1 - value);
  }
  if (typeof value === "string") {
    const bytes = Buffer.from(value, "utf8");
    return Buffer.concat([cborHead(3, bytes.length), bytes]);
  }
  if (Array.isArray(value)) {
    return Buffer.concat([cborHead(4, value.length), ...value.map(cbor)]);
  }
  const entries = Object.entries(value);
  return Buffer.concat([cborHead(5, entries.length), ...entries.flatMap(([key, field]) =>
    [cbor(/^\d+$/.test(key) ? Number(key) : key), cbor(field)])]);
}

// The record as the exchange sends it: CBOR, then raw Deflate, then Base64 (Share.lua, research R4 of part 2).
const encodedSize = (record) => zlib.deflateRawSync(cbor(record)).toString("base64").length;

// --- The problem reports (spec 041) ---------------------------------------------------------------------------

// The fixtures of tests/core/report_text_test.lua and tests/exchange/share/report_field_test.lua, the same inputs:
// the harvest's copy of the rules gives what the client's gives.
const AT = "Interface/AddOns/OneKeyFishing/";
const TEXT_CASES = [
  [`${AT}Catch/Stats.lua:120: attempt to index a nil value (field 'cells')`, 160,
    "Catch/Stats.lua:120: attempt to index a nil value (field 'cells')"],
  ["Interface\\AddOns\\OneKeyFishing\\Catch\\Stats.lua:120: attempt to call a nil value", 160,
    "Catch/Stats.lua:120: attempt to call a nil value"],
  [`[string "@${AT}Core/Core.lua"]:12: bad argument #1`, 160, "Core/Core.lua:12: bad argument #1"],
  [`${AT}UI/Widgets.lua:535`, 160, "UI/Widgets.lua:535"],
  ["Interface/AddOns/SomeOtherAddon/Hook.lua:7: boom", 160, "?:7: boom"],
  ["Interface/AddOns/OneKeyFishingExtra/Core.lua:3: boom", 160, "?:3: boom"],
  ["Interface/AddOns/Blizzard_SharedXML/Mixin.lua:9: boom", 160, "?:9: boom"],
  ["Interface/FrameXML/ChatFrame.lua:42: boom", 160, "?:42: boom"],
  ["Foo.lua:7: boom", 160, "?:7: boom"],
  ['[string "/run print(1)"]:1: boom', 160, "?:1: boom"],
  ["bad argument #1 to 'SetText' (string expected, got nil)", 160,
    "bad argument #1 to 'SetText' (string expected, got nil)"],
  ['attempt to call field "x.y" (a nil value)', 160, 'attempt to call field "x.y" (a nil value)'],
  ["attempt to call method 'Frame:Hide' (a nil value)", 160, "attempt to call method 'Frame:Hide' (a nil value)"],
  ["whisper to 'Jane Doe' failed", 160, "whisper to '?' failed"],
  ['said "hello there"', 160, 'said "?"'],
  [`\`${"a".repeat(41)}'`, 160, "`?'"],
  ["can't find 'Jane Doe' and `x y'", 160, "can't find '?'"],
  ["you're 'Jane' and it's 'Jane Doe'", 160, "you're 'Jane' and it's '?'"],
  ["`GetItemInfo' is gone", 160, "`GetItemInfo' is gone"],
  ["name \xd0\x9a\xd0\xbe\xd1\x81\xd1\x82\xd1\x8f here", 160, "name ?????????? here"],
  ["a\tb\nc", 160, "a?b?c"],
  ["a     b", 160, "a b"],
  ["x".repeat(300), 160, "x".repeat(160)],
  ["y".repeat(100), 64, "y".repeat(64)],
  ["Interface/AddOns/Other/Hook.lua:7: whisper to 'Jane Doe' \xd0\x9a", 160, "?:7: whisper to '?' ??"],
  ["bad 'Jon Doe'x end", 160, "bad '?"],
  ["x'Jon Doe' end", 160, "x'?' end"],
  ["'Jon's boat' sank", 160, "'?' sank"],
  ["bad `value", 160, "bad `?"],
  ['bad "value', 160, 'bad "?'],
  ['[string "print("Jon Doe")"]:1: oops', 160, "?:1: oops"],
  ["C:/Users/John Doe/Games/WoW/Interface/AddOns/Other/x.lua:7: boom", 160, "?:7: boom"],
  ["D:\\Users\\Jane\\x.lua:3: boom", 160, "?:3: boom"],
  ["Interface/AddOns/OtherAddon/media/a.tga not found", 160, "?"],
  ["Interface/AddOns/Some Addon/Core.lua:3: boom", 160, "?:3: boom"],
  ["Interface/AddOns/OneKeyFishing/UI/a.lua and Interface/AddOns/Other/b.tga", 160, "UI/a.lua and ?"],
  ["Interface/AddOns/OneKeyFishing/Media/a.tga", 160, "Interface/AddOns/OneKeyFishing/Media/a.tga"],
  ["players' data 'Bob Smith'", 160, "players'?'"],
  ["rock'n'roll 'Bob Smith'", 160, "rock'n'?'"],
  ["it'_'v SECRET'x", 160, "it'?'x"],
  ["got 'a'x and 'Bob Smith'", 160, "got '?'"],
  ["unfinished string near ''hi Bob Smith'", 160, "unfinished string near '?'"],
  ["to 'format' (got 'Jane Doe') at 'SetText'", 160, "to 'format' (got '?'"],
  ["Interface/AddOns/OneKeyFishing/../Other/x.lua:3: boom", 160, "?:3: boom"],
  ["\\\\server\\Users\\Bob Smith\\Interface\\AddOns\\OneKeyFishing\\Core\\Core.lua:3: x", 160, "?:3: x"],
  ["x 'abcdef' y", 6, "x '?"],
  ["Interface/AddOns/OneKeyFishing/Media/x.tga", 25, "?"],
];
const LINE_CASES = [
  [`${AT}Core/Core.lua:201: in function <${AT}Core/Core.lua:190>`, "Core/Core.lua:201"],
  ["  Interface\\AddOns\\OneKeyFishing\\Catch\\Stats.lua:120: in function 'Record'", "Catch/Stats.lua:120"],
  [`[string "@${AT}UI/Toast.lua"]:33: in function <...>`, "UI/Toast.lua:33"],
  [`[${AT}UI/Toast.lua]:33: in function 'Show'`, "UI/Toast.lua:33"],
  ["[Interface/AddOns/SomeOtherAddon/Hook.lua]:7: in function", null],
  ["Catch/Stats.lua:120", "Catch/Stats.lua:120"],
  ["Interface/AddOns/Blizzard_Menu/Menu.lua:10: in function", null],
  ["Interface/AddOns/SomeOtherAddon/Hook.lua:7: in function", null],
  ["Interface/AddOns/OneKeyFishingExtra/Core.lua:3: in function", null],
  ["[C]: in function 'xpcall'", null],
  [`in combat: yes, last addon menu: x 3 s ago, addon line: ${AT}UI/Widgets.lua:535`, null],
];
const goodReport = () => ({ v: 1, a: "1.12.0", u: [12345, 67890], e: [{ x: "FISH_CAUGHT",
  m: "Catch/Stats.lua:120: attempt to index a nil value (field 'cells')", s: ["Catch/Stats.lua:120", "Core/Core.lua:201"],
  n: 3 }] });

// Saved files of records with reports, one file per entry of `files`, in a game tree with no account of its own.
function reportEnv(files) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-reports-"));
  const addonsDir = path.join(root, "Game", "Interface", "AddOns");
  fs.mkdirSync(addonsDir, { recursive: true });
  const paths = files.map((records, index) => {
    const file = path.join(root, `saved${index}.lua`);
    fs.writeFileSync(file, savedFile(Object.fromEntries(records.map((item) => [`${item.id}@${item.epoch}`, item]))));
    return file;
  });
  return { root, addonsDir, files: paths, outDir: path.join(root, "out") };
}
const withReport = (id, r, epoch = 0, seq = 1) => ({ ...oneCell(id, epoch, seq, "1415:3:47", cell(2, 0, { 6291: [2, 2] })), r });
const sectionOf = (lines, title) => {
  const start = lines.findIndex((line) => line.startsWith(title));
  if (start < 0) {
    return [];
  }
  const end = lines.findIndex((line, index) => index > start && !line.startsWith(" "));
  return lines.slice(start, end < 0 ? lines.length : end);
};

export const reportTests = [
  {
    name: "the harvest's copy of the report's text rules gives the client's results, idempotent",
    fn() {
      for (const [input, max, expected] of TEXT_CASES) {
        assert.equal(reportText(input, max), expected, input);
        assert.equal(reportText(expected, max), expected, `idempotent: ${input}`);
      }
      const started = Date.now();
      for (const long of ["`".repeat(4096), "a".repeat(4096), `${"a/".repeat(2048)}.lua`, '[string "'.repeat(455),
        "AddOns/".repeat(585), "x.lua".repeat(819), "'x".repeat(2048)]) {
        reportText(long, 160);
      }
      assert.ok(Date.now() - started < 1000, "linear in the text");
      assert.equal(reportText('[string "@Interface/AddOns/OneKeyFishing/Core/Core.lua"]:3: x [string "a"]:1: y', 160),
        "Core/Core.lua:3: x ?:1: y");
      assert.equal(reportText(null, 160), null);
      assert.equal(reportText(12, 160), null);
      for (const [input, expected] of LINE_CASES) {
        assert.equal(reportStackLine(input), expected, input);
      }
    },
  },
  {
    name: "cleanReport keeps what fits the client's rules and drops the rest",
    fn() {
      assert.deepEqual(cleanReport(goodReport()), goodReport());
      assert.equal(cleanReport(null), null);
      assert.equal(cleanReport("x"), null);
      for (const change of [(r) => { r.v = 0; }, (r) => { r.v = 1001; }, (r) => { r.v = 1.5; }, (r) => { r.v = "1"; },
        (r) => { r.a = ""; }, (r) => { r.a = "1".repeat(33); }, (r) => { r.a = "1.2 beta"; }, (r) => { r.a = 12; }]) {
        const r = goodReport();
        change(r);
        assert.equal(cleanReport(r), null, JSON.stringify(r));
      }
      assert.deepEqual(cleanReport({ ...goodReport(), u: [0, -3, 2.5, 2147483648, "7", 30, 30, 20] }).u, [20, 30]);
      const many = cleanReport({ ...goodReport(), u: Array.from({ length: 40 }, (_, i) => 40 - i) }).u;
      assert.deepEqual(many, Array.from({ length: 16 }, (_, i) => i + 1));
      assert.equal(cleanReport({ v: 1, a: "1", u: ["x"] }), null, "neither u nor e left");
      const lines = ["Catch/Stats.lua:1", "Catch/Stats.lua:2", "Catch/Stats.lua:3", "Catch/Stats.lua:4"];
      const big = cleanReport({ v: 1, a: "1", e: Array.from({ length: 10 }, (_, i) => ({ x: `C${i + 1}`,
        m: "m".repeat(160), s: lines, n: 1 })) }).e;
      assert.equal(big.length, 8, "2,048 bytes: 8 entries of 230");
      assert.equal(cleanReport({ v: 1, a: "1", e: Array.from({ length: 12 }, (_, i) => ({ x: `C${i}`, m: "m", n: 1 })) })
        .e.length, 10);
      const odd = cleanReport({ v: 1, a: "1", e: [{ m: "no context", n: 1 }, { x: "x", n: 1 }, { x: "x", m: "m", n: 0 },
        { x: "", m: "m", n: 1 }, "junk", { x: "ok", m: "kept", n: 2, extra: 1 }], extra: "x" });
      assert.deepEqual(odd, { v: 1, a: "1", e: [{ x: "ok", m: "kept", n: 2 }] });
      const stack = cleanReport({ v: 1, a: "1", e: [{ x: "x", m: "m", n: 1, s: ["Catch/Stats.lua:1",
        "Interface/AddOns/Other/x.lua:2", "not a line", 5, "Core/Core.lua:3", "UI/Toast.lua:4", "Fishing/Mode.lua:5",
        "Pools/Judge.lua:6"] }] }).e[0].s;
      assert.deepEqual(stack, ["Catch/Stats.lua:1", "Core/Core.lua:3", "UI/Toast.lua:4", "Fishing/Mode.lua:5"]);
      const raw = cleanReport({ v: 1, a: "1", e: [{ x: `menu ${"z".repeat(100)}`, n: 1,
        m: "Interface/AddOns/Other/Hook.lua:7: whisper to 'Jane Doe' \xd0\x9a" }] }).e[0];
      assert.equal(raw.m, "?:7: whisper to '?' ??");
      assert.equal(raw.x.length, 64);
      for (const value of [{}, { v: 1 }, { v: 1, a: "1", u: "x", e: 5 }, { v: 1, a: "1", e: [{ s: "x" }] },
        { v: 1, a: "1", e: [{ x: {}, m: {}, n: {} }] }, { v: 1, a: "1", u: [{}, true] }]) {
        cleanReport(value);
      }
    },
  },
  {
    name: "the run keeps the newest unit's report per ID, never stores r, and a broken r refuses nothing",
    fn() {
      const C = "cccccccc";
      const D = "dddddddd";
      const E = "eeeeeeee";
      const env = reportEnv([
        [withReport(C, { v: 1, a: "1.12.0", u: [111] }, 0, 1), withReport(D, "junk")],
        [withReport(C, { v: 1, a: "1.12.0", u: [222] }, 0, 2), withReport(E, { v: 1, a: "1.12.0", u: [333] }, 1)],
        [withReport(E, { v: 1, a: "1.12.0", u: [444] }, 0, 2)],
        // The same unit as relayed by a client before 041 (r dropped), read before the copy that has it.
        [withReport("ffffffff", undefined, 0, 1)],
        [withReport("ffffffff", { v: 1, a: "1.12.0", u: [888] }, 0, 1)],
      ]);
      const result = harvest({ addonsDir: env.addonsDir, files: env.files, outDir: env.outDir, now: NOW });
      assert.equal(result.ok, true);
      const text = result.report.join("\n");
      assert.match(text, /^ {4}222 {5}1 player\(s\)$/m, "C's newer seq");
      assert.doesNotMatch(text, /^ {4}111 /m, "not C's older seq");
      assert.match(text, /^ {4}333 {5}1 player\(s\)$/m, "E's higher epoch");
      assert.doesNotMatch(text, /^ {4}444 /m, "not E's lower epoch, though read later with a higher seq");
      assert.match(text, /^ {4}888 {5}1 player\(s\)$/m, "the same unit's copy with r wins over one without");
      const { store } = readSeed(env.outDir);
      assert.ok(store.contributions[`${D}@0`], "the record with a broken r is accepted");
      assert.equal(JSON.stringify(store).includes('"r"'), false, "no r in seed/contributions.json");
      const again = harvest({ addonsDir: env.addonsDir, files: [], outDir: env.outDir, now: NOW });
      assert.equal(sectionOf(again.report, "Problem reports").length, 0, "a run without input prints no report");
    },
  },
  {
    name: "blocked IDs and disputed units leave their reports out",
    fn() {
      const G = "gggggggg";
      const H = "hhhhhhhh";
      const reports = new Map([[G, { epoch: 0, seq: 1, r: { v: 1, a: "1.12.0", u: [555] } }],
        [H, { epoch: 0, seq: 1, r: { v: 1, a: "1.12.0", u: [666] } }],
        ["kkkkkkkk", { epoch: 0, seq: 1, r: { v: 1, a: "1.12.0", u: [777] } }]]);
      const lines = problemReport({ blocked: { [G]: "" }, disputed: { [`${H}@0`]: "x" } }, reports).join("\n");
      assert.doesNotMatch(lines, /555|666/);
      assert.match(lines, /777/);
      assert.match(lines, /^Problem reports: 1 contribution\(s\) \(1\.12\.0: 1\)$/m);
    },
  },
  {
    name: "unanswered auction items: players per item, candidates at 3, one ID once, older versions only counted",
    fn() {
      const ids = ["paaaaaaa", "qaaaaaaa", "raaaaaaa"];
      const env = reportEnv([
        [withReport(ids[0], { v: 1, a: "1.12.0", u: [12345] }), withReport(ids[1], { v: 1, a: "1.12.0", u: [12345] })],
        [withReport(ids[2], { v: 1, a: "1.11.1", u: [12345, 67890] }), withReport(ids[0], { v: 1, a: "1.12.0",
          u: [12345] })],
        [withReport("saaaaaaa", { v: 1, a: "1.10.0", u: [99999] })],
      ]);
      const unanswered = path.join("OneKeyFishing", "GameData", "AuctionUnanswered.lua");
      const result = harvest({ addonsDir: env.addonsDir, files: env.files, outDir: env.outDir, now: NOW });
      const section = sectionOf(result.report, "Problem reports");
      assert.deepEqual(section, [
        "Problem reports: 4 contribution(s) (1.12.0: 2, 1.11.1: 1, older: 1)",
        "  Auction items the house did not answer (1.12.0, 1.11.1):",
        "    12345   3 player(s)   candidate for GameData/AuctionUnanswered.lua",
        "    67890   1 player(s)",
        "  Older versions: 0 error entries from 1 contribution(s), 1 auction item(s)",
      ]);
      assert.equal(fs.existsSync(path.join(env.outDir, unanswered)), false, "the bundled list is not written");
    },
  },
  {
    name: "errors grouped per current version by context, message and first stack line; older ones counted",
    fn() {
      const entry = (n, s = ["Catch/Stats.lua:120", "Core/Core.lua:201"]) => ({ x: "FISH_CAUGHT",
        m: "Catch/Stats.lua:120: attempt to index a nil value", s, n });
      const reports = new Map([
        ["aaaaaaa2", { epoch: 0, seq: 1, r: { v: 1, a: "1.12.0", e: [entry(5), { x: "ADDON_ACTION_BLOCKED",
          m: "Frame:Hide()", n: 1 }] } }],
        ["aaaaaaa3", { epoch: 0, seq: 1, r: { v: 1, a: "1.12.0", e: [entry(12, ["Catch/Stats.lua:120"])] } }],
        ["aaaaaaa4", { epoch: 0, seq: 1, r: { v: 1, a: "1.11.1", e: [{ x: "Receipt", m: "Catch/Receipt.lua:88: bad",
          s: ["Catch/Receipt.lua:88"], n: 5 }] } }],
        ["aaaaaaa5", { epoch: 0, seq: 1, r: { v: 1, a: "1.10.0", e: [entry(1), entry(2)] } }],
        ["aaaaaaa6", { epoch: 0, seq: 1, r: { v: 1, a: "dev", e: [entry(1)] } }],
      ]);
      assert.deepEqual(problemReport({ blocked: {}, disputed: {} }, reports), [
        "Problem reports: 5 contribution(s) (1.12.0: 2, 1.11.1: 1, older: 2)",
        "  Errors of 1.12.0:",
        "    2 player(s), 17x  FISH_CAUGHT  Catch/Stats.lua:120: attempt to index a nil value",
        "        at Catch/Stats.lua:120 < Core/Core.lua:201",
        "    1 player(s), 1x   ADDON_ACTION_BLOCKED  Frame:Hide()",
        "  Errors of 1.11.1:",
        "    1 player(s), 5x   Receipt  Catch/Receipt.lua:88: bad",
        "        at Catch/Receipt.lua:88",
        "  Older versions: 3 error entries from 2 contribution(s), 0 auction item(s)",
      ]);
    },
  },
];

// --- The patch report (spec 041, research R9) --------------------------------------------------------------------

// A store of included contributions: [id, { build: { key: { item: catches } } }] each.
function patchStore(list, resets = {}) {
  const contributions = {};
  for (const [id, builds] of list) {
    contributions[`${id}@0`] = { id, epoch: 0, seq: 1, builds: Object.fromEntries(Object.entries(builds).map(
      ([build, cells]) => [build, Object.fromEntries(Object.entries(cells).map(([key, items]) => {
        const c = Object.values(items).reduce((sum, n) => sum + n, 0);
        return [key, { c, m: 0, t: c * 10, i: Object.fromEntries(Object.entries(items).map(([item, n]) =>
          [item, { 1: n, 2: n }])) }];
      }))])) };
  }
  return { contributions, blocked: {}, disputed: {}, resets };
}
const PLAYERS = ["paaaaaa2", "paaaaaa3", "paaaaaa4", "paaaaaa5"];
const OLD = "1.60.1";
const NEW = "1.61.0";
// A place whose main fish swaps: `before` catches of 6291 per player before, `after` of 6303 after, for `players`.
const swapped = (key, players, before, after) => players.map((id) => [id, { [OLD]: { [key]: { 6291: before } },
  [NEW]: { [key]: { 6303: after } } }]);
const listedMaps = (lines) => lines.filter((line) => /^ {2}map /.test(line)).map((line) => line.match(/map (\d+)/)[1]);

export const patchTests = [
  {
    name: "the patch report: nothing with one game version; a swapped fish lists its map with the reset line",
    fn() {
      assert.deepEqual(patchReport(patchStore([[PLAYERS[0], { [OLD]: { "1415:3:47": { 6291: 500 } } }]]), OLD), []);
      const store = patchStore([...swapped("1415:3:47", PLAYERS.slice(0, 3), 50, 70),
        ...PLAYERS.slice(0, 3).map((id) => [`${id.slice(0, 7)}z`, { [OLD]: { "1417:3:47": { 6291: 50 } },
          [NEW]: { "1417:3:47": { 6291: 70 } } }])]);
      const lines = patchReport(store, NEW);
      assert.match(lines[0], /^Patch report: 1\.61\.0 against the earlier game versions \(share change >= 0\.4/);
      assert.deepEqual(listedMaps(lines), ["1415"], "the unchanged map is not listed");
      assert.ok(lines.includes("  map 1415: share change 1.00 over 1 place(s), 150 catches before, 210 after from 3 "
        + "contribution(s)"), lines.join("\n"));
      assert.ok(lines.includes("    if the catch changed: npm run harvest -- --reset 1415"));
      assert.deepEqual(listedMaps(patchReport({ ...store, resets: { 1415: NEW } }, NEW)), [], "reset to the newest");
    },
  },
  {
    name: "the patch report's thresholds: 200 catches after from 3 contributions, places of 100 / 50, score 0.4",
    fn() {
      const at = (players, before, after) => listedMaps(patchReport(patchStore(swapped("1415:3:47", players, before,
        after)), NEW));
      assert.deepEqual(at(PLAYERS.slice(0, 2), 100, 150), [], "2 contributions");
      assert.deepEqual(at(PLAYERS.slice(0, 3), 34, 67), ["1415"], "102 before, 201 after");
      assert.deepEqual(at(PLAYERS.slice(0, 3), 33, 67), [], "99 before: not compared");
      assert.deepEqual(at(PLAYERS.slice(0, 3), 34, 66), [], "198 after");
      // Score: 60 % of the catch after stays 6291, 40 % is a new fish: total variation exactly 0.4.
      const mixed = (share) => listedMaps(patchReport(patchStore(PLAYERS.slice(0, 4).map((id) => [id, {
        [OLD]: { "1415:3:47": { 6291: 50 } }, [NEW]: { "1415:3:47": { 6291: 100 - share, 6303: share } } }])), NEW));
      assert.deepEqual(mixed(40), ["1415"], "0.40");
      assert.deepEqual(mixed(39), [], "0.39");
      // A place under 50 after is not compared, even beside one that is.
      const small = patchReport(patchStore(PLAYERS.slice(0, 3).map((id) => [id, {
        [OLD]: { "1415:3:47": { 6291: 50 }, "1415:3:48": { 6291: 50 } },
        [NEW]: { "1415:3:47": { 6303: 70 }, "1415:3:48": { 6303: 16 } } }])), NEW);
      assert.ok(small.some((line) => line.includes("over 1 place(s)")), small.join("\n"));
    },
  },
  {
    name: "the patch report's new items: 10 catches from 3 contributions on a map of 2,000 catches before",
    fn() {
      const store = (before, catches, players, extra = []) => patchStore([
        [PLAYERS[3], { [OLD]: { "1416:2:x": { 6358: before } } }],
        ...players.map((id, index) => [id, { [NEW]: { "1416:2:47": { 6359: catches[index] } } }]),
        ...extra]);
      const lines = patchReport(store(2000, [4, 4, 2], PLAYERS.slice(0, 3)), NEW);
      assert.deepEqual(listedMaps(lines), ["1416"]);
      assert.ok(lines.includes("  map 1416: no share change measured, 2000 catches before, 10 after from 3 "
        + "contribution(s)"), lines.join("\n"));
      assert.ok(lines.includes("    new items: 6359 (10 catches)"));
      assert.deepEqual(listedMaps(patchReport(store(2000, [4, 4, 1], PLAYERS.slice(0, 3)), NEW)), [], "9 catches");
      assert.deepEqual(listedMaps(patchReport(store(2000, [5, 5], PLAYERS.slice(0, 2)), NEW)), [], "2 contributions");
      assert.deepEqual(listedMaps(patchReport(store(1999, [4, 4, 2], PLAYERS.slice(0, 3)), NEW)), [], "1,999 before");
      // The share change first, a map listed only for new items last.
      const both = patchReport(store(2000, [4, 4, 2], PLAYERS.slice(0, 3),
        swapped("1999:3:47", ["taaaaaa2", "taaaaaa3", "taaaaaa4"], 50, 70)), NEW);
      assert.deepEqual(listedMaps(both), ["1999", "1416"]);
    },
  },
  {
    name: "the patch report counts a map reset to an older version from its reset on, and no blocked contribution",
    fn() {
      const MID = "1.60.5";
      const list = PLAYERS.slice(0, 3).map((id) => [id, { [OLD]: { "1415:3:47": { 6303: 50 } },
        [MID]: { "1415:3:47": { 6291: 50 } }, [NEW]: { "1415:3:47": { 6291: 70 } } }]);
      assert.deepEqual(listedMaps(patchReport(patchStore(list), NEW)), ["1415"], "with 1.60.1 the shares moved");
      assert.deepEqual(listedMaps(patchReport(patchStore(list, { 1415: MID }), NEW)), [], "from 1.60.5 on they did not");
      const blocked = patchStore(swapped("1415:3:47", PLAYERS.slice(0, 3), 50, 70));
      blocked.blocked[PLAYERS[0]] = "";
      assert.deepEqual(listedMaps(patchReport(blocked, NEW)), [], "2 contributions left");
      const disputed = patchStore(swapped("1415:3:47", PLAYERS.slice(0, 3), 50, 70));
      disputed.disputed[`${PLAYERS[1]}@0`] = "x";
      assert.deepEqual(listedMaps(patchReport(disputed, NEW)), []);
    },
  },
];

export const tests = [
  {
    name: "a cell with long numbers is written on lines of at most 120 characters and read back whole",
    fn() {
      const cell = { c: 11066, m: 2878, u: 188, t: 215038, x: 10848, r: 11646, px: 3792693, py: 10586100, k: 153,
        i: { 6291: [10, 12] } };
      const text = seedText({ epoch: 1, built: "2027-01-02", build: "1.60.1", absorbed: {}, resets: {},
        cells: { "1434:3:27": cell } });
      assert.ok(text.split("\n").every((line) => line.length <= 120), text);
      assert.deepEqual(parseSeed(text).cells["1434:3:27"], { ...cell, i: { 6291: { 1: 10, 2: 12 } } });
    },
  },
  {
    name: "harvest sums every valid record of every account and file",
    fn() {
      const env = setup();
      const result = run(env);
      assert.equal(result.ok, true, result.report.join("\n"));
      const cells = seedCells(readSeed(env.outDir).text);
      assert.deepEqual(cells["1415:3:47"], { c: 17, m: 1, t: 180, px: 4300, py: 7800, k: 3,
        i: { 6291: [13, 14], 6303: [4, 4] }, p: { c: 1, i: { 6291: [1, 1] } } });
      assert.deepEqual(cells["1416:2:x"], { c: 3, m: 0, t: 30, k: 1, i: { 6358: [3, 3] } });
    },
  },
  {
    name: "a broken file is rejected; a cell with impossible numbers is skipped, the rest is used",
    fn() {
      const env = setup();
      const report = run(env).report.join("\n");
      // two accounts, the friend's file and the broken one; A, B, F and BAD; only the broken file is rejected
      assert.match(report, /4 file\(s\), 4 record\(s\) read, 1 rejected/);
      assert.match(report, /rejected {2}broken\.lua: does not parse/);
      assert.match(report, /skipped {3}xxxxxxx2 cell 1415:3:47: 900 casts in 120 s of casting/);
      const { store } = readSeed(env.outDir);
      assert.ok(store.contributions[`${F}@0`], "the friend's good record is kept");
      assert.deepEqual(store.contributions[`${BAD}@0`].builds, { "1.60.1": {} }, "without the bad cell");
      assert.equal(seedCells(readSeed(env.outDir).text)["1415:3:47"].c, 17, "the bad cell is not counted");
    },
  },
  {
    name: "a cell whose pool part claims more of an item than the cell has is skipped",
    fn() {
      const env = setup();
      const P = "pppppppp";
      fs.writeFileSync(env.friend, savedFile({
        [P]: record(P, 0, 2, { "1.60.1": {
          "1415:3:47": cell(15, 0, { 6291: [1, 1] }, { p: { c: 15, i: { 6291: [15, 300] } } }),
          "1415:3:11": cell(3, 0, { 6291: [3, 3] }, { p: { c: 2, i: { 6303: [2, 2] } } }),
          "1416:2:x": cell(1, 0, { 6358: [1, 1] }, { p: { c: 1, i: { 6358: [1, 1] } } }),
        } }),
      }));
      const report = run(env).report.join("\n");
      assert.match(report, /skipped {3}pppppppp cell 1415:3:47 \(open water\): item 6291 has impossible counts/);
      assert.match(report, /skipped {3}pppppppp cell 1415:3:11 \(open water\): item \d+ has impossible counts/);
      const cells = seedCells(readSeed(env.outDir).text);
      assert.equal(cells["1415:3:47"].c, 15, "only the two accounts' catches");
      assert.equal(cells["1415:3:11"], undefined, "the cell with a pool item it never counted is gone");
      assert.equal(cells["1416:2:x"].c, 4, "a pool part equal to the cell is kept");
    },
  },
  {
    name: "a cell whose open water claims more catches of an item than it has is skipped",
    fn() {
      const env = setup();
      const P = "pppppppp";
      fs.writeFileSync(env.friend, savedFile({
        [P]: record(P, 0, 2, { "1.60.1": {
          "1415:3:47": cell(10, 0, { 6291: [10, 10] }, { p: { c: 9, i: { 6291: [1, 1] } } }),
          "1416:2:x": cell(2, 0, { 6358: [2, 40] }, { p: { c: 1, i: { 6358: [1, 1] } } }),
        } }),
      }));
      const report = run(env).report.join("\n");
      assert.match(report, /skipped {3}pppppppp cell 1415:3:47 \(open water\): item 6291 has impossible counts/);
      assert.match(report, /skipped {3}pppppppp cell 1416:2:x \(open water\): item 6358 has impossible counts/);
    },
  },
  {
    name: "a weighted contributor's pool part and open water are scaled apart: open water keeps the cell rules",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-pool-weights-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const [id, catches] of [["caaaaaa2", 10], ["daaaaaa2", 10], ["eaaaaaa2", 10], ["faaaaaa2", 10],
        ["haaaaaa2", 1]]) {
        records[id] = oneCell(id, 0, 1, "1415:3:47", cell(catches, 0, { 6291: [catches, catches] },
          { p: { c: catches, i: { 6291: [catches, catches] } } }));
      }
      // The others fished only in pools, so the open water of the sum is the big one's alone.
      // Capped at 10.25 catches: on their own p.c rounds up to 2 and 6303 to 9, while c rounds down to 10.
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 50, "1415:3:47",
        cell(900, 0, { 6303: [755, 755], 6358: [136, 136] }, { p: { c: 136, i: { 6358: [136, 136] } } }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = seedCells(readSeed(outDir).text)["1415:3:47"];
      const open = c.c - c.p.c;
      for (const [itemID, [withItem, pieces]] of Object.entries(c.i)) {
        const [poolWith, poolPieces] = c.p.i[itemID] || [0, 0];
        assert.ok(withItem - poolWith >= 0 && withItem - poolWith <= open, `${itemID}: open catches within ${open}`);
        assert.ok(pieces - poolPieces >= withItem - poolWith, `${itemID}: open pieces at least its catches`);
        assert.ok(pieces - poolPieces <= 20 * (withItem - poolWith), `${itemID}: at most 20 open pieces per catch`);
      }
      assert.ok(c.i["6303"], "the open item is kept");
    },
  },
  {
    name: "the pool part's misses and cut casts: checked, summed and written (spec 040)",
    fn() {
      for (const [p, reason] of [
        [{ c: 1, m: 5, i: {} }, /the pool part's misses do not fit the totals/],
        [{ c: 1, m: 2, u: 3, i: {} }, /the pool part's cut casts do not fit its misses/],
        [{ c: 1, m: 4, u: 2, i: {} }, /the pool part's cut casts do not fit its misses/],
        [{ c: 1, m: 4, u: 0, i: {} }, /the pool part's cut casts do not fit its misses/],
      ]) {
        // the cell: 4 misses, 1 cut; a part's u above the cell's, or open water's u above its misses, is refused
        assert.throws(() => checkCell(cell(1, 4, {}, { u: 1, p }), "k"), reason);
      }
      checkCell(cell(1, 4, {}, { u: 1, p: { c: 1, m: 4, u: 1, i: {} } }), "all in the pool");
      checkCell(cell(1, 4, {}, { u: 1, p: { c: 0, i: {} } }), "an older build's part");
      const env = setup();
      const P = "pppppppp";
      const Q = "qqqqqqqq";
      fs.writeFileSync(env.friend, savedFile({
        [P]: record(P, 0, 9, { "1.60.1": {
          "1446:4:62": cell(3, 4, { 6358: [3, 3] }, { u: 2, p: { c: 2, m: 3, u: 1, i: { 6358: [2, 2] } } }),
          "1446:4:63": cell(1, 1, { 6358: [1, 1] }, { p: { c: 1, m: 1, i: { 6358: [1, 1] } } }),
        } }),
        [Q]: record(Q, 0, 2, { "1.60.1": {
          "1446:4:62": cell(1, 1, { 6358: [1, 1] }, { p: { c: 1, m: 1, i: { 6358: [1, 1] } } }),
          "1446:4:63": cell(1, 0, { 6358: [1, 1] }, { p: { c: 1, i: { 6358: [1, 1] } } }),
        } }),
      }));
      run(env);
      const text = readSeed(env.outDir).text;
      const cells = seedCells(text);
      assert.equal(cells["1446:4:62"].p.m, 4, "the misses summed");
      assert.equal(cells["1446:4:62"].p.u, 1, "the cut casts summed");
      assert.match(text, /p = \{ c = 3, m = 4, u = 1, i = \{/, "written with m and u");
      assert.equal(cells["1446:4:63"].p.m, undefined, "an older build's part leaves the misses unknown");
      checkCell(parseSeed(text).cells["1446:4:62"], "1446:4:62");
    },
  },
  {
    name: "a weighted pool part beside bonus parts is clamped to the scaled cell (spec 040)",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-pool-bonus-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2"]) {
        records[id] = oneCell(id, 0, 3, "1446:4:62", cell(10, 10, { 6291: [10, 10] }));
      }
      // Weighted to about a third: rounding alone would give p.c above the open water's room, an open item below 0,
      // p.m above m and open water's cut casts above its misses; the clamps keep checkCell's rules.
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 9, "1446:4:62", cell(29, 7, { 6358: [14, 15], 6303: [15, 15] }, {
        u: 4,
        p: { c: 14, m: 5, u: 2, i: { 6358: [14, 15] } },
        q: { 1: { c: 2, m: 1, i: { 6303: [2, 2] } } },
      }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = parseSeed(readSeed(outDir).text).cells["1446:4:62"];
      assert.ok(c.p && c.q, "both parts");
      assert.ok(c.p.m <= c.m, "p.m within m");
      checkCell(c, "1446:4:62");
    },
  },
  {
    name: "the epoch grows by one and absorbed names every contribution unit with the seq summed",
    fn() {
      const env = setup();
      run(env);
      const { text, store } = readSeed(env.outDir);
      assert.match(text, /^ {2}epoch = 1,$/m);
      assert.match(text, /^ {2}built = "2026-12-01",$/m);
      assert.match(text, /^ {2}build = "1\.60\.1",$/m);
      for (const [id, seq] of [[A, 3], [B, 1], [F, 2]]) {
        assert.match(text, new RegExp(`^ {4}\\["${id}"\\] = \\{ \\[0\\] = ${seq} \\},$`, "m"), id);
      }
      assert.deepEqual(parseSeed(text).absorbed[A], { 0: 3 }, "read back as epoch -> seq");
      assert.equal(store.epoch, 1);
    },
  },
  {
    name: "running again with the same files gives the same sums",
    fn() {
      const env = setup();
      run(env);
      const first = seedCells(readSeed(env.outDir).text);
      const second = run(env);
      assert.match(second.report.join("\n"), /New places: 0 {3}New items: 0/);
      assert.match(second.report.join("\n"), /Nothing new: OneKeyFishing\/CatchDB\/SeedData\.lua stays at epoch 1/);
      assert.deepEqual(seedCells(readSeed(env.outDir).text), first);
      assert.match(readSeed(env.outDir).text, /^ {2}epoch = 1,$/m, "the epoch does not move without new data");
    },
  },
  {
    name: "a newer seq replaces the stored record instead of adding to it",
    fn() {
      const env = setup();
      run(env);
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 6, "1415:3:47", cell(6, 0, { 6291: [6, 6] })) }));
      run(env);
      assert.equal(seedCells(readSeed(env.outDir).text)["1415:3:47"].c, 10 + 5 + 6);
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 4, "1415:3:47", cell(50, 0, { 6291: [50, 50] })) }));
      run(env);
      assert.equal(seedCells(readSeed(env.outDir).text)["1415:3:47"].c, 21, "an older seq is ignored");
    },
  },
  {
    name: "a reset leaves out the map's data of older game versions",
    fn() {
      const env = setup();
      fs.writeFileSync(env.friend, savedFile({ [F]: record(F, 0, 2, {
        "1.60.1": { "1415:3:47": cell(2, 0, { 6291: [2, 2] }) },
        "1.60.2": { "1415:3:47": cell(4, 0, { 6291: [4, 4] }), "1416:2:x": cell(1, 0, { 6358: [1, 1] }) },
      }) }));
      const report = run(env, { reset: ["1415"] }).report.join("\n");
      assert.match(report, /Reset: map 1415 \(data before 1\.60\.2 left out\)/);
      const { text, store } = readSeed(env.outDir);
      const cells = seedCells(text);
      assert.equal(cells["1415:3:47"].c, 4, "only the 1.60.2 data of map 1415");
      assert.equal(cells["1416:2:x"].c, 3 + 1, "other maps keep every version");
      assert.deepEqual(store.resets, { 1415: "1.60.2" });
      assert.match(text, /^ {4}\[1415\] = "1\.60\.2",$/m);
    },
  },
  {
    name: "a seed over 1 MB is not written",
    fn() {
      const env = setup();
      const big = {};
      for (let n = 0; n < 4; n += 1) {
        const id = `${"cdeg"[n]}${"cdeg"[n]}aaaaaa`;
        const cells = {};
        for (let spot = 0; spot < 1500; spot += 1) {
          const items = {};
          for (let item = 0; item < 12; item += 1) {
            items[10000 + item] = [1, 1];
          }
          const key = `${2000 + n * 100 + Math.floor(spot / 100)}:3:${String(spot % 100).padStart(2, "0")}`;
          cells[key] = cell(12, 0, items);
        }
        big[id] = record(id, 0, 1000, { "1.60.1": cells }); // 180,000 s of casting: 1,000 version steps
      }
      fs.writeFileSync(env.friend, savedFile(big));
      const result = run(env);
      assert.equal(result.ok, false);
      assert.match(result.report.join("\n"), /more than the 1 MB limit; nothing was written/);
      assert.equal(fs.existsSync(path.join(env.outDir, "OneKeyFishing", "CatchDB", "SeedData.lua")), false);
      assert.equal(fs.existsSync(path.join(env.outDir, "seed", "contributions.json")), false);
    },
  },
  {
    name: "the written seed is ASCII, sorted, and no line is longer than 120 characters",
    fn() {
      const env = setup();
      const many = {};
      for (let item = 0; item < 40; item += 1) {
        many[20000 + item] = [1, 1];
      }
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 3, "1415:3:00", cell(40, 0, many)) }));
      run(env);
      const { text } = readSeed(env.outDir);
      assert.equal(/[^\x00-\x7f]/.test(text), false, "ASCII");
      for (const line of text.split("\n")) {
        assert.ok(line.length <= 120, `line of ${line.length}: ${line}`);
      }
      const keys = [...text.matchAll(/^ {4}\["(\d+:\d:(?:\d\d|x))"\]/gm)].map((m) => m[1]);
      assert.deepEqual(keys, [...keys].sort(), "sorted keys");
      assert.equal(Object.keys(seedCells(text)["1415:3:00"].i).length, 40, "every item of a wrapped cell");
    },
  },
  {
    name: "--synthetic writes a valid random seed and leaves the contributions alone",
    fn() {
      const env = setup();
      const result = harvest({ synthetic: 300, outDir: env.outDir, now: NOW });
      assert.equal(result.ok, true);
      assert.match(result.report.join("\n"), /synthetic seed: do not commit/);
      const text = fs.readFileSync(path.join(env.outDir, "OneKeyFishing", "CatchDB", "SeedData.lua"), "utf8");
      const cells = seedCells(text);
      assert.ok(Object.keys(cells).length > 250, "about 300 places (random keys may repeat)");
      for (const [key, value] of Object.entries(cells)) {
        assert.match(key, /^\d+:[0-4]:\d\d$/);
        assert.ok(value.c + value.m <= value.t, key);
      }
      assert.equal(fs.existsSync(path.join(env.outDir, "seed", "contributions.json")), false);
    },
  },
  {
    name: "a cell with px but no py is skipped",
    fn() {
      const env = setup();
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 2, "1415:3:47", cell(2, 0, { 6291: [2, 2] },
        { px: 900 })) }));
      const report = run(env).report.join("\n");
      assert.match(report, /skipped {3}ffffffff cell 1415:3:47: px and py come together/);
      assert.equal(/NaN/.test(readSeed(env.outDir).text), false, "no NaN in the seed");
    },
  },
  {
    name: "k counts the players of a cell, not their records of different epochs",
    fn() {
      const env = setup();
      run(env);
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 1, 1, "1415:3:47", cell(3, 0, { 6291: [3, 3] })) }));
      run(env);
      const sum = seedCells(readSeed(env.outDir).text)["1415:3:47"];
      assert.equal(sum.c, 17 + 3, "both epochs of the friend count");
      assert.equal(sum.k, 3, "A, B and the friend");
    },
  },
  {
    name: "the epoch never goes back, also when the contributions file is lost",
    fn() {
      const env = setup();
      run(env); // epoch 1
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 5, "1415:3:47", cell(9, 0, { 6291: [9, 9] })) }));
      run(env); // new sums: epoch 2
      fs.rmSync(path.join(env.outDir, "seed", "contributions.json")); // the store starts again at epoch 0
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 6, "1415:3:47", cell(12, 0, { 6291: [12, 12] })) }));
      run(env);
      assert.match(readSeed(env.outDir).text, /^ {2}epoch = 3,$/m, "after the shipped seed's epoch 2, not 1");
    },
  },
  {
    name: "other players' records in the author's file go in once each, with the newest seq",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-network-"));
      const G = "gggggggg";
      const H = "hhhhhhhh";
      const J = "jjjjjjjj";
      const withSeen = (value) => ({ ...value, seen: 1761234567 });
      const author = path.join(root, "author.lua");
      fs.writeFileSync(author, savedFile({
        [A]: oneCell(A, 0, 5, "1415:3:47", cell(10, 0, { 6291: [10, 10] })),
        [`${G}@1`]: withSeen(oneCell(G, 1, 2, "1415:3:47", cell(4, 0, { 6291: [4, 4] }))),
        [`${H}@0`]: withSeen(oneCell(H, 0, 6, "1415:3:47", cell(6, 0, { 6291: [6, 6] }))),
        [`${J}@2`]: withSeen(oneCell(J, 2, 1, "1416:2:x", cell(3, 0, { 6358: [3, 3] }))),
      }));
      const other = path.join(root, "other.lua");
      fs.writeFileSync(other, savedFile({
        [`${H}@0`]: withSeen(oneCell(H, 0, 2, "1415:3:47", cell(2, 0, { 6291: [2, 2] }))),
      }));
      const outDir = path.join(root, "out");
      const result = harvest({ files: [author, other], outDir, now: NOW });
      assert.equal(result.ok, true, result.report.join("\n"));
      assert.match(result.report.join("\n"), /Contributions: 4 \(each <id>@<epoch> once/);
      const { text, store } = readSeed(outDir);
      assert.deepEqual(Object.keys(store.contributions).sort(), [`${A}@0`, `${G}@1`, `${H}@0`, `${J}@2`]);
      assert.equal(store.contributions[`${H}@0`].seq, 6, "the newer seq of the duplicate");
      assert.equal(store.contributions[`${G}@1`].seen, undefined, "seen is not kept");
      const cells = seedCells(text);
      assert.equal(cells["1415:3:47"].c, 10 + 4 + 6, "each contribution once");
      assert.equal(cells["1415:3:47"].k, 3, "three players there");
      assert.equal(cells["1416:2:x"].c, 3);
      for (const [id, epoch, seq] of [[A, 0, 5], [G, 1, 2], [H, 0, 6], [J, 2, 1]]) {
        assert.match(text, new RegExp(`^ {4}\\["${id}"\\] = \\{ \\[${epoch}\\] = ${seq} \\},$`, "m"), id);
      }
      const again = harvest({ files: [author, other], outDir, now: NOW });
      assert.match(again.report.join("\n"), /Nothing new: OneKeyFishing\/CatchDB\/SeedData\.lua stays at epoch 1/);
    },
  },
  {
    name: "a received copy older than its owner's record: the seed names its seq, a newer seq goes in next time",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-partial-"));
      const X = "xxxxxxxx";
      const author = path.join(root, "author.lua");
      const outDir = path.join(root, "out");
      // The author's client got X's record at seq 25 (25 catches); X is already further.
      fs.writeFileSync(author, savedFile({
        [A]: oneCell(A, 0, 1, "1415:3:47", cell(1, 0, { 6291: [1, 1] })),
        [`${X}@0`]: oneCell(X, 0, 25, "1415:3:47", cell(25, 0, { 6291: [25, 25] })),
      }));
      harvest({ files: [author], outDir, now: NOW });
      assert.deepEqual(parseSeed(readSeed(outDir).text).absorbed[X], { 0: 25 }, "held up to seq 25");
      // After the release X's own client keeps its seq 40 version (frozen) and peers pass it on: it comes back.
      fs.writeFileSync(author, savedFile({
        [A]: oneCell(A, 0, 1, "1415:3:47", cell(1, 0, { 6291: [1, 1] })),
        [`${X}@0`]: oneCell(X, 0, 40, "1415:3:47", cell(40, 0, { 6291: [40, 40] })),
        [`${X}@1`]: oneCell(X, 1, 3, "1415:3:47", cell(3, 0, { 6291: [3, 3] })),
      }));
      harvest({ files: [author], outDir, now: NOW });
      const { text } = readSeed(outDir);
      assert.deepEqual(parseSeed(text).absorbed[X], { 0: 40, 1: 3 }, "both units, each with its seq");
      assert.equal(seedCells(text)["1415:3:47"].c, 1 + 40 + 3, "the newer seq replaced the older, no catch twice");
    },
  },
  {
    name: "a record whose seq is above its casts is rejected: a made-up seq never replaces the real one",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-seq-"));
      const X = "xxxxxxxx";
      const author = path.join(root, "author.lua");
      const outDir = path.join(root, "out");
      fs.writeFileSync(author, savedFile({
        [A]: oneCell(A, 0, 1, "1415:3:47", cell(1, 0, { 6291: [1, 1] })),
        [`${X}@0`]: oneCell(X, 0, 4, "1415:3:47", cell(4, 0, { 6291: [4, 4] })),
      }));
      harvest({ files: [author], outDir, now: NOW });
      fs.writeFileSync(author, savedFile({
        [A]: oneCell(A, 0, 1, "1415:3:47", cell(1, 0, { 6291: [1, 1] })),
        [`${X}@0`]: oneCell(X, 0, 1000000, "1415:3:47", cell(5, 0, { 6291: [5, 5] })),
      }));
      const report = harvest({ files: [author], outDir, now: NOW }).report.join("\n");
      assert.match(report, /rejected {2}author\.lua xxxx\.\.\.: seq 1000000 is above the record's 5 casts/);
      assert.equal(readSeed(outDir).store.contributions[`${X}@0`].seq, 4, "the real version stays");
    },
  },
  {
    name: "npm run check finds a malformed absorbed entry",
    fn() {
      const text = (absorbed) => "local _, ns = ...\nns.SeedData = { epoch = 1, built = \"\", build = \"\", "
        + `absorbed = ${absorbed}, resets = {}, cells = {} }\n`;
      const problems = (absorbed) => seedProblems(luaparse.parse(text(absorbed), { luaVersion: "5.1" }));
      assert.deepEqual(problems(`{ ["${A}"] = { [0] = 3, [2] = 7 } }`), []);
      assert.equal(problems(`{ ["${A}"] = 0 }`).length, 1, "the old form, an epoch only");
      assert.equal(problems(`{ ["${A}"] = { [0] = -1 } }`).length, 1, "a negative seq");
      assert.equal(problems(`{ ["${A}"] = {} }`).length, 1, "no unit");
    },
  },
  {
    name: "a reset with no contributions to reset fails instead of doing nothing",
    fn() {
      const outDir = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-empty-"));
      const result = harvest({ files: [], outDir, now: NOW, reset: ["1415"] });
      assert.equal(result.ok, false);
      assert.match(result.report.join("\n"), /--reset 1415: no contributions with a game version yet/);
    },
  },
  // --- Part 3 (specs/004-public-channel-sync): the version chain, the casting limit, the weights --------------
  {
    name: "a link step is the same in Node as in the game's Lua (tests/core/proof_test.lua)",
    fn() {
      assert.equal(proofStep("abcdefghijklmnop"), "6oo2y3f2xjjv4lba");
      assert.equal(proofStep(proofStep("abcdefghijklmnop")), "sbb5d3yn6x6u3vuz");
    },
  },
  {
    name: "a newer version that does not continue the stored one's chain is rejected; the stored one stays",
    fn() {
      const env = setup();
      run(env);
      const forged = oneCell(F, 0, 6, "1415:3:47", cell(60, 0, { 6291: [60, 60] }));
      forged.proof = proofFor("a forger", 6);
      fs.writeFileSync(env.friend, savedFile({ [F]: forged }));
      const result = run(env);
      assert.match(result.report.join("\n"),
        /rejected {2}friend\.lua ffff\.\.\.: the proof does not continue the stored version/);
      assert.equal(readSeed(env.outDir).store.contributions[`${F}@0`].seq, 2, "the stored version stays");
      assert.match(result.report.join("\n"), /Disputed: ffffffff@0: versions that are not on one chain/);
      const seed = parseSeed(readSeed(env.outDir).text);
      assert.equal(seed.proofs[F] || seed.absorbed[F], undefined, "left out of the seed: no proof, not absorbed");
      fs.writeFileSync(env.friend, savedFile({ [F]: oneCell(F, 0, 6, "1415:3:47", cell(6, 0, { 6291: [6, 6] })) }));
      run(env);
      assert.equal(readSeed(env.outDir).store.contributions[`${F}@0`].seq, 6, "the owner's version goes in");
    },
  },
  {
    name: "a made-up version met before the owner's lower one: disputed, kept so, and left out of the seed",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-disputed-"));
      const author = path.join(root, "author.lua");
      const friend = path.join(root, "friend.lua");
      const forged = oneCell("uaaaaaa2", 0, 400, "1415:3:47", cell(400, 0, { 6291: [400, 400] }));
      forged.proof = proofFor("a forger", 400);
      forged.builds = { "99.0.0": forged.builds["1.60.1"] }; // any game version a forger likes
      fs.writeFileSync(author, savedFile({ "uaaaaaa2@0": forged }));
      fs.writeFileSync(friend, savedFile({ "uaaaaaa2@0": oneCell("uaaaaaa2", 0, 50, "1415:3:47",
        cell(50, 0, { 6291: [50, 50] })) }));
      const outDir = path.join(root, "out");
      const result = harvest({ files: [author, friend], outDir, now: NOW });
      assert.match(result.report.join("\n"), /Disputed: uaaaaaa2@0: versions that are not on one chain/);
      let seed = parseSeed(readSeed(outDir).text);
      assert.equal(seed.proofs.uaaaaaa2 || seed.absorbed.uaaaaaa2, undefined,
        "left out of the seed: clients keep and pass on their copies, none is deleted or refused");
      assert.equal(seedCells(readSeed(outDir).text)["1415:3:47"], undefined, "in no sum");
      harvest({ files: [author], outDir, now: NOW }); // the next ordinary run, without the friend's file
      seed = parseSeed(readSeed(outDir).text);
      assert.equal(seed.proofs.uaaaaaa2 || seed.absorbed.uaaaaaa2, undefined, "still left out: the dispute is kept");
      // The disputed version's far newer game version decides neither the seed's build nor a reset.
      const friend2 = path.join(root, "friend2.lua");
      fs.writeFileSync(friend2, savedFile({ "vaaaaaa2@0": oneCell("vaaaaaa2", 0, 5, "1415:3:46",
        cell(5, 0, { 6291: [5, 5] })) }));
      const result2 = harvest({ files: [friend2], outDir, now: NOW, reset: ["1415"] });
      assert.match(result2.report.join("\n"), /Reset: map 1415 \(data before 1\.60\.1 left out\)/);
      assert.equal(parseSeed(readSeed(outDir).text).build, "1.60.1", "the seed's build");
    },
  },
  {
    name: "a stored version without a proof (before part 3) and a lower one with a proof: no dispute, no error",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-noproof-"));
      const outDir = path.join(root, "out");
      const old = oneCell("uaaaaaa2", 0, 60, "1415:3:47", cell(60, 0, { 6291: [60, 60] }));
      delete old.proof;
      fs.mkdirSync(path.join(outDir, "seed"), { recursive: true });
      fs.writeFileSync(path.join(outDir, "seed", "contributions.json"),
        JSON.stringify({ epoch: 1, resets: {}, contributions: { "uaaaaaa2@0": old }, blocked: {} }));
      const file = path.join(root, "friend.lua");
      fs.writeFileSync(file, savedFile({ "uaaaaaa2@0": oneCell("uaaaaaa2", 0, 50, "1415:3:47",
        cell(50, 0, { 6291: [50, 50] })) }));
      const report = harvest({ files: [file], outDir, now: NOW }).report.join("\n");
      assert.doesNotMatch(report, / {2}rejected {2}|Disputed/, report);
    },
  },
  {
    name: "a record without a proof, or with more casting than its version steps allow, is rejected",
    fn() {
      const env = setup();
      const noProof = oneCell(F, 0, 2, "1415:3:47", cell(2, 0, { 6291: [2, 2] }));
      delete noProof.proof;
      const tooMuch = oneCell("gggggggg", 0, 1, "1415:3:47", cell(19, 0, { 6291: [19, 19] })); // 190 s in 1 step
      fs.writeFileSync(env.friend, savedFile({ [F]: noProof, gggggggg: tooMuch }));
      const report = run(env).report.join("\n");
      assert.match(report, /the proof is not 16 base32 characters/);
      assert.match(report, /more casting than 1 version steps allow/);
    },
  },
  {
    name: "the seed carries the proof of every absorbed version, and npm run check finds a malformed one",
    fn() {
      const env = setup();
      run(env);
      const seed = parseSeed(readSeed(env.outDir).text);
      assert.deepEqual(seed.proofs[A], { 0: proofFor(A, 3) });
      assert.deepEqual(seed.proofs[F], { 0: proofFor(F, 2) });
      assert.deepEqual(seed.blocked, {});
      const bad = readSeed(env.outDir).text.replace(proofFor(A, 3), "short");
      assert.ok(seedProblems(luaparse.parse(bad, { luaVersion: "5.1" })).some((p) => p.includes("proofs[")));
    },
  },
  {
    name: "from five contributors on, one contribution carries at most a fifth of a cell, within the cell rules",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-weights-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2"]) {
        records[id] = oneCell(id, 0, 1, "1415:3:47", cell(10, 0, { 6291: [10, 10] }));
      }
      // 900 catches, all with one item: capped at a fifth of the weighted total, (40 + T) / 5 = T.
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 50, "1415:3:47",
        cell(900, 0, { 6303: [900, 900] }, { px: 9000, py: 9000 }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = seedCells(readSeed(outDir).text)["1415:3:47"];
      assert.equal(c.k, 5, "five contributors");
      assert.equal(c.c, 40 + 10, "the big one counts as 10 catches (40 / 4)");
      assert.equal(c.r, 940, "the raw catches, for the views' little-data threshold and catch count");
      assert.deepEqual(c.i["6303"], [10, 10], "its item scaled the same way");
      assert.ok(c.c + c.m <= c.t, "casts within the seconds");
      assert.ok(c.px <= 1000 * (c.c + c.m), "positions within range");
    },
  },
  {
    name: "a contributor of few catches and many misses holds at most a fifth of a cell's miss rate",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-weights-misses-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2", "gaaaaaa2"]) {
        records[id] = oneCell(id, 0, 10, "1415:3:47", cell(100, 20, { 6291: [100, 100] }));
      }
      records.haaaaaa2 = oneCell("haaaaaa2", 0, 200, "1415:3:47", cell(1, 3000, { 6291: [1, 1] }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = seedCells(readSeed(outDir).text)["1415:3:47"];
      assert.equal(c.k, 6, "six contributors");
      assert.equal(c.c, 501, "no catches capped: the chances stay");
      // Casts: 5 x 120 and 3001, capped at a fifth: (600 + T) / 5 = T = 150.
      assert.equal(c.m, 100 + Math.round(3000 * 150 / 3001), "its misses scaled by its casts' factor");
      assert.equal(c.x, 500, "the catches weighted by casts: 500 + 1 x 150 / 3001");
      assert.ok(Math.abs(c.m / (c.x + c.m) - (100 + 3000 * 150 / 3001) / 750) < 0.001, "the views' miss rate");
      assert.ok(c.x + c.m <= c.t && c.c + c.m <= c.t, "casts within the seconds");
    },
  },
  {
    name: "a weighted contributor's cell without casts keeps its positions at 0, never NaN",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-weights-empty-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2", "gaaaaaa2"]) {
        records[id] = oneCell(id, 0, 10, "1415:3:47", cell(100, 20, { 6291: [100, 100] }));
      }
      records.haaaaaa2 = oneCell("haaaaaa2", 0, 200, "1415:3:47", cell(1, 3000, { 6291: [1, 1] }));
      // The same ID's other epoch: a cell without casts at that place (valid), and a real one elsewhere.
      records["haaaaaa2@1"] = record("haaaaaa2", 1, 1, { "1.60.1": {
        "1415:3:47": { c: 0, m: 0, t: 0, i: {}, px: 0, py: 0 },
        "1415:3:48": cell(10, 0, { 6291: [10, 10] }) } });
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const text = readSeed(outDir).text;
      assert.ok(!text.includes("NaN"), "no NaN in the seed");
      assert.equal(seedCells(text)["1415:3:47"].px, 0, "the positions of that cell");
    },
  },
  {
    name: "a contributor capped by its catches only: every miss stays, and x gives the miss rate weighted by casts",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-weights-catches-"));
      const file = path.join(root, "author.lua");
      const records = { caaaaaa2: oneCell("caaaaaa2", 0, 200, "1415:3:47", cell(1000, 1000, { 6291: [1000, 1000] })) };
      for (const id of ["daaaaaa2", "eaaaaaa2", "faaaaaa2", "gaaaaaa2"]) {
        records[id] = oneCell(id, 0, 200, "1415:3:47", cell(100, 1900, { 6291: [100, 100] }));
      }
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = seedCells(readSeed(outDir).text)["1415:3:47"];
      assert.equal(c.c, 100 + 400, "the big one capped at 100 catches: (400 + T) / 5 = T");
      assert.deepEqual(c.i["6291"], [500, 500], "its item scaled the same way");
      assert.equal(c.m, 1000 + 4 * 1900, "nobody is over a fifth of the casts: every miss stays");
      assert.equal(c.x, 1000 + 400, "the catches weighted by casts");
      assert.equal(c.m / (c.x + c.m), 0.86, "the views' miss rate is the real one here");
      // spec 024: the time goes with the catches, so the big one keeps its pace (1000 in 20000 s -> 100 in 2000 s)
      assert.equal(c.t, 2000 + 4 * 20000, "its time scaled by its catches' factor, not its casts'");
    },
  },
  {
    name: "five contributors with only four catching: nothing is weighted, as in the views",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-weights-few-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const [id, catches] of [["caaaaaa2", 40], ["daaaaaa2", 30], ["eaaaaaa2", 20], ["faaaaaa2", 10]]) {
        records[id] = oneCell(id, 0, 5, "1415:3:47", cell(catches, 0, { 6291: [catches, catches] }));
      }
      records.gaaaaaa2 = record("gaaaaaa2", 0, 5, { "1.60.1": { "1415:3:47": cell(0, 10, {}),
        "1415:3:48": cell(0, 5, {}) } });
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const cells = seedCells(readSeed(outDir).text);
      const c = cells["1415:3:47"];
      assert.equal(c.k, 4, "four players: one who only missed is none, as in the views");
      assert.equal(c.r, undefined, "nothing weighted: no raw catches apart");
      assert.equal(cells["1415:3:48"].k, 0, "a cell of misses only has no player");
      assert.equal(c.c, 100, "every catch counts (weighting would have capped each one at 0)");
      assert.equal(c.m, 10, "the misses stay");
      assert.deepEqual(c.i["6291"], [100, 100], "the item unscaled");
    },
  },
  {
    name: "casting under an unknown build does not count against the version steps: the honest record goes in",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-unknown-build-"));
      const file = path.join(root, "author.lua");
      // seq 2 allows 360 s: 120 s under 1.60.1, and 300 s while GetBuildInfo failed (casts that raise no seq).
      const records = { caaaaaa2: record("caaaaaa2", 0, 2, { "1.60.1": { "1415:3:47": cell(12, 0, { 6291: [12, 12] }) },
        unknown: { "1415:3:47": cell(30, 0, { 6291: [30, 30] }) } }) };
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      const result = harvest({ files: [file], outDir, now: NOW });
      assert.equal(result.ok, true, result.report.join("\n"));
      assert.doesNotMatch(result.report.join("\n"), /version steps/);
      assert.equal(seedCells(readSeed(outDir).text)["1415:3:47"].c, 12, "its game-version cell counts");
    },
  },
  {
    name: "a cell's extra fields stay out of the contributions; __proto__ is a plain field, never the prototype",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-fields-"));
      const file = path.join(root, "author.lua");
      const extra = { ...cell(2, 0, { 6291: [2, 2] }), junk: 5, ["__proto__"]: { x: 1 } };
      const inherited = { c: 1, i: {}, ["__proto__"]: { m: 2, t: 9 } }; // m and t only by inheritance
      const records = { caaaaaa2: record("caaaaaa2", 0, 1, { "1.60.1": { "1415:3:47": extra, "1415:3:48": inherited } }) };
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const first = readSeed(outDir);
      const cells = first.store.contributions["caaaaaa2@0"].builds["1.60.1"];
      assert.deepEqual(Object.keys(cells["1415:3:47"]).sort(), ["c", "i", "m", "t"], "only the client's fields");
      assert.equal(cells["1415:3:48"], undefined, "a cell without its own m and t is skipped");
      harvest({ files: [], outDir, now: NOW });
      const second = readSeed(outDir);
      assert.ok(!second.text.includes("NaN"), "no NaN on the next run");
      assert.deepEqual(seedCells(second.text)["1415:3:47"], seedCells(first.text)["1415:3:47"], "the same cell");
      assert.deepEqual(seedProblems(luaparse.parse(second.text, { luaVersion: "5.1" })), [], "npm run check is happy");
    },
  },
  {
    name: "--block takes a following saved file as a file, whatever its name, and anything else as the note",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-args-"));
      const saved = path.join(root, "friend.txt");
      fs.writeFileSync(saved, savedFile({}));
      let args = parseArgs(["--block", "abcdefgh", saved]);
      assert.deepEqual(args.block, [{ id: "abcdefgh", note: "" }], "no note");
      assert.deepEqual(args.files, [path.resolve(saved)], "the file is harvested");
      args = parseArgs(["--block", "abcdefgh", "Friend.LUA"]);
      assert.deepEqual(args.files, [path.resolve("Friend.LUA")], "a .LUA name is a file too");
      args = parseArgs(["--block", "abcdefgh", "made-up catches", saved]);
      assert.deepEqual(args.block, [{ id: "abcdefgh", note: "made-up catches" }], "the note");
      assert.deepEqual(args.files, [path.resolve(saved)], "and the file after it");
      args = parseArgs(["--block", "abcdefgh", root]);
      assert.deepEqual(args.block, [{ id: "abcdefgh", note: root }], "a folder of that name is a note");
      assert.deepEqual(args.files, [], "not a saved file");
      assert.equal(parseArgs(["--synthetic", "x"]).error, "error: --synthetic needs a number of places");
    },
  },
  {
    name: "--block leaves an ID out of the sums and of absorbed, and the seed names it; --unblock takes it back",
    fn() {
      const env = setup();
      run(env);
      const blocked = harvest({ addonsDir: env.addonsDir, files: [env.friend, env.broken], outDir: env.outDir,
        now: NOW, block: [{ id: F, note: "made up" }] });
      assert.match(blocked.report.join("\n"), /Blocked: ffffffff \(made up\)/);
      const { text, store } = readSeed(env.outDir);
      assert.equal(store.blocked[F], "made up", "kept in seed/contributions.json with the note");
      const seed = parseSeed(text);
      assert.equal(seed.blocked[F], true, "the seed names it");
      assert.equal(seed.absorbed[F], undefined, "not absorbed");
      assert.equal(seedCells(text)["1415:3:47"].c, 10 + 5, "its 2 catches are in no sum");
      harvest({ addonsDir: env.addonsDir, files: [env.friend, env.broken], outDir: env.outDir, now: NOW,
        unblock: [F] });
      assert.equal(parseSeed(readSeed(env.outDir).text).blocked[F], undefined, "back");
      assert.equal(seedCells(readSeed(env.outDir).text)["1415:3:47"].c, 10 + 5 + 2, "counted again");
      const bad = harvest({ addonsDir: env.addonsDir, outDir: env.outDir, now: NOW, block: [{ id: "nope" }] });
      assert.equal(bad.ok, false, "a bad ID is an error");
      const seedText = readSeed(env.outDir).text.replace("blocked = {},", 'blocked = { ["nope"] = true },');
      assert.ok(seedProblems(luaparse.parse(seedText, { luaVersion: "5.1" })).some((p) => p.includes("blocked[")));
    },
  },
  {
    name: "the outlier report points at fast casting, odd item shares, lone items and odd pieces, not at honest data",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-outliers-"));
      const file = path.join(root, "author.lua");
      const records = {};
      const keys = ["1415:3:41", "1415:3:42", "1415:3:43"];
      // Four honest players: 40 catches of FISH at each of three cells, 10 s per cast.
      for (const id of ["caaaaaa3", "daaaaaa3", "eaaaaaa3", "faaaaaa3"]) {
        records[id] = record(id, 0, 10, { "1.60.1": Object.fromEntries(keys.map((key) =>
          [key, cell(40, 0, { 6291: [40, 40] })])) });
      }
      // One that casts every second, catches only a rare item there, and brings an item nobody else has.
      const odd = record("gaaaaaa3", 0, 3, { "1.60.1": Object.fromEntries(keys.map((key) =>
        [key, { c: 60, m: 0, t: 60, i: { 6303: [60, 60], 99999: [1, 1] } }])) });
      records.gaaaaaa3 = odd;
      // One with five times the pieces per catch of FISH.
      records.haaaaaa3 = record("haaaaaa3", 0, 10, { "1.60.1": { "1415:3:41": cell(30, 0, { 6291: [30, 150] }) } });
      fs.writeFileSync(file, savedFile(records));
      const report = harvest({ files: [file], outDir: path.join(root, "out"), now: NOW }).report.join("\n");
      const oddLine = report.split("\n").find((line) => line.startsWith("  outlier   gaaaaaa3@0: ")) || "";
      assert.match(oddLine, /casts every 1\.0 s on average/);
      assert.match(oddLine, /item shares unlike the others' at 3 cells/);
      assert.match(oddLine, /items nobody else reports: 6303, 99999/);
      assert.match(report, /outlier {3}haaaaaa3@0: pieces per catch 3 times the others'/);
      assert.doesNotMatch(report, /outlier {3}caaaaaa3/, "an honest player");
      assert.match(report, /block one with: npm run harvest -- --block <id> "why"/);
    },
  },
  {
    name: "the outlier report reads the Luremaster part: lone items, pieces per extra fish, extras per catch",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-outliers-talent-"));
      const file = path.join(root, "author.lua");
      const records = {};
      const keys = ["1415:3:51", "1415:3:52", "1415:3:53"];
      // Four honest players: 40 catches of FISH at each cell, 20 extra fish of one piece each at rank 2.
      for (const id of ["caaaaaa4", "daaaaaa4", "eaaaaaa4", "faaaaaa4"]) {
        records[id] = record(id, 0, 30, { "1.60.1": { ...Object.fromEntries(keys.map((key) =>
          [key, cell(40, 0, { 6291: [40, 40] }, { l: { 2: { c: 40, i: { 6291: [20, 20] } } } })])),
        // and at rank 1 of another cell 75 catches that could have had an extra, none came (review of spec 031)
        "1415:3:54": cell(75, 0, { 6291: [75, 75] }, { l: { 1: { c: 75, i: {} } } }),
        // and at a third cell without the talent: none of these catches could bring an extra
        "1415:3:56": cell(40, 0, { 6291: [40, 40] }) } });
      }
      // One cell each, so the odd players are compared with the honest ones only.
      records.gaaaaaa4 = record("gaaaaaa4", 0, 10, { "1.60.1": { "1415:3:51": cell(40, 0, { 6291: [40, 40] },
        { l: { 2: { c: 40, i: { 6291: [20, 20], 99998: [1, 1] } } } }) } }); // an extra nobody else reports
      records.haaaaaa4 = record("haaaaaa4", 0, 10, { "1.60.1": { "1415:3:52": cell(40, 0, { 6291: [40, 40] },
        { l: { 2: { c: 40, i: { 6291: [20, 100] } } } }) } }); // 5 pieces per extra fish, the others 1
      records.iaaaaaa4 = record("iaaaaaa4", 0, 10, { "1.60.1": { "1415:3:53": cell(40, 0, { 6291: [40, 40] },
        { l: { 2: { c: 40, i: { 6291: [40, 60] } } } }) } }); // 1.5 extra pieces per catch, the others 0.5
      // Few could-proc catches of the others and, by chance, no extra: not enough to call a record odd.
      for (const id of ["kaaaaaa4", "laaaaaa4"]) {
        records[id] = record(id, 0, 10, { "1.60.1": { "1415:3:55": cell(20, 0, { 6291: [20, 20] },
          { l: { 1: { c: 10, i: {} } } }) } });
      }
      records.maaaaaa4 = record("maaaaaa4", 0, 10, { "1.60.1": { "1415:3:55": cell(20, 0, { 6291: [20, 20] },
        { l: { 1: { c: 20, i: { 6291: [4, 4] } } } }) } });
      records.naaaaaa4 = record("naaaaaa4", 0, 10, { "1.60.1": { "1415:3:56": cell(40, 0, { 6291: [40, 40] },
        { l: { 2: { c: 40, i: { 99996: [1, 1] } } } }) } }); // an extra where nobody else could get one
      records.jaaaaaa4 = record("jaaaaaa4", 0, 10, { "1.60.1": { "1415:3:54": cell(40, 0, { 6291: [40, 40] },
        { l: { 1: { c: 40, i: { 6291: [40, 60] } } } }) } }); // extras where 300 catches of the others had none
      fs.writeFileSync(file, savedFile(records));
      const report = harvest({ files: [file], outDir: path.join(root, "out"), now: NOW }).report.join("\n");
      const line = (id) => report.split("\n").find((text) => text.startsWith(`  outlier   ${id}@0: `)) || "";
      assert.match(line("gaaaaaa4"), /items nobody else reports: 99998/, "an item only in the Luremaster part");
      assert.match(line("haaaaaa4"), /pieces per Luremaster extra fish 3 times the others'/, "pieces per extra fish");
      assert.doesNotMatch(line("haaaaaa4"), /(: |; )pieces per catch/, "its catches are honest: a reason of its own");
      assert.match(line("iaaaaaa4"), /extra pieces per catch 3 times the others'/, "extras per catch of the rank");
      assert.doesNotMatch(line("iaaaaaa4"), /Luremaster extra fish/, "its pieces per extra fish are honest");
      assert.match(line("jaaaaaa4"), /extra pieces per catch 3 times the others'/, "extras where the others have none");
      assert.equal(line("maaaaaa4"), "", "a few extras where the others have too few catches to tell");
      assert.equal(line("naaaaaa4"), "", "an extra beside players without the talent is not lone");
      for (const id of ["caaaaaa4", "daaaaaa4", "eaaaaaa4", "faaaaaa4"]) {
        assert.equal(line(id), "", `an honest player: ${id}`);
      }
    },
  },
  {
    name: "an item the seed holds only as a Luremaster extra is new once and never lone again (spec 031 review)",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-talent-old-"));
      const file = path.join(root, "author.lua");
      const outDir = path.join(root, "out");
      const records = {};
      for (const id of ["caaaaaa5", "daaaaaa5", "eaaaaaa5"]) {
        records[id] = oneCell(id, 0, 10, "1415:3:61", cell(40, 0, { 6291: [40, 40] }));
      }
      records.gaaaaaa5 = oneCell("gaaaaaa5", 0, 10, "1415:3:61", cell(40, 0, { 6291: [40, 40] },
        { l: { 2: { c: 40, i: { 99997: [1, 1] } } } })); // an item only as an extra
      fs.writeFileSync(file, savedFile(records));
      const first = harvest({ files: [file], outDir, now: NOW }).report.join("\n");
      assert.match(first, /New items: 2 /, "the extra-only item is new in the first seed");
      const second = harvest({ files: [file], outDir, now: NOW }).report.join("\n");
      assert.match(second, /New items: 0 /, "and known after it");
      assert.doesNotMatch(second, /items nobody else reports: 99997/, "an item of the seed is not lone");
    },
  },

  {
    name: "subzone counts are checked, summed per area, kept to the 8 largest, written sorted and checked (part 4)",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-areas-"));
      const file = path.join(root, "author.lua");
      const areas = (a) => ({ px: 1000, py: 1000, a });
      fs.writeFileSync(file, savedFile({
        [A]: oneCell(A, 0, 5, "1415:3:47", cell(10, 0, { 6291: [10, 10] },
          areas({ 1519: 5, 10: 2, 11: 1, 12: 1, 13: 1 }))),
        [`${B}@0`]: record(B, 0, 5, { "1.60.1": {
          "1415:3:47": cell(10, 0, { 6291: [10, 10] }, areas({ 1519: 3, 14: 3, 15: 2, 16: 1, 17: 1 })),
          "1415:3:48": cell(2, 0, { 6291: [2, 2] }, areas({ 1519: 9 })), // more casts in areas than in the cell
        } }),
      }));
      const outDir = path.join(root, "out");
      const result = harvest({ files: [file], outDir, now: NOW });
      assert.equal(result.ok, true, result.report.join("\n"));
      assert.match(result.report.join("\n"), /skipped {3}bbbbbbbb cell 1415:3:48: more casts in areas than in the cell/);
      const { text, store } = readSeed(outDir);
      assert.deepEqual(store.contributions[`${A}@0`].builds["1.60.1"]["1415:3:47"].a,
        { 10: 2, 11: 1, 12: 1, 13: 1, 1519: 5 }, "kept in the contribution");
      const c = seedCells(text)["1415:3:47"];
      // Nine areas in the sum: 1519 8, 14 3, 10 2, 15 2, then 11, 12, 13, 16, 17 with 1 each: the lowest IDs stay.
      assert.deepEqual(c.a, { 10: 2, 11: 1, 12: 1, 13: 1, 14: 3, 15: 2, 16: 1, 1519: 8 }, "the 8 largest");
      assert.match(text, /^ {6}a = \{ \[10\] = 2, \[11\] = 1, \[12\] = 1, \[13\] = 1, \[14\] = 3, \[15\] = 2, \[16\] = 1, \[1519\] = 8 \},$/m,
        "sorted by ID");
      assert.deepEqual(seedProblems(luaparse.parse(text, { luaVersion: "5.1" })), [], "npm run check is happy");
      const bad = text.replace("[1519] = 8 },", "[1519] = 80 },");
      assert.ok(seedProblems(luaparse.parse(bad, { luaVersion: "5.1" }))
        .some((problem) => problem.includes("more casts in areas")), "a bad seed cell is a problem");
    },
  },
  {
    name: "a weighted contributor's subzone counts are scaled by its cast factor, within the cell's casts",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-areas-weights-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa4", "daaaaaa4", "eaaaaaa4", "faaaaaa4"]) {
        records[id] = oneCell(id, 0, 1, "1415:3:47", cell(10, 0, { 6291: [10, 10] }, { px: 100, py: 100,
          a: { 40: 10 } }));
      }
      records.gaaaaaa4 = oneCell("gaaaaaa4", 0, 50, "1415:3:47", cell(900, 0, { 6303: [900, 900] },
        { px: 9000, py: 9000, a: { 30: 899, 31: 1 } }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = seedCells(readSeed(outDir).text)["1415:3:47"];
      assert.equal(c.a["40"], 40, "the four others in full");
      assert.equal(c.a["30"], 10, "899 casts scaled like the 900 casts: 10");
      assert.equal(c.a["31"], undefined, "one cast scaled to nothing");
      const total = Object.values(c.a).reduce((sum, n) => sum + n, 0);
      assert.ok(total <= c.c + c.m, "within the cell's casts");
    },
  },
  {
    name: "camp bonus parts: kept by the cleaned cell; a part above the totals or under a bad key skips its cell",
    fn() {
      const env = setup();
      const P = "pppppppp";
      const part = (c, m, items = {}) => ({ c, m, i: items });
      fs.writeFileSync(env.friend, savedFile({
        [P]: record(P, 0, 2, { "1.60.1": {
          "1415:3:47": cell(10, 4, { 6291: [8, 8], 6643: [2, 2] },
            { q: { 1: part(3, 1, { 6643: [2, 2], 6291: [1, 1] }) } }),
          "1415:3:11": cell(3, 0, { 6291: [3, 3] }, { q: { 1: part(4, 0) } }),
          "1415:3:12": cell(3, 0, { 6291: [3, 3] }, { q: { 0: part(1, 0) } }),
          "1415:3:13": cell(3, 0, { 6291: [3, 3] }, { q: { "01": part(1, 0) } }),
          "1415:3:14": cell(3, 0, { 6291: [3, 3] }, { q: { x: part(1, 0) } }),
          "1415:3:15": cell(3, 0, { 6291: [3, 3] }, { q: { 1: part(1, 0, { 6291: [2, 2] }) } }),
        } }),
      }));
      const report = run(env).report.join("\n");
      for (const key of ["11", "12", "13", "14", "15"]) {
        assert.match(report, new RegExp(`skipped {3}pppppppp cell 1415:3:${key}`), `cell ${key} skipped`);
      }
      const stored = readSeed(env.outDir).store.contributions[`${P}@0`].builds["1.60.1"];
      assert.deepEqual(stored["1415:3:47"].q, { 1: { c: 3, m: 1, i: { 6291: { 1: 1, 2: 1 }, 6643: { 1: 2, 2: 2 } } } },
        "the part kept");
      assert.equal(stored["1415:3:11"], undefined, "a part above the totals");
    },
  },
  {
    name: "camp bonus parts of one mask are summed per place, with their own players",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-bonus-sum-"));
      const file = path.join(root, "author.lua");
      const records = {
        caaaaaa2: oneCell("caaaaaa2", 0, 1, "1415:3:47", cell(5, 1, { 6291: [5, 5] },
          { q: { 1: { c: 2, m: 1, i: { 6291: [2, 2] } } } })),
        daaaaaa2: oneCell("daaaaaa2", 0, 1, "1415:3:47", cell(4, 0, { 6291: [3, 3], 6643: [1, 1] },
          { q: { 1: { c: 1, m: 0, i: { 6643: [1, 1] } }, 3: { c: 1, m: 0, i: { 6291: [1, 1] } } } })),
        eaaaaaa2: oneCell("eaaaaaa2", 0, 1, "1415:3:47", cell(6, 0, { 6291: [6, 6] })),
      };
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const text = readSeed(outDir).text;
      const c = parseSeed(text).cells["1415:3:47"];
      assert.equal(c.c, 15, "the totals");
      assert.equal(c.k, 3, "three players");
      assert.equal(c.q["1"].c, 3, "the Rack's catches summed");
      assert.equal(c.q["1"].m, 1, "its misses");
      assert.equal(c.q["1"].k, 2, "two players under the Rack");
      assert.deepEqual(c.q["1"].i, { 6291: { 1: 2, 2: 2 }, 6643: { 1: 1, 2: 1 } }, "its items");
      assert.equal(c.q["1"].r, undefined, "nothing weighted: no raw catches");
      assert.equal(c.q["1"].x, undefined, "nor catches weighted by casts");
      assert.equal(c.q["3"].k, 1, "one player under both");
      assert.match(text, /q = \{\n {8}\["1"\] = \{ c = 3, m = 1, k = 2, i = \{/, "written with string keys");
      checkCell(c, "1415:3:47");
    },
  },
  {
    name: "a weighted contributor's bonus parts and the rest are scaled apart; p beside q is kept (spec 040)",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-bonus-scale-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2"]) {
        records[id] = oneCell(id, 0, 3, "1415:3:47", cell(10, 10, { 6291: [10, 10] }));
      }
      // One of the four with a pool part (from before spec 011): beside the big one's q it is kept, without misses.
      records.caaaaaa2.builds["1.60.1"]["1415:3:47"].p = { c: 2, i: { 6291: [2, 2] } };
      // 27 catches and 6 misses: capped by catches at 10 (10 / 27), by casts at 20 (20 / 33); a pool part beside q.
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 3, "1415:3:47", cell(27, 6, { 6291: [20, 22], 6643: [5, 5],
        6303: [2, 2] }, {
        p: { c: 2, i: { 6303: [2, 2] } },
        q: { 1: { c: 9, m: 3, i: { 6643: [5, 5], 6291: [4, 4] } }, 3: { c: 7, m: 2, i: { 6291: [7, 9] } } },
      }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const text = readSeed(outDir).text;
      const c = parseSeed(text).cells["1415:3:47"];
      const f = 10 / 27;
      const mf = 20 / 33;
      checkCell(c, "1415:3:47");
      assert.ok(c.p, "the pool part beside the bonus parts");
      assert.equal(c.p.m, undefined, "older builds' parts know no misses");
      assert.equal(c.p.c, 2 + Math.round(2 * f), "the small one's whole, the big one's scaled");
      assert.equal(c.q["1"].c, Math.round(9 * f), "part 1 catches");
      assert.equal(c.q["3"].c, Math.round(7 * f), "part 3 catches");
      assert.equal(c.c, 40 + Math.round(9 * f) + Math.round(7 * f) + Math.round(11 * f), "the parts plus the rest");
      assert.equal(c.q["1"].m, Math.round(3 * mf), "part 1 misses by the cast factor");
      assert.equal(c.q["3"].m, Math.round(2 * mf), "part 3 misses by the cast factor");
      const inParts = (c.q["1"].i["6643"] ? c.q["1"].i["6643"]["1"] : 0)
        + (c.q["3"].i["6643"] ? c.q["3"].i["6643"]["1"] : 0);
      assert.equal(c.i["6643"]["1"], inParts, "the Bloated fish's catches all in parts");
      assert.equal(c.q["1"].k, 1, "one player under the Rack");
      assert.equal(c.q["1"].r, 9, "its raw catches");
      assert.equal(c.q["1"].x, Math.round(9 * mf), "its catches weighted by casts");
      assert.match(text, /q = \{/, "written");
    },
  },
  {
    name: "the Luremaster part: kept by the cleaned cell; a bad l skips its cell (spec 028)",
    fn() {
      const env = setup();
      const P = "pppppppp";
      fs.writeFileSync(env.friend, savedFile({
        [P]: record(P, 0, 2, { "1.60.1": {
          "1415:3:47": cell(10, 4, { 6291: [10, 10] }, { l: { 1: { c: 8, i: { 8365: [2, 2], 6291: [0, 1] } } } }),
          "1415:3:21": cell(3, 0, { 6291: [3, 3] }, { l: { 3: { c: 1, i: {} } } }),
          "1415:3:22": cell(3, 0, { 6291: [3, 3] }, { l: { 1: { c: 4, i: {} } } }),
          "1415:3:23": cell(3, 0, { 6291: [3, 3] }, { l: { 1: { c: 2, i: { 8365: [3, 3] } } } }),
          "1415:3:24": cell(3, 0, { 6291: [3, 3] }, { l: { 1: { c: 2, i: { 8365: [0, 0] } } } }),
          "1415:3:25": cell(3, 0, { 6291: [3, 3] }, { l: { 1: { c: 1, i: { 8365: [1, 21] } } } }),
          "1415:3:26": cell(3, 0, { 6291: [3, 3] }, { l: { 1: { i: {} } } }),
        } }),
      }));
      const report = run(env).report.join("\n");
      for (const key of ["21", "22", "23", "24", "25", "26"]) {
        assert.match(report, new RegExp(`skipped {3}pppppppp cell 1415:3:${key}`), `cell ${key} skipped`);
      }
      const stored = readSeed(env.outDir).store.contributions[`${P}@0`].builds["1.60.1"];
      assert.deepEqual(stored["1415:3:47"].l, { 1: { c: 8, i: { 6291: { 1: 0, 2: 1 }, 8365: { 1: 2, 2: 2 } } } },
        "the part kept");
    },
  },
  {
    name: "the Luremaster part is summed per rank and written after q, and the seed passes the client's check",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-talent-sum-"));
      const file = path.join(root, "author.lua");
      const records = {
        caaaaaa2: oneCell("caaaaaa2", 0, 1, "1415:3:47", cell(5, 1, { 6291: [5, 5] },
          { q: { 2: { c: 2, m: 1, i: { 6291: [2, 2] } } }, l: { 1: { c: 5, i: { 8365: [1, 1] } } } })),
        daaaaaa2: oneCell("daaaaaa2", 0, 1, "1415:3:47", cell(4, 0, { 6291: [4, 4] },
          { l: { 1: { c: 4, i: { 8365: [1, 1], 6291: [0, 1] } }, 2: { c: 0, i: {} } } })),
        eaaaaaa2: oneCell("eaaaaaa2", 0, 1, "1415:3:47", cell(6, 0, { 6291: [6, 6] },
          { l: { 2: { c: 6, i: { 8365: [3, 3] } } } })),
        faaaaaa2: oneCell("faaaaaa2", 0, 1, "1416:2:x", cell(3, 0, { 6358: [3, 3] },
          { l: { 1: { c: 3, i: { 6358: [0, 2] } } } })),
      };
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const text = readSeed(outDir).text;
      const c = parseSeed(text).cells["1415:3:47"];
      assert.equal(c.c, 15, "the totals");
      assert.equal(c.l["1"].c, 9, "rank 1 catches summed");
      assert.deepEqual(c.l["1"].i, { 8365: { 1: 2, 2: 2 }, 6291: { 1: 0, 2: 1 } }, "rank 1 items");
      assert.equal(c.l["2"].c, 6, "rank 2");
      assert.deepEqual(c.l["2"].i, { 8365: { 1: 3, 2: 3 } }, "rank 2 items");
      assert.equal(c.q["2"].c, 2, "the camp part beside it");
      assert.match(text, /l = \{\n {8}\["1"\] = \{ c = 9, i = \{/, "written with string keys");
      checkCell(c, "1415:3:47");
      const other = parseSeed(text).cells["1416:2:x"];
      assert.deepEqual(other.l["1"].i, { 6358: { 1: 0, 2: 2 } }, "a merge only");
      checkCell(other, "1416:2:x");
    },
  },
  {
    name: "a weighted contributor's Luremaster part is scaled with its cell",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-talent-scale-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2"]) {
        records[id] = oneCell(id, 0, 3, "1415:3:47", cell(10, 10, { 6291: [10, 10] }));
      }
      // 27 catches: capped at 10 (10 / 27).
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 3, "1415:3:47", cell(27, 6, { 6291: [27, 27] },
        { l: { 1: { c: 27, i: { 8365: [7, 8], 6291: [0, 3] } } } }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = parseSeed(readSeed(outDir).text).cells["1415:3:47"];
      const f = 10 / 27;
      checkCell(c, "1415:3:47");
      assert.equal(c.l["1"].c, Math.round(27 * f), "catches scaled");
      assert.equal(c.l["1"].i["8365"]["1"], Math.round(7 * f), "extra catches scaled");
      assert.equal(c.l["1"].i["8365"]["2"], Math.round(8 * f), "pieces scaled");
      assert.equal(c.l["1"].i["6291"]["2"], Math.round(3 * f), "a merge's pieces scaled");
    },
  },
  {
    name: "a scaled contributor's two ranks together keep within its catches after rounding",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-talent-ranks-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2"]) {
        records[id] = oneCell(id, 0, 3, "1415:3:47", cell(10, 10, { 6291: [10, 10] }, { l: { 1: { c: 10, i: {} } } }));
      }
      // 20 catches capped at 10 (a factor of 0.5): 5 and 15 rank catches round to 3 and 8, one above its 10.
      records.gaaaaaa2 = oneCell("gaaaaaa2", 0, 3, "1415:3:47", cell(20, 6, { 6291: [20, 20] },
        { l: { 1: { c: 5, i: {} }, 2: { c: 15, i: {} } } }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const c = parseSeed(readSeed(outDir).text).cells["1415:3:47"];
      assert.equal(c.c, 50, "40 and the capped 10");
      assert.equal(c.l["1"].c + c.l["2"].c, 50, "the ranks hold every catch, not 51");
      checkCell(c, "1415:3:47");
    },
  },
  {
    name: "a 500-place record with two subzones per place encodes under 28 KB (V18)",
    fn() {
      const cells = {};
      for (let i = 0; i < 500; i += 1) {
        const key = `${1400 + (i % 50)}:${i % 5}:${String(Math.floor(i / 5) % 100).padStart(2, "0")}`;
        cells[key] = { c: 300 + i, m: 40, t: 4000 + i, px: 150000 + i * 7, py: 120000 + i * 11,
          i: { 6291: [200, 210], 6303: [80, 80], 6358: [20 + (i % 7), 25] }, a: { [1500 + i]: 250, [2000 + i]: 90 } };
      }
      const size = encodedSize({ id: A, epoch: 3, seq: 4000, proof: "abcdefghijklmnop", builds: { "1.60.1": cells } });
      assert.ok(size < 28 * 1024, `${size} bytes`);
    },
  },
  // The casts cut short (specs/032-honest-misses FR-012, FR-013, research R5, R7).
  {
    name: "checkCell refuses a cut count that does not fit, as the client does",
    fn() {
      // Items as the harvest reads them from Lua: { 1: catches, 2: pieces }.
      const part = (c, m, u) => ({ c, m, ...(u === undefined ? {} : { u }), i: c > 0 ? { 6291: { 1: c, 2: c } } : {} });
      const base = (u, q) => cell(10, 6, { 6291: { 1: 10, 2: 10 } },
        { ...(u === undefined ? {} : { u }), ...(q ? { q } : {}) });
      checkCell(base(), "1415:3:47");
      checkCell(base(6), "1415:3:47");
      checkCell(base(3, { 1: part(2, 4, 2) }), "1415:3:47");
      const cases = [
        [base(-1), "the cut casts do not fit the misses"],
        [base(1.5), "the cut casts do not fit the misses"],
        [base(7), "the cut casts do not fit the misses"],
        [base(3, { 1: part(2, 4, 5) }), "bonus part 1: the cut casts do not fit"],
        [base(1, { 1: part(2, 4, 2) }), "the bonus parts' cut casts do not fit the totals"],
        [base(5, { 1: part(2, 4, 1) }), "no bonus: the cut casts do not fit"],
      ];
      for (const [value, reason] of cases) {
        assert.throws(() => checkCell(value, "1415:3:47"), new RegExp(`cell 1415:3:47: ${reason}$`), reason);
      }
    },
  },
  {
    name: "the cut counts are summed into the seed, scaled with the misses and never above them",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-cut-"));
      const file = path.join(root, "author.lua");
      const records = {};
      for (const id of ["caaaaaa2", "daaaaaa2", "eaaaaaa2", "faaaaaa2", "gaaaaaa2"]) {
        records[id] = oneCell(id, 0, 10, "1415:3:47", cell(100, 20, { 6291: [100, 100] }, { u: 5 }));
      }
      // Many misses, nearly all cut, with a camp part: its casts are capped, so its m and u are scaled down.
      records.haaaaaa2 = oneCell("haaaaaa2", 0, 200, "1415:3:47", cell(1, 3000, { 6291: [1, 1] }, {
        u: 2999, q: { 1: { c: 1, m: 1000, u: 999, i: { 6291: [1, 1] } } } }));
      // A cell without cut casts elsewhere keeps the keys of 1.8.0.
      records.iaaaaaa2 = oneCell("iaaaaaa2", 0, 1, "1416:2:x", cell(3, 1, { 6358: [3, 3] }));
      const outDir = path.join(root, "out");
      fs.writeFileSync(file, savedFile(records));
      harvest({ files: [file], outDir, now: NOW });
      const seed = readSeed(outDir);
      const c = seedCells(seed.text)["1415:3:47"];
      assert.ok(c.u > 25 && c.u <= c.m, `u summed and scaled within m: ${c.u} of ${c.m}`);
      assert.ok(c.q["1"].u > 0 && c.q["1"].u <= c.q["1"].m, `the part's u within its m: ${c.q["1"].u}`);
      assert.ok(c.u - c.q["1"].u <= c.m - c.q["1"].m, "the rest's u within the rest's misses");
      checkCell(parseSeed(seed.text).cells["1415:3:47"], "1415:3:47");
      assert.equal(parseSeed(seed.text).cells["1416:2:x"].u, undefined, "no u where none was cut");
      assert.match(seed.text, /\["1415:3:47"\] = \{ c = \d+, m = \d+, u = \d+, t = /, "u written after m");
      assert.match(seed.text, /\["1"\] = \{ c = \d+, m = \d+, u = \d+, /, "and in the part's head");
      assert.doesNotMatch(seed.text, /\["1416:2:x"\] = \{[^\n]*u = /, "not in a cell without cut casts");
      const stored = seed.store.contributions["iaaaaaa2@0"].builds["1.60.1"]["1416:2:x"];
      assert.deepEqual(Object.keys(stored).sort(), ["c", "i", "m", "t"], "the 1.8.0 keys only");
      assert.equal(seed.store.contributions["caaaaaa2@0"].builds["1.60.1"]["1415:3:47"].u, 5, "u kept when stored");
    },
  },
  // The contest map (specs/025-fishing-extravaganza research R17, data-model "In the seed").
  {
    name: "contestPoint: a cell at least half Tastyfish at its own point; the square row * 50 + col",
    fn() {
      // Items as the harvest reads them from Lua: { 1: catches, 2: pieces }.
      const at = (c, m, tasty, px, py) => ({ c, m, t: 0, i: { 19807: { 1: tasty, 2: tasty }, 6291: { 1: c - tasty,
        2: c - tasty } }, ...(px === undefined ? {} : { px, py }) });
      // n = 20: x = 6000 / 20 / 1000 = 0.3 (col 15), y = 15000 / 20 / 1000 = 0.75 (row 37)
      assert.deepEqual(contestPoint(at(10, 10, 5, 6000, 15000)), { index: 37 * 50 + 15, tasty: 5 }, "half counts");
      assert.equal(contestPoint(at(10, 10, 4, 6000, 15000)), null, "under half");
      assert.equal(contestPoint(at(10, 10, 10)), null, "no point");
      assert.equal(contestPoint(at(10, 0, 0, 3000, 3000)), null, "no Tastyfish");
      assert.equal(contestPoint(at(1, 0, 1, 1000, 1000)).index, 49 * 50 + 49, "x = y = 1 in the last square");
    },
  },
  {
    name: "contestSquares: weighted from 5 players, one decimal, the players; blocked and reset left out",
    fn() {
      const point = (tasty) => ({ c: tasty, m: 0, t: tasty * 10, px: tasty * 300, py: tasty * 750,
        i: { 19807: { 1: tasty, 2: tasty } } }); // x 0.3, y 0.75
      const square = 37 * 50 + 15;
      const store = { contributions: {}, blocked: {}, disputed: {}, resets: {} };
      const add = (id, tasty, key = "1434:3:37", build = "1.60.1") => {
        store.contributions[`${id}@0`] = { id, epoch: 0, seq: 1, builds: { [build]: { [key]: point(tasty) } } };
      };
      add("aaaaaaa2", 1000);
      for (const id of ["baaaaaa2", "caaaaaa2", "daaaaaa2", "eaaaaaa2"]) {
        add(id, 10);
      }
      add("faaaaaa2", 7, "1415:3:37"); // another map
      const contest = contestSquares(store);
      assert.equal(contest.map, 1434);
      assert.equal(contest.grid, 50);
      assert.deepEqual(Object.keys(contest.squares), [String(square)], "one square, nothing of map 1415");
      const s = contest.squares[square];
      assert.equal(s.p, 5, "five players");
      assert.ok(s.t <= 40 + 40 / 4 + 0.1 && s.t > 40, `the long session capped at a fifth: ${s.t}`);
      assert.equal(s.t, Math.round(s.t * 10) / 10, "one decimal");
      assert.ok(!JSON.stringify(contest).includes("aaaaaaa2"), "no IDs");
      store.blocked.aaaaaaa2 = "";
      assert.equal(contestSquares(store).squares[square].p, 4, "a blocked contribution left out");
      store.resets["1434"] = "1.60.2";
      assert.deepEqual(contestSquares(store).squares, {}, "data before the reset left out");
    },
  },
  {
    name: "the seed holds the contest table; npm run check reads it and refuses a bad one",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-contest-"));
      const file = path.join(root, "author.lua");
      fs.writeFileSync(file, savedFile({ gaaaaaa2: oneCell("gaaaaaa2", 0, 3, "1434:3:37",
        cell(8, 2, { 19807: [6, 6], 6291: [2, 2] }, { px: 3000, py: 7500 })) }));
      const outDir = path.join(root, "out");
      harvest({ files: [file], outDir, now: NOW });
      const { text } = readSeed(outDir);
      assert.match(text, /\n {2}contest = \{\n {4}map = 1434,\n {4}grid = 50,\n {4}squares = \{\n {6}\[1865\] = \{ t = 6, p = 1 \},\n/);
      assert.deepEqual(parseSeed(text).contest.squares[1865], { t: 6, p: 1 });
      assert.deepEqual(seedProblems(luaparse.parse(text, { luaVersion: "5.1" })), [], "npm run check is happy");
      const seedWith = (contest) => "local _, ns = ...\nns.SeedData = { epoch = 1, built = \"\", build = \"\", "
        + `absorbed = {}, resets = {}, cells = {}${contest === undefined ? "" : `, contest = ${contest}`} }\n`;
      const problems = (contest) => seedProblems(luaparse.parse(seedWith(contest), { luaVersion: "5.1" }));
      assert.deepEqual(problems(undefined), [], "an older seed without it");
      assert.deepEqual(problems("{ map = 1434, grid = 50, squares = {} }"), [], "no squares");
      assert.equal(problems("{ map = 1434, squares = {} }").length, 1, "grid missing");
      assert.equal(problems("{ map = 1434, grid = 50, squares = { [2500] = { t = 1, p = 1 } } }").length, 1,
        "index out of range");
      assert.equal(problems("{ map = 1434, grid = 50, squares = { [3] = { t = 0, p = 1 } } }").length, 1, "t <= 0");
      assert.equal(problems("{ map = 1434, grid = 50, squares = { [3] = { t = 2, p = 0 } } }").length, 1, "p < 1");
    },
  },
  {
    name: "checkKnowledge keeps a valid k, drops unknown object IDs in its copy and rejects a broken one",
    fn() {
      const k = { n: { 1: { l: "deDE", t: "Lachsschwarm", i: { 1: 180656, 2: 999999 }, v: 2 } },
        s: { 1: { m: 1421, x: 5000, y: 5000, i: { 1: 999998 }, v: 3 } } };
      assert.deepEqual(checkKnowledge(k), { n: [{ l: "deDE", t: "Lachsschwarm", i: [180656], v: 2 }], s: [] });
      assert.equal(k.n[1].i[2], 999999, "the input is not changed");
      assert.equal(checkKnowledge(undefined), undefined);
      assert.equal(checkKnowledge({ n: [], s: [{ m: 1, x: 1, y: 1, i: [999998], v: 1 }] }), undefined, "nothing left");
      const broken = [
        { n: [{ l: 1, t: "a", i: [180656], v: 1 }] },
        { n: [{ l: "enUS", t: 2, i: [180656], v: 1 }] },
        { n: [{ l: "enUS", t: "a", i: [], v: 1 }] },
        { n: [{ l: "enUS", t: "a", i: [1.5], v: 1 }] },
        { n: [{ l: "enUS", t: "a", i: [180656], v: 0 }] },
        { s: [{ m: 0, x: 1, y: 1, i: [180656], v: 1 }] },
        { s: [{ m: 1, x: 10001, y: 1, i: [180656], v: 1 }] },
        { s: { 2: { m: 1, x: 1, y: 1, i: [180656], v: 1 } } },
        "k",
      ];
      for (const value of broken) {
        assert.throws(() => checkKnowledge(value), undefined, JSON.stringify(value).slice(0, 60));
      }
    },
  },
  {
    name: "checkKnowledge cuts what a later version may widen instead of refusing the record",
    fn() {
      const name = (l, t) => ({ l, t, i: [180656], v: 1 });
      const cleaned = checkKnowledge({
        n: [name("xxXX", "a"), name("enUS", ""), name("enUS", "a".repeat(65)), name("enUS", "a\nb"),
          { l: "enUS", t: "Ok", i: [999999, 180184, 180248, 180369, 180582, 180655, 180656, 180657, 180658, 180661],
            v: 20000 }, ...Array.from({ length: 40 }, () => name("enUS", "b"))],
        s: Array.from({ length: 250 }, () => ({ m: 1, x: 1, y: 1, i: [180656], v: 1 })),
      });
      assert.deepEqual(cleaned.n[0], { l: "enUS", t: "Ok",
        i: [180184, 180248, 180369, 180582, 180655, 180656, 180657, 180658], v: 10000 });
      assert.equal(cleaned.n.length, 32, "at most 32 names");
      assert.equal(cleaned.s.length, 200, "at most 200 points");
    },
  },
  {
    name: "foldCase gives ns.FoldCase's results on bytes: ASCII, Latin-1 and Cyrillic capitals",
    fn() {
      const bytes = (text) => Buffer.from(text, "utf8").toString("latin1");
      assert.equal(foldCase("Deviate FISH 12-a"), "deviate fish 12-a");
      assert.equal(foldCase(bytes("\u00c9CLAIR")), bytes("\u00e9clair"), "U+00C9");
      assert.equal(foldCase(bytes("\u00d7")), bytes("\u00d7"), "the multiplication sign stays");
      assert.equal(foldCase(bytes("\u0429\u0443\u043a\u0430")), bytes("\u0449\u0443\u043a\u0430"), "U+0429");
      assert.equal(foldCase(bytes("\u0400")), bytes("\u0450"), "U+0400");
      assert.equal(foldCase(bytes("\u0410")), bytes("\u0430"), "U+0410");
      assert.equal(foldCase(bytes("\u0420\u042f")), bytes("\u0440\u044f"), "U+0420, U+042F");
    },
  },
  {
    name: "the seed's pools: names and spots of 3 players, not 2, nor on the blocklist; ASCII with escapes",
    fn() {
      const root = fs.mkdtempSync(path.join(os.tmpdir(), "okf-harvest-pools-"));
      const outDir = path.join(root, "out");
      const russian = "\u041a\u043e\u0441\u044f\u043a"; // a made-up ruRU name, in UTF-8 in the saved file
      const name = (t, i) => ({ l: "ruRU", t, i, v: 2 });
      const ids = ["paaaaaaa", "qaaaaaaa", "raaaaaaa"];
      const records = {};
      ids.forEach((id, index) => {
        records[id] = { ...oneCell(id, 0, 1, "1421:3:55", cell(2, 0, { 6291: [2, 2] })), k: {
          n: [name(russian, [180663, 180656]), ...(index < 2 ? [name("Rare", [180656])] : []),
            name("Blocked", [180656])],
          s: [{ m: 1421, x: 5000 + index * 5, y: 5000, i: [180656], v: 2 },
            ...(index < 2 ? [{ m: 1421, x: 2000, y: 2000, i: [180656], v: 2 }] : [])],
        } };
      });
      const file = path.join(root, "players.lua");
      fs.writeFileSync(file, savedFile(records));
      fs.mkdirSync(path.join(outDir, "seed"), { recursive: true });
      fs.writeFileSync(path.join(outDir, "seed", "pool-blocklist.json"), JSON.stringify({
        names: { ruRU: [{ name: "Blocked", why: "a crate" }] }, spots: { 1421: [{ x: 900, y: 900, why: "a rock" }] },
      }));
      const result = harvest({ files: [file], outDir, now: NOW });
      assert.equal(result.ok, true, result.report.join("\n"));
      const { text } = readSeed(outDir);
      assert.doesNotMatch(text, /[^\x00-\x7f]/, "the seed is ASCII");
      assert.match(text, /\{ "\\208\\154\\208\\190/, "the name's bytes as decimal escapes");
      const pools = parseSeed(text).pools;
      const bytes = (value) => Buffer.from(value, "utf8").toString("latin1");
      assert.deepEqual(Object.values(pools.names.ruRU).map(Object.values), [[bytes(russian), 180656, 180663]],
        "three players' name only, read back as its UTF-8 bytes");
      assert.deepEqual(Object.values(pools.spots[1421]), [500, 500, 2 ** 5], "the merged spot of three players (at the first point)");
      assert.deepEqual(Object.values(pools.blocked.names.ruRU), ["Blocked"]);
      assert.deepEqual(Object.values(pools.blocked.spots[1421]), [900, 900]);
      assert.deepEqual(seedProblems(luaparse.parse(text, { luaVersion: "5.1" })), [], "npm run check is happy");
      const seedWith = (value) => "local _, ns = ...\nns.SeedData = { epoch = 1, built = \"\", build = \"\", "
        + `absorbed = {}, resets = {}, cells = {}, pools = ${value} }\n`;
      const problems = (value) => seedProblems(luaparse.parse(seedWith(value), { luaVersion: "5.1" }));
      assert.deepEqual(problems("{ names = {}, spots = {}, blocked = {} }"), []);
      assert.equal(problems("{ names = { enUS = { { \"a\" } } } }").length, 1, "a name without IDs");
      assert.equal(problems("{ names = { xxXX = { { \"a\", 1 } } } }").length, 1, "an unknown locale");
      assert.equal(problems("{ spots = { [1421] = { 1, 2 } } }").length, 1, "not triples");
      assert.equal(problems("{ blocked = { spots = { [1421] = { 1 } } } }").length, 1, "not pairs");
    },
  },
  {
    name: "--pool-check prints the differences against an export and writes nothing",
    fn() {
      assert.equal(parseArgs(["--pool-check", "tdb.csv"]).poolCheck, "tdb.csv");
      assert.ok(parseArgs(["--pool-check"]).error);
      const spots = "local _, ns = ...\nlocal GameData = ns.GameData or {}\nns.GameData = GameData\n"
        + "GameData.PoolSpots = {\n  [1421] = { 500, 500, 32, 100, 100, 32 },\n}\n";
      const report = poolCheckReport("180656,1421,50.0,50.05\n180582,1421,50.0,50.0\n180656,1421,80,80\n", spots);
      assert.match(report[0], /3 export point\(s\), 2 bundled spot\(s\), 3 difference\(s\)/);
      assert.ok(report.some((line) => /kind .*180582/.test(line)), "a kind the spot lacks");
      assert.ok(report.some((line) => /missing .*80\.0, 80\.0/.test(line)), "an export point without a spot");
      assert.ok(report.some((line) => /extra .*10\.0, 10\.0/.test(line)), "a spot without an export point");
    },
  },
  {
    name: "--pool-check matches a point the bundled spot's rounding moved by up to 8 yards",
    fn() {
      const spots = "local _, ns = ...\nlocal GameData = ns.GameData or {}\nns.GameData = GameData\n"
        + "GameData.PoolSpots = {\n  [1421] = { 500, 500, 32 },\n}\n";
      // 0.13 % of Silverpine's 4200 yards: 5.5 yards, within the rounding of one tenth of a percent and a half.
      const report = poolCheckReport("180656,1421,50.13,50.0\n", spots);
      assert.match(report[0], /1 export point\(s\), 1 bundled spot\(s\), 0 difference\(s\)/);
    },
  },
  // --- The shared item entries (specs/044-performance/contracts/seed-layout.md) ---------------------------------
  {
    name: "every different { catches, pieces } entry is written once in P, sorted, and each item entry refers to it",
    fn() {
      const text = seedText(sharedSeed());
      const pairs = [...text.match(/^local P = \{([^;]*?) \}\nns\.SeedData/m)[1].matchAll(/\{ (\d+), (\d+) \}/g)]
        .map(([, catches, pieces]) => [Number(catches), Number(pieces)]);
      assert.deepEqual(pairs, [[1, 1], [2, 2], [2, 3], [3, 3], [10, 2], [10, 12]], "by the first number, then the second");
      const cells = text.slice(text.indexOf("  cells = {"));
      assert.equal(cells.match(/P\[\d+\]/g).length, 9, "every i entry, those of q, l and p too");
      assert.doesNotMatch(cells, /\[\d+\] = \{ \d+, \d+ \}/, "none in its place");
      assert.doesNotMatch(text, /[^\x00-\x7f]/);
      assert.ok(text.split("\n").every((line) => line.length <= 120));
      assert.deepEqual(problemsOf(text, { requireShared: true }), []);
    },
  },
  {
    name: "the new layout reads as the old one, each reference a table of its own",
    fn() {
      const text = seedText(sharedSeed());
      const seed = parseSeed(text);
      assert.deepEqual(seed, parseSeed(oldLayout(text)));
      assert.deepEqual(seed.cells["1415:3:47"].i, { 6291: { 1: 10, 2: 12 }, 6303: { 1: 2, 2: 2 } });
      seed.cells["1415:3:47"].i[6303][1] = 99;
      assert.equal(seed.cells["1416:2:x"].i[6303][1], 2, "a change stays in its place");
    },
  },
  {
    name: "a broken reference, a malformed P and any other expression are errors",
    fn() {
      const file = (P, entry) => `local _, ns = ...\n${P}ns.SeedData = { epoch = 1, built = "", build = "", absorbed = {}, `
        + `resets = {}, cells = { ["1415:3:47"] = { c = 1, m = 0, i = { [6291] = ${entry} } } } }\n`;
      const good = "local P = { { 1, 1 } }\n";
      assert.deepEqual(problemsOf(file(good, "P[1]")), []);
      const cases = [
        [file(good, "P[2]"), /P\[2\] is out of range \(P has 1 entries\)/],
        [file(good, "P[0]"), /P\[0\] is out of range/],
        [file("", "P[1]"), /unsupported value \(IndexExpression\)/],
        [file(good, "P[1 + 0]"), /unsupported value \(IndexExpression\)/],
        [file(good, "Q[1]"), /unsupported value \(IndexExpression\)/],
        [file(good, "P"), /unsupported value \(Identifier\)/],
        [file(good, "f(1)"), /unsupported value \(CallExpression\)/],
        [file("local P = { { 1 } }\n", "P[1]"), /P is not a list of \{ catches, pieces \}/],
        [file("local P = { { 1, 1, 1 } }\n", "P[1]"), /P is not a list/],
        [file("local P = { { 1, \"1\" } }\n", "P[1]"), /P is not a list/],
        [file("local P = { [1] = { 1, 1 } }\n", "P[1]"), /P is not a list/],
        [file("local P = 5\n", "P[1]"), /P is not a list/],
        [file("local P\n", "P[1]"), /P is not a list/],
      ];
      for (const [text, reason] of cases) {
        assert.throws(() => parseSeed(text), reason);
        assert.equal(problemsOf(text).length, 1, String(reason));
        assert.match(problemsOf(text)[0], reason);
      }
    },
  },
  {
    name: "npm run check refuses a mixed file, an unused and an equal entry; the old layout only when P is required",
    fn() {
      const text = seedText(sharedSeed());
      const old = oldLayout(text);
      assert.deepEqual(problemsOf(old), []);
      assert.deepEqual(problemsOf(old, { requireShared: true }), ["has no shared item entries (local P)"]);
      for (const place of ["i = { [6291]", "p = { c = 2, m = 1, i = { [6303]", "[\"1\"] = { c = 2, m = 0, k = 1, i = { [6303]",
        "[\"2\"] = { c = 1, i = { [6303]"]) {
        const at = text.indexOf(place) + place.length;
        assert.ok(at >= place.length, `the fixture has ${place}`);
        const mixed = text.slice(0, at) + text.slice(at).replace(/P\[\d+\]/, "{ 2, 2 }");
        assert.ok(problemsOf(mixed).includes("1 item entries are not references P[n]"), place);
      }
      assert.deepEqual(problemsOf(text.replace(" }\nns.", ", { 50, 50 } }\nns.")),
        ["1 entries of P are not used"]);
      assert.deepEqual(problemsOf(text.replace("{ 2, 3 }", "{ 2, 2 }")), ["P holds equal entries"]);
    },
  },
  {
    name: "a harvest over a file of the old layout rewrites it once with the next epoch",
    fn() {
      const env = setup();
      run(env);
      const { text } = readSeed(env.outDir);
      const file = path.join(env.outDir, "OneKeyFishing", "CatchDB", "SeedData.lua");
      fs.writeFileSync(file, oldLayout(text));
      run(env);
      assert.equal(readSeed(env.outDir).text, text.replace("epoch = 1,", "epoch = 2,"), "the same sums in the new layout");
      const again = run(env);
      assert.match(again.report.join("\n"), /Nothing new: OneKeyFishing\/CatchDB\/SeedData\.lua stays at epoch 2/);
    },
  },
  ...reportTests,
  ...patchTests,
];
