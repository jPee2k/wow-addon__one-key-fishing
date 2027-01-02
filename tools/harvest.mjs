// npm run harvest: turns the catch data in saved variables into the bundled seed OneKeyFishing/CatchDB/SeedData.lua
// (specs/002-local-catch-db/contracts/harvest-command.md and seed-data.md).
//   npm run harvest                               every account under WOW_ADDONS_DIR
//   npm run harvest -- friend.lua other.lua       plus saved files friends handed over
//   npm run harvest -- --reset 1415               map 1415 counts only data of the newest game version
//   npm run harvest -- --synthetic 3000           a random seed of 3000 places for a load test (never commit it)
//   npm run harvest -- --block <id> "why"         leave a contribution ID out of the seed (part 3, FR-019);
//   npm run harvest -- --unblock <id>             the seed's `blocked` tells every client to drop it
//   npm run harvest -- --pool-check <file.csv>    compare GameData/PoolSpots.lua with a ForeverTDB export (spec 040):
//                                                 lines "objectID,uiMapID,x,y" (x, y in percent); writes nothing
// Saved files are parsed, never executed. Accepted contributions are kept in seed/contributions.json, keyed by
// "<id>@<epoch>": a newer seq replaces the stored record, so the same input never counts twice, and a run that
// changes no sums leaves SeedData.lua and its epoch as they are. Equal { catches, pieces } entries are written once, in
// the table P of the file (specs/044-performance/contracts/seed-layout.md). After the outlier report a run prints the problem
// reports r of its input (spec 041: read from the input only, never kept) and the patch report (the maps the newest
// game version changed, with the --reset to run; thresholds in the PATCH_* constants).
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import luaparse from "luaparse";
import { ADDON, MAX_LINE_LENGTH as MAX_LINE, ROOT, SEED_FILE, addonsDir } from "./addon.mjs";
import { SPOTS_FILE, readKinds, yardsBetween } from "./pool-spots.mjs";

export const MAX_SEED_BYTES = 1024 * 1024;
// Distinct places per record, against garbage only: the whole world is a few thousand places per skill range,
// and a real account only grows, so a cap a real player can reach would keep that account out for good.
const MAX_PLACES_PER_RECORD = 20000;
const MAX_PIECES = 20;
const ID = /^[a-z2-7]{8}$/;
const BUILD = /^\d+\.\d+\.\d+$/;
const PLACE_KEY = /^(\d+):([0-4]):(\d\d|x)$/;
// The version chain and the weights of part 3 (specs/004-public-channel-sync, research R7 and R9), as in CatchDB.lua.
const PROOF = /^[a-z2-7]{16}$/;
const BASE32 = "abcdefghijklmnopqrstuvwxyz234567";
const CHAIN_LENGTH = 4096; // CatchDB.CHAIN_LENGTH: the longest jump between two versions of a unit
const STEP_SECONDS = 180; // CatchDB.private.STEP_SECONDS (CatchDB/Checks.lua): casting per step of a record's seq
const WEIGHT_FROM = 5; // contributors at a cell from which one contribution carries at most WEIGHT_SHARE
const WEIGHT_SHARE = 1 / 5;
const MAX_ITEM_ID = 2147483647;
const MAX_AREAS = 8; // CatchDB's MAX_AREAS: subzone counts per cell (part 4, research R4)
const MAX_AREA_ID = 2147483647;

// --- Reading Lua tables (luaparse AST -> plain JS values) ------------------------------------------------------

// shared: the list P of a seed file (sharedEntries), for its references P[n]; nil in every other file.
function luaValue(node, shared) {
  switch (node.type) {
    case "StringLiteral":
      // Without an encodingMode (npm run check parses so) luaparse gives no value; the seed's strings are plain.
      return node.value ?? node.raw.slice(1, -1);
    case "NumericLiteral":
      return node.value;
    case "BooleanLiteral":
      return node.value;
    case "NilLiteral":
      return null;
    case "UnaryExpression":
      if (node.operator === "-" && node.argument.type === "NumericLiteral") {
        return -node.argument.value;
      }
      break;
    case "TableConstructorExpression":
      return luaTable(node, shared);
    case "IndexExpression":
      if (shared && node.base.type === "Identifier" && node.base.name === "P" && node.index.type === "NumericLiteral") {
        const entry = shared[node.index.value - 1];
        if (!entry) {
          throw new Error(`P[${node.index.value}] is out of range (P has ${shared.length} entries)`);
        }
        return { ...entry };
      }
      break;
    default:
      break;
  }
  throw new Error(`unsupported value (${node.type})`);
}

// An own property even for "__proto__", which a plain assignment would take as the object's prototype.
function setField(target, key, value) {
  Object.defineProperty(target, key, { value, enumerable: true, writable: true, configurable: true });
}

// Lua tables become objects; positional entries get the keys 1, 2, ... (so { 64, 71 } is { 1: 64, 2: 71 }).
export function luaTable(node, shared) {
  const result = {};
  let position = 0;
  for (const field of node.fields) {
    if (field.type === "TableKeyString") {
      setField(result, field.key.name, luaValue(field.value, shared));
    } else if (field.type === "TableKey") {
      setField(result, String(luaValue(field.key)), luaValue(field.value, shared));
    } else {
      position += 1;
      result[String(position)] = luaValue(field.value, shared);
    }
  }
  return result;
}

export function parseLua(text) {
  return luaparse.parse(text, { luaVersion: "5.1", encodingMode: "pseudo-latin1", comments: false });
}

// The table constructor assigned to a global (OneKeyFishingDB = {...}) or a field (ns.SeedData = {...}), or null.
function assignedTable(ast, matches) {
  for (const node of ast.body) {
    if (node.type === "AssignmentStatement" && matches(node.variables[0])
      && node.init[0] && node.init[0].type === "TableConstructorExpression") {
      return node.init[0];
    }
  }
  return null;
}

function readSavedVariables(file) {
  const ast = parseLua(fs.readFileSync(file, "latin1"));
  const table = assignedTable(ast, (v) => v.type === "Identifier" && v.name === "OneKeyFishingDB");
  return table && luaTable(table);
}

const seedTable = (ast) => assignedTable(ast, (v) => v.type === "MemberExpression" && v.base.name === "ns"
  && v.identifier.name === "SeedData");

// The shared entries of a seed file, `local P = { { catches, pieces }, ... }`
// (specs/044-performance/contracts/seed-layout.md), as a list of { 1: catches, 2: pieces }; null in a file of the old
// layout, which writes every entry in its place.
function sharedEntries(ast) {
  const node = ast.body.find((statement) => statement.type === "LocalStatement"
    && statement.variables[0].name === "P");
  if (!node) {
    return null;
  }
  const isPair = (field) => field.type === "TableValue" && field.value.type === "TableConstructorExpression"
    && field.value.fields.length === 2
    && field.value.fields.every((number) => number.type === "TableValue" && number.value.type === "NumericLiteral");
  const list = node.init[0];
  if (!list || list.type !== "TableConstructorExpression" || !list.fields.every(isPair)) {
    throw new Error("P is not a list of { catches, pieces }");
  }
  return list.fields.map((field) => luaTable(field.value));
}

// The seed in the text of a SeedData.lua file as plain values (each P[n] a copy of its entry), or null.
export function parseSeed(text) {
  const ast = parseLua(text);
  const table = seedTable(ast);
  return table && luaTable(table, sharedEntries(ast));
}

// The nodes of every item entry of the seed's cells: `i` of a cell, of its parts q and l (by key) and of its part p.
function itemEntryNodes(seedNode) {
  const field = (node, name) => node?.fields?.find(({ key }) => key?.name === name)?.value;
  const values = (node) => (node?.fields || []).map(({ value }) => value);
  return values(field(seedNode, "cells")).flatMap((cell) => [cell, field(cell, "p"), ...values(field(cell, "q")),
    ...values(field(cell, "l"))].flatMap((part) => values(field(part, "i"))));
}

// What is wrong with the shared entries of a seed file: with P every item entry is a reference and P holds each entry
// it needs once; a file wholly in the old layout passes unless `requireShared`.
function sharedProblems(seedNode, shared, requireShared) {
  if (!shared) {
    return requireShared ? ["has no shared item entries (local P)"] : [];
  }
  const problems = [];
  const entries = itemEntryNodes(seedNode);
  const references = entries.filter((node) => node.type === "IndexExpression");
  if (references.length < entries.length) {
    problems.push(`${entries.length - references.length} item entries are not references P[n]`);
  }
  const used = new Set(references.map((node) => node.index.value));
  if (used.size < shared.length) {
    problems.push(`${shared.length - used.size} entries of P are not used`);
  }
  if (new Set(shared.map((entry) => `${entry[1]},${entry[2]}`)).size < shared.length) {
    problems.push("P holds equal entries");
  }
  return problems;
}

// What is wrong with a parsed SeedData.lua (contracts/seed-data.md; the shared entries: sharedProblems), for npm run
// check.
export function seedProblems(ast, { requireShared = false } = {}) {
  const table = seedTable(ast);
  if (!table) {
    return ["does not assign a table to ns.SeedData"];
  }
  let seed;
  let shared;
  try {
    shared = sharedEntries(ast);
    seed = luaTable(table, shared);
  } catch (error) {
    return [error.message];
  }
  const problems = sharedProblems(table, shared, requireShared);
  const types = { epoch: "number", built: "string", build: "string", absorbed: "object", resets: "object",
    cells: "object" };
  for (const [name, type] of Object.entries(types)) {
    if (typeof seed[name] !== type || seed[name] === null) {
      problems.push(`ns.SeedData.${name} is missing or not a ${type === "object" ? "table" : type}`);
    }
  }
  for (const [key, cell] of Object.entries(seed.cells || {})) {
    if (!PLACE_KEY.test(key)) {
      problems.push(`cell key "${key}" is not "<mapID>:<range>:<cell>"`);
    }
    try {
      if (cell && typeof cell === "object") {
        checkAreas(cell.a, (cell.c || 0) + (cell.m || 0), `cell ${key}`);
      }
    } catch (error) {
      problems.push(error.message);
    }
  }
  for (const [id, epochs] of Object.entries(seed.proofs || {})) {
    const units = typeof epochs === "object" && epochs !== null ? Object.entries(epochs) : [];
    if (!ID.test(id) || units.length === 0
      || units.some(([epoch, proof]) => !/^\d+$/.test(epoch) || !PROOF.test(String(proof)))) {
      problems.push(`proofs["${id}"] is not { [epoch] = "<16 base32>", ... }`);
    }
  }
  for (const [id, value] of Object.entries(seed.blocked || {})) {
    if (!ID.test(id) || value !== true) {
      problems.push(`blocked["${id}"] is not true`);
    }
  }
  for (const [id, epochs] of Object.entries(seed.absorbed || {})) {
    const units = typeof epochs === "object" && epochs !== null ? Object.entries(epochs) : [];
    if (!ID.test(id) || units.length === 0
      || units.some(([epoch, seq]) => !/^\d+$/.test(epoch) || !Number.isInteger(seq) || seq < 0)) {
      problems.push(`absorbed["${id}"] is not { [epoch] = seq, ... }`);
    }
  }
  problems.push(...contestProblems(seed.contest));
  problems.push(...poolProblems(seed.pools));
  return problems;
}

// The contest map's table (spec 025, data-model "In the seed"), optional: an older seed has none.
function contestProblems(contest) {
  if (contest === undefined) {
    return [];
  }
  if (typeof contest !== "object" || contest === null || !Number.isInteger(contest.map)
    || !Number.isInteger(contest.grid) || contest.grid < 1 || typeof contest.squares !== "object"
    || contest.squares === null) {
    return ["ns.SeedData.contest is not { map, grid, squares }"];
  }
  const problems = [];
  const last = contest.grid * contest.grid - 1;
  for (const [index, square] of Object.entries(contest.squares)) {
    if (!/^\d+$/.test(index) || Number(index) > last) {
      problems.push(`contest square ${index} is not within 0..${last}`);
    } else if (typeof square !== "object" || square === null || typeof square.t !== "number" || !(square.t > 0)
      || !Number.isInteger(square.p) || square.p < 1) {
      problems.push(`contest square ${index} is not { t > 0, p >= 1 }`);
    }
  }
  return problems;
}

// --- The version chain (specs/004-public-channel-sync, data-model.md "The version chain") ----------------------

// One link down a chain: the first 80 bits of SHA-256 as 16 base32 characters, 5 hex digits to 4 characters
// (ns.ProofStep and ns.HexToBase32 in Data.lua compute the same).
export function proofStep(link) {
  const hex = crypto.createHash("sha256").update(link, "latin1").digest("hex");
  let out = "";
  for (let group = 0; group < 4; group += 1) {
    let value = parseInt(hex.slice(group * 5, group * 5 + 5), 16);
    let chars = "";
    for (let k = 0; k < 4; k += 1) {
      chars = BASE32[value % 32] + chars;
      value = Math.floor(value / 32);
    }
    out += chars;
  }
  return out;
}

// Why a newer version of a unit does not continue the stored one, or null: its proof, stepped down to the stored
// seq, must be the stored proof (only the owner can make it). A stored record without a proof (from before part 3)
// is no anchor.
function chainProblem(stored, record) {
  if (!PROOF.test(stored.proof || "")) {
    return null;
  }
  if (record.seq - stored.seq > CHAIN_LENGTH) {
    return "a jump over a whole chain";
  }
  let link = record.proof;
  for (let i = stored.seq; i < record.seq; i += 1) {
    link = proofStep(link);
  }
  return link === stored.proof ? null : "the proof does not continue the stored version";
}

// True when a version and one at the same or a higher seq cannot both be the owner's: the same seq with another
// proof, or a higher one whose chain does not lead down to the lower one. Which one is made up is unknown; a version
// without a proof (stored before part 3) tells nothing.
function versionsSplit(lower, higher) {
  if (!PROOF.test(lower.proof || "") || !PROOF.test(higher.proof || "")) {
    return false;
  }
  return lower.seq === higher.seq ? lower.proof !== higher.proof : chainProblem(lower, higher) !== null;
}

// --- Validation (data-model.md "Validation") -------------------------------------------------------------------

const isCount = (value) => Number.isInteger(value) && value >= 0;

function checkItems(items, catches, where) {
  if (items === undefined) {
    return;
  }
  if (typeof items !== "object" || items === null) {
    throw new Error(`${where}: items are not a table`);
  }
  for (const [itemID, entry] of Object.entries(items)) {
    if (!/^[1-9]\d*$/.test(itemID) || Number(itemID) > MAX_ITEM_ID) {
      throw new Error(`${where}: item ID ${itemID} is not a positive 32-bit number`);
    }
    const withItem = entry && entry["1"];
    const pieces = entry && entry["2"];
    if (!isCount(withItem) || !isCount(pieces) || withItem > catches || pieces < withItem
      || pieces > MAX_PIECES * withItem) {
      throw new Error(`${where}: item ${itemID} has impossible counts (${withItem} catches, ${pieces} pieces)`);
    }
  }
}

// The open-water items of a cell: i - p.i, per item catches and pieces (an item only in p.i goes negative).
function openItems(cell) {
  const open = {};
  for (const [itemID, entry] of Object.entries(cell.i || {})) {
    open[itemID] = { 1: entry["1"], 2: entry["2"] };
  }
  for (const [itemID, entry] of Object.entries((cell.p && cell.p.i) || {})) {
    const rest = open[itemID] || { 1: 0, 2: 0 };
    open[itemID] = { 1: rest["1"] - entry["1"], 2: rest["2"] - entry["2"] };
  }
  return open;
}

// The subzone counts a of a cell (CatchDB.lua CheckAreas, data-model.md of specs/005-catch-catalog): absent or a
// table of at most 8 entries; every key is a whole number from 1 to 2,147,483,647; every count is a count, and their
// sum is at most c + m.
function checkAreas(areas, casts, where) {
  if (areas === undefined) {
    return;
  }
  if (typeof areas !== "object" || areas === null) {
    throw new Error(`${where}: the areas are not a table`);
  }
  const entries = Object.entries(areas);
  if (entries.length > MAX_AREAS) {
    throw new Error(`${where}: more than ${MAX_AREAS} areas`);
  }
  let total = 0;
  for (const [areaID, count] of entries) {
    if (!/^[1-9]\d*$/.test(areaID) || Number(areaID) > MAX_AREA_ID) {
      throw new Error(`${where}: area ID ${areaID} is not a positive 32-bit number`);
    }
    if (!isCount(count)) {
      throw new Error(`${where}: area ${areaID} has no count`);
    }
    total += count;
  }
  if (total > casts) {
    throw new Error(`${where}: more casts in areas than in the cell`);
  }
}

// The largest `max` areas (ties to the lower ID), as { [id]: count }.
function largestAreas(areas, max) {
  return Object.fromEntries(Object.entries(areas).filter(([, count]) => count > 0)
    .sort((a, b) => b[1] - a[1] || Number(a[0]) - Number(b[0])).slice(0, max));
}

// The camp bonus parts q of a cell (specs/020-camp-buffs data-model.md "Validation", CatchDB/Checks.lua
// CheckBonusParts): at most MAX_BONUS_PARTS parts keyed by a mask's text (1 to 255, no leading zero), each with its
// own counts and items, together within the totals, every item in the cell, and the rest (the cell minus the parts)
// holding the item rules. luaTable reads ["1"], [1] and a positional entry all as "1": a number key cannot be told
// apart in a saved file.
const MAX_BONUS_PARTS = 8;
const MASK_KEY = /^[1-9]\d*$/;

// The items of a cell minus every bonus part's (per item catches and pieces; an item only in a part goes negative).
function restItems(cell) {
  const rest = {};
  for (const [itemID, entry] of Object.entries(cell.i || {})) {
    rest[itemID] = { 1: entry["1"], 2: entry["2"] };
  }
  for (const part of Object.values(cell.q || {})) {
    for (const [itemID, entry] of Object.entries(part.i || {})) {
      const left = rest[itemID] || { 1: 0, 2: 0 };
      rest[itemID] = { 1: left["1"] - entry["1"], 2: left["2"] - entry["2"] };
    }
  }
  return rest;
}

function checkBonusParts(cell, where) {
  const q = cell.q;
  if (typeof q !== "object" || q === null) {
    throw new Error(`${where}: the bonus parts are not a table`);
  }
  const entries = Object.entries(q);
  if (entries.length > MAX_BONUS_PARTS) {
    throw new Error(`${where}: too many bonus parts`);
  }
  let catches = 0;
  let misses = 0;
  let cut = 0;
  for (const [key, part] of entries) {
    if (!MASK_KEY.test(key) || Number(key) > 255) {
      throw new Error(`${where}: bonus part ${key}: not a mask`);
    }
    if (typeof part !== "object" || part === null || !isCount(part.c) || !isCount(part.m)) {
      throw new Error(`${where}: bonus part ${key}: not a part`);
    }
    // The part's casts cut short (spec 032, CatchDB/Checks.lua): a count within its misses.
    if (part.u !== undefined && !(isCount(part.u) && part.u <= part.m)) {
      throw new Error(`${where}: bonus part ${key}: the cut casts do not fit`);
    }
    checkItems(part.i, part.c, `${where} (bonus part ${key})`);
    catches += part.c;
    misses += part.m;
    cut += part.u || 0;
    for (const itemID of Object.keys(part.i || {})) {
      if (!(cell.i && cell.i[itemID])) {
        throw new Error(`${where} (no bonus): item ${itemID} has impossible counts`);
      }
    }
  }
  if (catches > cell.c || misses > cell.m) {
    throw new Error(`${where}: the bonus parts do not fit the totals`);
  }
  // The cut casts (spec 032): the parts' within the cell's, the rest's within the rest's misses.
  const cellCut = cell.u === undefined ? 0 : cell.u;
  if (cut > cellCut) {
    throw new Error(`${where}: the bonus parts' cut casts do not fit the totals`);
  }
  if (cellCut - cut > cell.m - misses) {
    throw new Error(`${where}: no bonus: the cut casts do not fit`);
  }
  checkItems(restItems(cell), cell.c - catches, `${where} (no bonus)`);
}

// The Luremaster part l of a cell (spec 028, CatchDB/Checks.lua CheckTalent): keyed "1" or "2" (the talent's
// ranks), each a count c of catches within the cell's and items whose extra catches fit c, with at least as many
// pieces as catches, at least one, and at most MAX_PIECES per catch of the rank (a merge adds pieces only).
const TALENT_RANKS = new Set(["1", "2"]);

function checkTalent(cell, where) {
  const l = cell.l;
  if (typeof l !== "object" || l === null) {
    throw new Error(`${where}: the talent part is not a table`);
  }
  let ranked = 0; // every catch counts in one rank at most
  for (const [key, part] of Object.entries(l)) {
    if (!TALENT_RANKS.has(key)) {
      throw new Error(`${where}: talent part ${key}: not a rank`);
    }
    if (typeof part !== "object" || part === null || !isCount(part.c)) {
      throw new Error(`${where}: talent part ${key}: not a part`);
    }
    ranked += part.c;
    if (part.c > cell.c || ranked > cell.c) {
      throw new Error(`${where}: talent part ${key}: more catches than the cell`);
    }
    if (part.i !== undefined && (typeof part.i !== "object" || part.i === null)) {
      throw new Error(`${where}: talent part ${key}: items are not a table`);
    }
    for (const [itemID, entry] of Object.entries(part.i || {})) {
      if (!/^[1-9]\d*$/.test(itemID) || Number(itemID) > MAX_ITEM_ID) {
        throw new Error(`${where}: talent part ${key}: item ID ${itemID} is not a positive 32-bit number`);
      }
      const extra = entry && entry["1"];
      const pieces = entry && entry["2"];
      if (!isCount(extra) || !isCount(pieces) || extra > part.c || pieces < extra || pieces < 1
        || pieces > MAX_PIECES * part.c) {
        throw new Error(`${where}: talent part ${key}: item ${itemID} has impossible counts`);
      }
    }
  }
}

// The casts cut short (spec 032) of a cell or a part, as { u } when it has them as an own property above 0, else {}:
// a cell without cut casts keeps exactly the keys of 1.8.0.
const cutOf = (source) => (Object.hasOwn(source, "u") && source.u > 0 ? { u: source.u } : {});

// Only the fields the client reads (as Share.lua's CleanCell rebuilds a received cell), as own properties.
function cleanCell(cell) {
  const items = (source) => Object.fromEntries(Object.entries(source || {})
    .map(([itemID, entry]) => [itemID, { 1: entry["1"], 2: entry["2"] }]));
  const clean = { c: cell.c, m: cell.m, ...cutOf(cell), t: cell.t };
  if (cell.px !== undefined) {
    clean.px = cell.px;
    clean.py = cell.py;
  }
  clean.i = items(cell.i);
  if (cell.p !== undefined) {
    // Its misses and cut casts since spec 040 (absent in a part of an older build).
    clean.p = { c: cell.p.c, ...(cell.p.m !== undefined ? { m: cell.p.m } : {}), ...cutOf(cell.p), i: items(cell.p.i) };
  }
  if (cell.a !== undefined) {
    clean.a = Object.fromEntries(Object.entries(cell.a));
  }
  if (cell.q !== undefined) {
    clean.q = Object.fromEntries(Object.entries(cell.q)
      .map(([mask, part]) => [mask, { c: part.c, m: part.m, ...cutOf(part), i: items(part.i) }]));
  }
  if (cell.l !== undefined) {
    clean.l = Object.fromEntries(Object.entries(cell.l).map(([rank, part]) => [rank, { c: part.c, i: items(part.i) }]));
  }
  return clean;
}

// Throws with the reason when a cell breaks the client's rules (CatchDB/Checks.lua CheckCell). Exported for the
// tests, which check the seed's own cells with it.
export function checkCell(cell, key) {
  const where = `cell ${key}`;
  if (typeof cell !== "object" || cell === null) {
    throw new Error(`${where}: not a table`);
  }
  for (const name of ["c", "m", "t"]) {
    if (!isCount(cell[name])) {
      throw new Error(`${where}: ${name} is not a count`);
    }
  }
  const casts = cell.c + cell.m;
  if (casts > cell.t) {
    throw new Error(`${where}: ${casts} casts in ${cell.t} s of casting`);
  }
  // The casts cut short (spec 032): a count within the misses (inclusive in m), absent when none.
  if (cell.u !== undefined && !(isCount(cell.u) && cell.u <= cell.m)) {
    throw new Error(`${where}: the cut casts do not fit the misses`);
  }
  if ((cell.px === undefined) !== (cell.py === undefined)) {
    throw new Error(`${where}: px and py come together`);
  }
  for (const name of ["px", "py"]) {
    if (cell[name] !== undefined && !(isCount(cell[name]) && cell[name] <= 1000 * casts)) {
      throw new Error(`${where}: ${name} is out of range`);
    }
  }
  checkItems(cell.i, cell.c, where);
  if (cell.p !== undefined) {
    const pool = cell.p;
    if (typeof pool !== "object" || !isCount(pool.c) || pool.c > cell.c) {
      throw new Error(`${where}: the pool part does not fit the totals`);
    }
    // Its misses and cut casts (spec 040, CatchDB/Checks.lua): m within the cell's (absent in a part of an older
    // build), u within the part's misses and the cell's cut casts, and open water's cut casts within its misses.
    if (pool.m !== undefined && !(isCount(pool.m) && pool.m <= cell.m)) {
      throw new Error(`${where}: the pool part's misses do not fit the totals`);
    }
    if (pool.u !== undefined && !(isCount(pool.u) && pool.u <= (pool.m || 0) && pool.u <= (cell.u || 0)
      && (cell.u || 0) - pool.u <= cell.m - (pool.m || 0))) {
      throw new Error(`${where}: the pool part's cut casts do not fit its misses`);
    }
    checkItems(pool.i, pool.c, `${where} (pool)`);
    // The pool part is counted in the cell too: open water, the rest (i - p.i out of c - p.c), must hold the same
    // rules, so no count of it goes below 0 and no chance above 1.
    checkItems(openItems(cell), cell.c - pool.c, `${where} (open water)`);
  }
  checkAreas(cell.a, casts, where);
  if (cell.q !== undefined) {
    checkBonusParts(cell, where);
  }
  if (cell.l !== undefined) {
    checkTalent(cell, where);
  }
}

// The casts (catches and misses) of every cell of every build whose counts are counts, valid or not otherwise; the
// seconds of casting only under game versions: casts under an unknown build ("unknown" when GetBuildInfo failed)
// never raise the seq (CatchDB.lua), so their seconds would make an honest record cast too long.
function rawCasts(record) {
  let casts = 0;
  let seconds = 0;
  for (const [build, cells] of Object.entries(record.builds || {})) {
    for (const value of Object.values(cells || {})) {
      if (value && isCount(value.c) && isCount(value.m)) {
        casts += value.c + value.m;
        seconds += BUILD.test(build) && isCount(value.t) ? value.t : 0;
      }
    }
  }
  return { casts, seconds };
}

// Returns the record cleaned to { id, epoch, seq, proof, builds, k }; throws with the reason when it must be rejected.
function checkRecord(record, notes) {
  if (typeof record !== "object" || record === null) {
    throw new Error("not a table");
  }
  if (typeof record.id !== "string" || !ID.test(record.id)) {
    throw new Error("the ID is not 8 base32 characters");
  }
  if (!isCount(record.epoch) || !isCount(record.seq)) {
    throw new Error("epoch or seq is not a count");
  }
  // The seq grows only after a settled cast (as CatchDB.CheckRecord checks): a higher one is made up, and as the
  // newest seq it would replace the owner's real record here. Counted before odd cells are skipped, so a skipped
  // cell does not reject an honest record.
  const { casts, seconds } = rawCasts(record);
  if (record.seq > casts) {
    throw new Error(`seq ${record.seq} is above the record's ${casts} casts`);
  }
  // Part 3: the owner's proof, and no more casting than STEP_SECONDS per step of the seq (research R9).
  if (!PROOF.test(record.proof || "")) {
    throw new Error("the proof is not 16 base32 characters");
  }
  if (seconds > STEP_SECONDS * record.seq) {
    throw new Error(`more casting than ${record.seq} version steps allow`);
  }
  const builds = {};
  const places = new Set();
  for (const [build, cells] of Object.entries(record.builds || {})) {
    if (!BUILD.test(build)) {
      notes.push(`  skipped   ${record.id} build "${build}" (not a game version)`);
      continue;
    }
    builds[build] = {};
    for (const [key, cell] of Object.entries(cells || {})) {
      // One odd cell leaves out that cell, not the record: cells only grow, so the record would stay rejected.
      try {
        if (!PLACE_KEY.test(key)) {
          throw new Error(`place key "${key}" is not "<mapID>:<range>:<cell>"`);
        }
        checkCell(cell, key);
      } catch (error) {
        notes.push(`  skipped   ${record.id} ${error.message}`);
        continue;
      }
      builds[build][key] = cleanCell(cell);
      places.add(key);
    }
  }
  if (places.size > MAX_PLACES_PER_RECORD) {
    throw new Error(`${places.size} places, more than ${MAX_PLACES_PER_RECORD}`);
  }
  const k = checkKnowledge(record.k);
  return { id: record.id, epoch: record.epoch, seq: record.seq, proof: record.proof, builds, ...(k ? { k } : {}) };
}

// --- The problem report r (spec 041, data-model "Validation") ---------------------------------------------------
// The same rules as Core/Data.lua (ns.ReportText, ns.ReportStackLine) and Share.CleanReport (Exchange/Share.lua): a
// report is never a reason to refuse a record; what breaks a rule is dropped. Strings come as their bytes (the
// parser's pseudo-latin1), so a length is a byte count as in the game.

const MAX_REPORT_FORMAT = 1000;
const MAX_REPORT_ITEMS = 16;
const MAX_REPORT_ERRORS = 10;
const MAX_REPORT_ERROR_BYTES = 2048;
const MAX_CONTEXT_BYTES = 64;
const MAX_MESSAGE_BYTES = 160;
const MAX_STACK_LINES = 4;
const MAX_STACK_LINE_BYTES = 80;
const MAX_REPORT_COUNT = 1000000000;
const MAX_IDENTIFIER_BYTES = 40;
const MAX_TEXT_INPUT = 4096;
const MAX_REPORT_ITEMS_SEEN = 256; // the list entries looked at, valid or not (Share.lua)
const MAX_REPORT_ERRORS_SEEN = 30;
const MAX_STACK_LINES_SEEN = 30;
const LUA_SPACE = "[ \\t\\n\\v\\f\\r]"; // Lua's %s; JS's \s also takes 0xa0 and other bytes
const PATH_CHARS = "[A-Za-z0-9_\\-./\\\\]+";
const CHUNK_LINE = new RegExp(`^${LUA_SPACE}*\\[string "@?([^"]*)"\\]:(\\d+)`);
const BRACKET_LINE = new RegExp(`^${LUA_SPACE}*\\[([^\\]"]*\\.lua)\\]:(\\d+)`); // the modern client's [<path>]:<n>
const PATH_LINE = new RegExp(`^${LUA_SPACE}*(${PATH_CHARS}\\.lua):(\\d+)`);

// A path as the report keeps it (Core/Data.lua ReportPath): inside the addon's own folder its path there, the kept
// relative form as it is, anything else null.
function reportPath(path) {
  const unixPath = path.replace(/\\/g, "/");
  if (!unixPath.endsWith(".lua") || unixPath.includes("..")) {
    return null;
  }
  const inAddon = unixPath.match(/AddOns\/([^/]+)\/(.+)$/);
  if (inAddon) {
    return inAddon[1] === ADDON && /^[A-Za-z0-9_\-/.]+$/.test(inAddon[2]) ? inAddon[2] : null;
  }
  if (unixPath.startsWith("Interface/") || !/^[A-Za-z0-9_-]+\/[A-Za-z0-9_\-/.]+$/.test(unixPath)) {
    return null;
  }
  return unixPath;
}

const CLOSING = { "'": "'", '"': '"', "`": "'" };
const LETTERS = /[A-Za-z]+/y;
// An apostrophe of a contraction ("can't", "you're": a letter before it, one or two letters after it) is no quote.
function isApostrophe(text, at) {
  if (text[at] !== "'" || !/[A-Za-z]/.test(text[at - 1] || "")) {
    return false;
  }
  LETTERS.lastIndex = at + 1;
  const suffix = LETTERS.exec(text);
  return suffix !== null && suffix[0].length <= 2;
}

function findQuote(text, chars, from) {
  for (let at = from; at < text.length; at += 1) {
    if (chars.includes(text[at]) && !isApostrophe(text, at)) {
      return at;
    }
  }
  return -1;
}

// One scan from the left in linear time: an opening quote that nothing closes masks the rest of the text.
function maskQuotes(text) {
  // A pair is kept only when it holds an identifier and touches no word on either side; anything else masks through
  // the last quote of the text, an unclosed quote the rest (Core/Data.lua MaskQuotes).
  const last = Math.max(text.lastIndexOf("'"), text.lastIndexOf('"'), text.lastIndexOf("`"));
  const isWord = (char) => /^[A-Za-z0-9_]$/.test(char || "");
  const out = [];
  let from = 0;
  for (;;) {
    const open = findQuote(text, "'\"`", from);
    if (open < 0) {
      break;
    }
    const quote = text[open];
    const close = findQuote(text, CLOSING[quote], open + 1);
    out.push(text.slice(from, open));
    if (close < 0) {
      out.push(`${quote}?`);
      return out.join("");
    }
    const content = text.slice(open + 1, close);
    if (content.length <= MAX_IDENTIFIER_BYTES && /^[A-Za-z_][A-Za-z0-9_.:]*$/.test(content)
      && !isWord(text[open - 1]) && !isWord(text[close + 1])) {
      out.push(text.slice(open, close + 1));
      from = close + 1;
    } else {
      out.push(`${quote}?${CLOSING[quote]}`);
      from = last + 1;
    }
  }
  out.push(text.slice(from));
  return out.join("");
}

// The passes of Core/Data.lua, each linear in the text (a long run of path characters must not cost more).
const PATH_CHAR = /[A-Za-z0-9_\-./\\]/;
const PATH_END = "[^:'\"<>\\]]*";
const PATH_END_AT = new RegExp(PATH_END, "y");
const FOLDER_AT = /[^/\\:'"<>\]]*[/\\]/y;
const NETWORK_PATH = new RegExp(`\\\\\\\\${PATH_END}`, "g");
const DRIVE_PATH = new RegExp(`[A-Za-z]:[/\\\\]${PATH_END}`, "g");
const PATH_RUN = /[A-Za-z0-9_\-./\\]+/g;
const CHUNK_OPEN = '[string "';
const CHUNK_CLOSE = '"]';

function chunkNames(text) {
  const out = [];
  let from = 0;
  for (;;) {
    const open = text.indexOf(CHUNK_OPEN, from);
    const close = open < 0 ? -1 : text.indexOf(CHUNK_CLOSE, open + CHUNK_OPEN.length);
    if (close < 0) {
      break;
    }
    const inner = text.slice(open + CHUNK_OPEN.length, close).replace(/^@/, "");
    out.push(text.slice(from, open), /^[^"]*\.lua$/.test(inner) ? inner : "?");
    from = close + CHUNK_CLOSE.length;
  }
  out.push(text.slice(from));
  return out.join("");
}

function maskAddOns(text) {
  const out = [];
  let from = 0;
  const marker = /AddOns[/\\]/g;
  for (;;) {
    marker.lastIndex = from;
    const found = marker.exec(text);
    if (!found) {
      break;
    }
    const at = found.index;
    let head = at;
    while (head > from && PATH_CHAR.test(text[head - 1])) {
      head -= 1;
    }
    FOLDER_AT.lastIndex = at + 7;
    const folder = (FOLDER_AT.exec(text) || [null])[0];
    out.push(text.slice(from, head));
    if (folder && folder.slice(0, -1) === ADDON) {
      out.push(text.slice(head, at + 7) + folder);
      from = at + 7 + folder.length;
    } else {
      out.push("?");
      PATH_END_AT.lastIndex = at + 7;
      from = at + 7 + PATH_END_AT.exec(text)[0].length;
    }
  }
  out.push(text.slice(from));
  return out.join("");
}

function luaPath(run) {
  const last = run.lastIndexOf(".lua");
  return last < 0 ? run : (reportPath(run.slice(0, last + 4)) ?? "?") + run.slice(last + 4);
}

function clean(text) {
  const named = chunkNames(text.replace(/[^\x20-\x7e]/g, "?"));
  const masked = maskAddOns(named.replace(NETWORK_PATH, "?").replace(DRIVE_PATH, "?")).replace(PATH_RUN, luaPath);
  return maskQuotes(masked).replace(/ +/g, " ");
}

// ns.ReportText: the text cleaned and cut to maxBytes (the cut cleaned once more), or null for a value not a string.
export function reportText(text, maxBytes) {
  if (typeof text !== "string") {
    return null;
  }
  return clean(clean(text.slice(0, MAX_TEXT_INPUT)).slice(0, maxBytes)).slice(0, maxBytes);
}

// ns.ReportStackLine: "<path>.lua:<n>" of a stack line of the addon's own folder whose path starts the line, else null.
export function reportStackLine(line) {
  if (typeof line !== "string") {
    return null;
  }
  const found = line.match(CHUNK_LINE) || line.match(BRACKET_LINE) || line.match(PATH_LINE);
  const place = found && reportPath(found[1]);
  const kept = place && `${place}:${found[2]}`;
  return kept && kept.length <= MAX_STACK_LINE_BYTES ? kept : null;
}

// Lua's ipairs over a list: the values up to the first hole (a list of luaTable has the keys 1, 2, ...).
function luaList(value) {
  if (Array.isArray(value)) {
    const end = value.findIndex((item) => item === null || item === undefined);
    return end < 0 ? value : value.slice(0, end);
  }
  if (typeof value !== "object" || value === null) {
    return [];
  }
  const list = [];
  while (value[list.length + 1] !== undefined && value[list.length + 1] !== null) {
    list.push(value[list.length + 1]);
  }
  return list;
}
const isTable = (value) => typeof value === "object" && value !== null;

function cleanReportEntry(entry) {
  if (!isTable(entry) || !isWhole(entry.n, 1, MAX_REPORT_COUNT)) {
    return null;
  }
  const x = reportText(entry.x, MAX_CONTEXT_BYTES);
  const m = x ? reportText(entry.m, MAX_MESSAGE_BYTES) : null;
  if (!x || !m) {
    return null;
  }
  const s = [];
  for (const line of luaList(isTable(entry.s) ? entry.s : []).slice(0, MAX_STACK_LINES_SEEN)) {
    if (s.length >= MAX_STACK_LINES) {
      break;
    }
    if (typeof line === "string" && line.length <= MAX_STACK_LINE_BYTES
      && /^[A-Za-z0-9_\-/]+\.lua:\d+$/.test(line) && reportStackLine(line) === line) {
      s.push(line);
    }
  }
  return { x, m, ...(s.length ? { s } : {}), n: entry.n };
}

// Share.CleanReport: a fresh copy of what fits the rules, or null when nothing is left.
export function cleanReport(r) {
  if (!isTable(r) || !isWhole(r.v, 1, MAX_REPORT_FORMAT) || typeof r.a !== "string" || r.a.length < 1
    || r.a.length > 32 || /[^A-Za-z0-9.-]/.test(r.a)) {
    return null;
  }
  const seen = new Set();
  for (const id of luaList(isTable(r.u) ? r.u : []).slice(0, MAX_REPORT_ITEMS_SEEN)) {
    if (isWhole(id, 1, MAX_ITEM_ID)) {
      seen.add(id);
    }
  }
  const u = [...seen].sort((a, b) => a - b).slice(0, MAX_REPORT_ITEMS);
  const e = [];
  let budget = MAX_REPORT_ERROR_BYTES;
  for (const entry of luaList(isTable(r.e) ? r.e : []).slice(0, MAX_REPORT_ERRORS_SEEN)) {
    if (e.length >= MAX_REPORT_ERRORS) {
      break;
    }
    const clean = cleanReportEntry(entry);
    if (clean) {
      const bytes = clean.x.length + clean.m.length + (clean.s || []).reduce((sum, line) => sum + line.length, 0);
      if (bytes > budget) {
        break;
      }
      budget -= bytes;
      e.push(clean);
    }
  }
  if (!u.length && !e.length) {
    return null;
  }
  return { v: r.v, a: r.a, ...(u.length ? { u } : {}), ...(e.length ? { e } : {}) };
}

// --- The pool knowledge k (spec 040, data-model "The record's knowledge k") ------------------------------------

// The locales of GameData.Pools.LOCALES and the record's limits (Pools/Knowledge.lua).
const POOL_LOCALES = new Set(["enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN",
  "zhTW"]);
const MAX_K_NAMES = 32;
const MAX_K_POINTS = 200;
const MAX_K_IDS = 8;
const MAX_NAME_BYTES = 64;
const MAX_MAP_ID = 2147483647;

// The kinds of GameData/Pools.lua and GameData/PoolNames.lua, read once (as bytes, like the saved variables).
let kindsCache;
export function poolKinds() {
  if (!kindsCache) {
    const read = (file) => fs.readFileSync(path.join(ROOT, ADDON, file), "latin1");
    kindsCache = readKinds(read("GameData/Pools.lua"), read("GameData/PoolNames.lua"));
  }
  return kindsCache;
}

// A Lua list (an array, or { 1: ..., 2: ... } from luaTable) as an array, or null.
function asList(value) {
  if (Array.isArray(value)) {
    return value;
  }
  if (typeof value !== "object" || value === null) {
    return null;
  }
  const keys = Object.keys(value);
  if (keys.some((key, index) => key !== String(index + 1))) {
    return null;
  }
  return keys.map((key) => value[key]);
}

const isWhole = (value, low, high) => Number.isInteger(value) && value >= low && value <= high;

// At least one whole number as an array, or null (how many are kept is the cleaning's, MAX_K_IDS).
function idList(value) {
  const ids = asList(value);
  return ids && ids.length >= 1 && ids.every((id) => isWhole(id, 1, MAX_MAP_ID)) ? ids : null;
}

// A record's k checked by the client's rules (CatchDB.CheckRecord): throws when its shape is broken (the client refuses
// such a record); else undefined for none, or a copy cleaned as Share.CleanKnowledge cleans it: the object IDs of
// GameData.Pools.ORDER only and at most MAX_K_IDS, an entry left with none dropped, a name of an unknown locale, empty,
// over MAX_NAME_BYTES or with a control character dropped, visits at most 10000, at most MAX_K_NAMES names and
// MAX_K_POINTS points (what a later version may widen is cut, not refused).
export function checkKnowledge(k, kinds = poolKinds()) {
  if (k === undefined || k === null) {
    return undefined;
  }
  if (typeof k !== "object") {
    throw new Error("the pool knowledge is not a table");
  }
  const names = k.n === undefined ? [] : asList(k.n);
  const points = k.s === undefined ? [] : asList(k.s);
  if (!names || !points) {
    throw new Error("the pool knowledge's lists are not lists");
  }
  const known = new Set(kinds.order);
  const keep = (ids) => ids.filter((id) => known.has(id)).slice(0, MAX_K_IDS);
  const out = { n: [], s: [] };
  for (const entry of names) {
    const ids = entry && idList(entry.i);
    if (!ids || typeof entry.l !== "string" || typeof entry.t !== "string" || !isWhole(entry.v, 1, Infinity)) {
      throw new Error("a pool name breaks the rules");
    }
    const kept = keep(ids);
    const readable = POOL_LOCALES.has(entry.l) && entry.t.length >= 1 && entry.t.length <= MAX_NAME_BYTES
      && !/[\x00-\x1f\x7f]/.test(entry.t);
    if (kept.length > 0 && readable && out.n.length < MAX_K_NAMES) {
      out.n.push({ l: entry.l, t: entry.t, i: kept, v: Math.min(entry.v, 10000) });
    }
  }
  for (const entry of points) {
    const ids = entry && idList(entry.i);
    if (!ids || !isWhole(entry.m, 1, MAX_MAP_ID) || !isWhole(entry.x, 0, 10000) || !isWhole(entry.y, 0, 10000)
      || !isWhole(entry.v, 1, Infinity)) {
      throw new Error("a pool point breaks the rules");
    }
    const kept = keep(ids);
    if (kept.length > 0 && out.s.length < MAX_K_POINTS) {
      out.s.push({ m: entry.m, x: entry.x, y: entry.y, i: kept, v: Math.min(entry.v, 10000) });
    }
  }
  return out.n.length > 0 || out.s.length > 0 ? out : undefined;
}

// ns.FoldCase (Core/Data.lua) over a byte string (each character one byte, as luaparse's pseudo-latin1 and the latin1
// reads give them): ASCII capitals, Latin-1 Supplement capitals but the multiplication sign (C3 80-9E but 97) and
// Cyrillic capitals (D0 80-AF), by their UTF-8 bytes.
export function foldCase(text) {
  return text.replace(/[A-Z]/g, (letter) => letter.toLowerCase())
    .replace(/\xc3([\x80-\x9e])/g, (match, second) => (second === "\x97" ? match
      : `\xc3${String.fromCharCode(second.charCodeAt(0) + 32)}`))
    .replace(/\xd0([\x80-\xaf])/g, (match, second) => {
      const byte = second.charCodeAt(0);
      if (byte >= 144 && byte <= 159) {
        return `\xd0${String.fromCharCode(byte + 32)}`;
      }
      return byte >= 160 ? `\xd1${String.fromCharCode(byte - 32)}` : `\xd1${String.fromCharCode(byte + 16)}`;
    });
}

// UTF-8 text (the blocklist's JSON) as a byte string.
const bytesOf = (text) => Buffer.from(String(text), "utf8").toString("latin1");

export const POOL_REPORTERS = 3; // CatchDB/Pools.lua's REPORTERS
const POOL_MERGE_YARDS = 8;

// The author's blocklist (seed/pool-blocklist.json): { names: { locale: [{ name, why }] }, spots: { mapID: [{ x, y,
// why }] } } (x, y in tenths of a percent); names as byte strings, folded for comparing.
function readPoolBlocklist(file) {
  const empty = { names: {}, spots: {} };
  const raw = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : empty;
  const names = {};
  for (const [locale, list] of Object.entries(raw.names || {})) {
    names[locale] = (list || []).map((entry) => bytesOf(typeof entry === "string" ? entry : entry.name));
  }
  const spots = {};
  for (const [mapID, list] of Object.entries(raw.spots || {})) {
    spots[mapID] = (list || []).map((entry) => ({ x: entry.x, y: entry.y }));
  }
  return { names, spots };
}

// The seed's pools table from the contributions' k (data-model "The seed's pools table"): the names and the spots
// (points merged within POOL_MERGE_YARDS on maps of a known size) of POOL_REPORTERS players or more, the blocklist's
// left out; a name the bundled names of its locale give other IDs is left out too. Undefined when all is empty.
export function poolKnowledge(store, blocklist = { names: {}, spots: {} }, kinds = poolKinds()) {
  const groups = new Map(); // locale \n folded \n ids -> { locale, folded, ids, players, texts }
  const points = {}; // mapID -> [{ x, y, ids: Set, players: Set }]
  for (const record of included(store)) {
    const k = record.k;
    for (const entry of k?.n || []) {
      const ids = [...entry.i].sort((a, b) => a - b);
      const folded = foldCase(entry.t);
      const key = `${entry.l}\n${folded}\n${ids.join(",")}`;
      const group = groups.get(key) || { locale: entry.l, folded, ids, players: new Set(), texts: new Map() };
      group.players.add(record.id);
      group.texts.set(entry.t, (group.texts.get(entry.t) || 0) + 1);
      groups.set(key, group);
    }
    for (const entry of k?.s || []) {
      const point = { x: entry.x / 10000, y: entry.y / 10000 };
      const list = (points[entry.m] = points[entry.m] || []);
      let near = list.find((held) => (held.x === point.x && held.y === point.y)
        || yardsBetween(entry.m, held, point) <= POOL_MERGE_YARDS);
      if (!near) {
        near = { ...point, ids: new Set(), players: new Set() };
        list.push(near);
      }
      near.players.add(record.id);
      entry.i.forEach((id) => near.ids.add(id));
    }
  }
  const blockedNames = {};
  for (const [locale, list] of Object.entries(blocklist.names)) {
    blockedNames[locale] = new Set(list.map(foldCase));
  }
  const bundled = {}; // locale -> folded -> sorted IDs text
  for (const [id, byLocale] of Object.entries(kinds.names || {})) {
    for (const [locale, name] of Object.entries(byLocale || {})) {
      const folded = foldCase(name);
      const ids = (bundled[locale] = bundled[locale] || {})[folded] || [];
      bundled[locale][folded] = [...ids, Number(id)].sort((a, b) => a - b);
    }
  }
  const best = new Map(); // locale \n folded -> group
  for (const group of groups.values()) {
    const held = best.get(`${group.locale}\n${group.folded}`);
    const own = bundled[group.locale]?.[group.folded];
    if (group.players.size >= POOL_REPORTERS && !blockedNames[group.locale]?.has(group.folded)
      && (!own || own.join(",") === group.ids.join(","))
      && (!held || group.players.size > held.players.size
        || (group.players.size === held.players.size && group.ids.join(",") < held.ids.join(",")))) {
      best.set(`${group.locale}\n${group.folded}`, group);
    }
  }
  const names = {};
  for (const group of best.values()) {
    // The text most players sent (a tie: the first in code order).
    const text = [...group.texts.entries()].sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1))[0][0];
    (names[group.locale] = names[group.locale] || []).push([text, ...group.ids]);
  }
  for (const list of Object.values(names)) {
    list.sort((a, b) => (foldCase(a[0]) < foldCase(b[0]) ? -1 : 1));
  }
  const spots = {};
  for (const [mapID, list] of Object.entries(points)) {
    const blockedSpots = blocklist.spots[mapID] || [];
    for (const point of list) {
      const mask = [...point.ids].reduce((sum, id) => {
        const index = kinds.order.indexOf(id);
        return index >= 0 ? sum + 2 ** index : sum;
      }, 0);
      const blocked = blockedSpots.some((spot) => yardsBetween(mapID, point, { x: spot.x / 1000, y: spot.y / 1000 })
        <= POOL_MERGE_YARDS);
      if (point.players.size >= POOL_REPORTERS && mask > 0 && !blocked) {
        (spots[mapID] = spots[mapID] || []).push(Math.round(point.x * 1000), Math.round(point.y * 1000), mask);
      }
    }
  }
  const blockedSeed = { names: {}, spots: {} };
  for (const [locale, list] of Object.entries(blocklist.names)) {
    if (list.length > 0) {
      blockedSeed.names[locale] = [...list].sort();
    }
  }
  for (const [mapID, list] of Object.entries(blocklist.spots)) {
    if (list.length > 0) {
      blockedSeed.spots[mapID] = list.flatMap((spot) => [spot.x, spot.y]);
    }
  }
  const empty = (table) => Object.keys(table).length === 0;
  if (empty(names) && empty(spots) && empty(blockedSeed.names) && empty(blockedSeed.spots)) {
    return undefined;
  }
  return { names, spots, blocked: blockedSeed };
}

// A byte string as a Lua string literal: printable ASCII as it is, every other byte a decimal escape (the seed stays
// ASCII, constitution Technical Constraints; the game reads the UTF-8 name back).
function luaString(bytes) {
  let out = "";
  for (const char of bytes) {
    const code = char.charCodeAt(0);
    if (char === "\"" || char === "\\") {
      out += `\\${char}`;
    } else if (code < 32 || code > 126) {
      out += `\\${code}`;
    } else {
      out += char;
    }
  }
  return `"${out}"`;
}

// The lines of the seed's pools table.
function poolLines(pools) {
  const lines = ["  pools = {", "    names = {"];
  for (const locale of Object.keys(pools.names).sort()) {
    lines.push(`      ${locale} = {`);
    for (const [text, ...ids] of pools.names[locale]) {
      lines.push(...wrap("        {", [luaString(text), ...ids.map(String)], "          ", " },"));
    }
    lines.push("      },");
  }
  lines.push("    },", "    spots = {");
  for (const mapID of Object.keys(pools.spots).sort(byNumber)) {
    lines.push(...wrap(`      [${mapID}] = {`, pools.spots[mapID].map(String), "        ", " },"));
  }
  lines.push("    },", "    blocked = {", "      names = {");
  for (const locale of Object.keys(pools.blocked.names).sort()) {
    lines.push(...wrap(`        ${locale} = {`, pools.blocked.names[locale].map(luaString), "          ", " },"));
  }
  lines.push("      },", "      spots = {");
  for (const mapID of Object.keys(pools.blocked.spots).sort(byNumber)) {
    lines.push(...wrap(`        [${mapID}] = {`, pools.blocked.spots[mapID].map(String), "          ", " },"));
  }
  lines.push("      },", "    },", "  },");
  return lines;
}

// The seed's pools table (spec 040), optional: an older seed has none.
function poolProblems(pools) {
  if (pools === undefined) {
    return [];
  }
  if (typeof pools !== "object" || pools === null) {
    return ["ns.SeedData.pools is not a table"];
  }
  const problems = [];
  for (const [locale, list] of Object.entries(pools.names || {})) {
    for (const entry of Object.values(list || {})) {
      const values = entry && typeof entry === "object" ? Object.values(entry) : [];
      if (!POOL_LOCALES.has(locale) || typeof values[0] !== "string" || values.length < 2
        || values.slice(1).some((id) => !Number.isInteger(id))) {
        problems.push(`pools.names.${locale} holds an entry that is not { "<name>", objectID, ... }`);
      }
    }
  }
  for (const [mapID, flat] of Object.entries(pools.spots || {})) {
    const values = flat && typeof flat === "object" ? Object.values(flat) : [];
    if (!/^\d+$/.test(mapID) || values.length % 3 !== 0 || values.some((value) => !Number.isInteger(value))) {
      problems.push(`pools.spots[${mapID}] is not { x, y, mask, ... }`);
    }
  }
  const blocked = pools.blocked || {};
  for (const [mapID, flat] of Object.entries(blocked.spots || {})) {
    const values = flat && typeof flat === "object" ? Object.values(flat) : [];
    if (values.length % 2 !== 0 || values.some((value) => !Number.isInteger(value))) {
      problems.push(`pools.blocked.spots[${mapID}] is not { x, y, ... }`);
    }
  }
  return problems;
}

// --pool-check: the bundled spots (GameData/PoolSpots.lua) against a ForeverTDB export, lines "objectID,uiMapID,x,y"
// (x and y in percent): a bundled spot with no export point within 8 yards, an export point of a kind of
// GameData.Pools with no bundled spot within 8 yards, and a matched spot whose kinds lack the export's kind. The GPL
// data is read for this check only; nothing is written.
const CHECK_YARDS = 8; // the bundled spots' rounding (tenths of a percent) moves a spot up to about 6 yards

export function poolCheckReport(exportText, spotsText, kinds = poolKinds()) {
  let spotsTable = null;
  for (const node of parseLua(spotsText).body) {
    const variable = node.type === "AssignmentStatement" && node.variables[0];
    if (variable && variable.type === "MemberExpression" && variable.identifier.name === "PoolSpots") {
      spotsTable = luaTable(node.init[0]);
    }
  }
  const bundled = [];
  for (const [mapID, flat] of Object.entries(spotsTable || {})) {
    const values = Object.values(flat);
    for (let i = 0; i + 2 < values.length; i += 3) {
      bundled.push({ mapID, x: values[i] / 1000, y: values[i + 1] / 1000, mask: values[i + 2], matched: false });
    }
  }
  const lines = [];
  let points = 0;
  for (const line of exportText.split(/\r?\n/)) {
    const parts = line.split(",").map((part) => part.trim());
    const [id, mapID, x, y] = [Number(parts[0]), parts[1], Number(parts[2]) / 100, Number(parts[3]) / 100];
    const index = kinds.order.indexOf(id);
    if (parts.length < 4 || index < 0 || !Number.isFinite(x) || !Number.isFinite(y)) {
      continue;
    }
    points += 1;
    const point = { x, y };
    const spot = bundled.find((held) => held.mapID === mapID && yardsBetween(mapID, held, point) <= CHECK_YARDS);
    if (!spot) {
      lines.push(`  missing   map ${mapID} (${(x * 100).toFixed(1)}, ${(y * 100).toFixed(1)}): ${id}`);
      continue;
    }
    spot.matched = true;
    if (Math.floor(spot.mask / 2 ** index) % 2 !== 1) {
      lines.push(`  kind      map ${mapID} (${(x * 100).toFixed(1)}, ${(y * 100).toFixed(1)}): ${id} not in the mask`);
    }
  }
  for (const spot of bundled.filter((held) => !held.matched)) {
    lines.push(`  extra     map ${spot.mapID} (${(spot.x * 100).toFixed(1)}, ${(spot.y * 100).toFixed(1)}): `
      + "no export point within 8 yards");
  }
  return [`Pool check: ${points} export point(s), ${bundled.length} bundled spot(s), ${lines.length} difference(s)`,
    ...lines];
}

// --- Sums ------------------------------------------------------------------------------------------------------

function compareBuilds(a, b) {
  const x = a.split(".").map(Number);
  const y = b.split(".").map(Number);
  for (let i = 0; i < 3; i += 1) {
    if (x[i] !== y[i]) {
      return x[i] - y[i];
    }
  }
  return 0;
}

function addItems(target, items) {
  for (const [itemID, entry] of Object.entries(items || {})) {
    const total = target[itemID] || [0, 0];
    total[0] += entry["1"];
    total[1] += entry["2"];
    target[itemID] = total;
  }
}

// The weight factor of each contributor at a cell (research R7 of part 3): from WEIGHT_FROM contributors on, the
// largest are capped one by one at T, WEIGHT_SHARE of the weighted total; at most four are capped (the fifth is never
// above the rest).
// totals: contributor ID -> what it is capped by at the cell (catches, or casts for the miss rate). players: the
// contributors who caught something there; as in the views (CatchDB.lua) only they count toward WEIGHT_FROM.
function weightFactors(totals, players) {
  const factors = new Map();
  if (players < WEIGHT_FROM) {
    return factors;
  }
  const list = [...totals.entries()].filter(([, c]) => c > 0)
    .sort((a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : 1));
  const shares = 1 / WEIGHT_SHARE;
  let rest = list.reduce((sum, [, c]) => sum + c, 0);
  let cap = rest * WEIGHT_SHARE;
  let capped = 0;
  for (const [, c] of list) {
    if (c <= cap) {
      break;
    }
    capped += 1;
    rest -= c;
    cap = rest / (shares - capped);
  }
  for (const [id, c] of list) {
    if (c > cap) {
      factors.set(id, cap / c);
    }
  }
  return factors;
}

function scaleItems(items, factor, catches) {
  const out = {};
  for (const [itemID, entry] of Object.entries(items || {})) {
    const withItem = Math.min(Math.round(entry["1"] * factor), catches);
    if (withItem > 0) {
      out[itemID] = { 1: withItem, 2: Math.min(Math.max(Math.round(entry["2"] * factor), withItem),
        MAX_PIECES * withItem) };
    }
  }
  return out;
}

// A cell scaled by weight factors (the catches and items by `factor`, the misses by `missFactor`, the one of the
// casts), rounded and still within the cell rules. Positions are summed per cast, so they go with the casts.
// With bonus parts (spec 020, research R15) each part and the rest (the cell minus the parts) are scaled alone and the
// cell's c, m and i are built as their sum: no part exceeds the totals after rounding, the rest never goes negative,
// and an item whose catches all lie in parts keeps that (its tag from the data survives the seed). A pool part beside
// them is scaled after the cell (scalePoolBeside).
function scaleBonusCell(cell, factor, missFactor) {
  const sumItems = (target, items) => {
    for (const [itemID, entry] of Object.entries(items)) {
      const total = target[itemID] || { 1: 0, 2: 0 };
      target[itemID] = { 1: total["1"] + entry["1"], 2: total["2"] + entry["2"] };
    }
  };
  const q = {};
  const i = {};
  let partCatches = 0;
  let partMisses = 0;
  let partCut = 0;
  let c = 0;
  let m = 0;
  let u = 0; // the casts cut short (spec 032), scaled with the misses and never above them
  for (const [mask, part] of Object.entries(cell.q)) {
    const pc = Math.round(part.c * factor);
    const pm = Math.round(part.m * missFactor);
    const pu = Math.min(Math.round((part.u || 0) * missFactor), pm);
    const scaledPart = { c: pc, m: pm, ...(pu > 0 ? { u: pu } : {}), i: scaleItems(part.i, factor, pc) };
    q[mask] = scaledPart;
    partCatches += part.c;
    partMisses += part.m;
    partCut += part.u || 0;
    c += scaledPart.c;
    m += scaledPart.m;
    u += pu;
    sumItems(i, scaledPart.i);
  }
  const restCatches = Math.round((cell.c - partCatches) * factor);
  const restMisses = Math.round((cell.m - partMisses) * missFactor);
  c += restCatches;
  m += restMisses;
  u += Math.min(Math.round(((cell.u || 0) - partCut) * missFactor), restMisses);
  sumItems(i, scaleItems(restItems(cell), factor, restCatches));
  return { c, m, u, i, q };
}

// The Luremaster part l scaled with its cell (spec 028): catches within the scaled cell's, extra catches within the
// rank's, pieces at least the catches and at most MAX_PIECES per catch; an item scaled to no piece leaves.
function scaleTalent(l, factor, cellCatches) {
  const out = {};
  let left = cellCatches; // the ranks together hold the cell's catches at most, also after rounding
  for (const [rank, part] of Object.entries(l)) {
    const c = Math.min(Math.round(part.c * factor), left);
    left -= c;
    const i = {};
    for (const [itemID, entry] of Object.entries(part.i || {})) {
      const extra = Math.min(Math.round(entry["1"] * factor), c);
      const pieces = Math.min(Math.max(Math.round(entry["2"] * factor), extra), MAX_PIECES * c);
      if (pieces >= 1) {
        i[itemID] = { 1: extra, 2: pieces };
      }
    }
    out[rank] = { c, i };
  }
  return out;
}

// The pool part's misses and cut casts scaled with the cell's (spec 040, research R18), within the scaled cell's m and
// u: p.m <= m, and u - (m - p.m) <= p.u <= min(u, p.m), so open water's cut casts stay within its misses. A part of
// an older build (no m) keeps none.
function scalePoolMisses(pool, missFactor, m, u) {
  if (pool.m === undefined) {
    return {};
  }
  const pm = Math.min(Math.round(pool.m * missFactor), m);
  const pu = Math.min(Math.max(Math.round((pool.u || 0) * missFactor), u - (m - pm)), u, pm);
  return { m: pm, ...(pu > 0 ? { u: pu } : {}) };
}

// The pool part of a cell whose c and i were scaled without it (the bonus branch), clamped to the scaled cell so that
// both the part and open water (the cell minus the part) keep the item rules (checkCell, research R18): p.c leaves
// open water room for every item only open water holds; each item's catches and pieces lie between what open water
// and the part can hold.
function scalePoolBeside(pool, scaled, factor, missFactor) {
  const inPool = pool.i || {};
  let openOnly = 0;
  for (const [itemID, entry] of Object.entries(scaled.i)) {
    if (!inPool[itemID]) {
      openOnly = Math.max(openOnly, entry["1"]);
    }
  }
  const pc = Math.max(0, Math.min(Math.round(pool.c * factor), scaled.c - openOnly));
  const i = {};
  for (const [itemID, entry] of Object.entries(inPool)) {
    const cell = scaled.i[itemID] || { 1: 0, 2: 0 };
    const p1 = Math.min(Math.max(Math.round(entry["1"] * factor), cell["1"] - (scaled.c - pc)), cell["1"], pc);
    const low = Math.max(p1, cell["2"] - MAX_PIECES * (cell["1"] - p1));
    const high = Math.min(MAX_PIECES * p1, cell["2"] - (cell["1"] - p1));
    const p2 = Math.min(Math.max(Math.round(entry["2"] * factor), low), high);
    if (p1 > 0 || p2 > 0) {
      i[itemID] = { 1: p1, 2: p2 };
    }
  }
  return { c: pc, ...scalePoolMisses(pool, missFactor, scaled.m, scaled.u || 0), i };
}

function scaleCell(cell, factor, missFactor = factor) {
  const bonus = cell.q ? scaleBonusCell(cell, factor, missFactor) : null;
  const c = bonus ? bonus.c : Math.round(cell.c * factor);
  const m = bonus ? bonus.m : Math.round(cell.m * missFactor);
  // t goes with the catches (the best places' pace is catches over t, spec 024), never below one second a cast.
  const scaled = { c, m, t: Math.max(Math.round(cell.t * factor), c + m) };
  // The casts cut short (spec 032) go with the misses and stay within them; none is written when 0.
  const u = bonus ? bonus.u : Math.min(Math.round((cell.u || 0) * missFactor), m);
  if (u > 0) {
    scaled.u = u;
  }
  if (bonus) {
    scaled.i = bonus.i;
    scaled.q = bonus.q;
  } else if (!cell.p) {
    scaled.i = scaleItems(cell.i, factor, c);
  } else {
    // The pool part and open water are scaled apart and i is their sum, so open water keeps the cell rules after
    // rounding (checkCell): rounding c, p.c and i on their own can leave more open catches of an item than of all.
    const poolCatches = Math.min(Math.round(cell.p.c * factor), c);
    scaled.p = { c: poolCatches, ...scalePoolMisses(cell.p, missFactor, m, u),
      i: scaleItems(cell.p.i, factor, poolCatches) };
    scaled.i = Object.fromEntries(Object.entries(scaled.p.i).map(([itemID, e]) => [itemID, { 1: e["1"], 2: e["2"] }]));
    for (const [itemID, entry] of Object.entries(scaleItems(openItems(cell), factor, c - poolCatches))) {
      const pool = scaled.i[itemID] || { 1: 0, 2: 0 };
      scaled.i[itemID] = { 1: pool["1"] + entry["1"], 2: pool["2"] + entry["2"] };
    }
  }
  if (bonus && cell.p) {
    scaled.p = scalePoolBeside(cell.p, scaled, factor, missFactor);
  }
  if (cell.px !== undefined) {
    const casts = cell.c + cell.m;
    const ratio = missFactor === factor || casts === 0 ? factor : (c + m) / casts;
    scaled.px = Math.min(Math.round(cell.px * ratio), 1000 * (c + m));
    scaled.py = Math.min(Math.round(cell.py * ratio), 1000 * (c + m));
  }
  if (cell.a) {
    // Casts per subzone go with the casts; rounding up must not give more than the scaled casts.
    const a = {};
    let total = 0;
    for (const [areaID, count] of Object.entries(cell.a)) {
      a[areaID] = Math.round(count * missFactor);
      total += a[areaID];
    }
    for (const [areaID] of Object.entries(a).sort((x, y) => y[1] - x[1] || Number(x[0]) - Number(y[0]))) {
      const cut = Math.min(a[areaID], total - (c + m));
      if (cut <= 0) {
        break;
      }
      a[areaID] -= cut;
      total -= cut;
    }
    scaled.a = Object.fromEntries(Object.entries(a).filter(([, count]) => count > 0));
  }
  if (cell.l) {
    scaled.l = scaleTalent(cell.l, factor, c);
  }
  return scaled;
}

// The stored contributions the author has not blocked (FR-019): only they reach the outlier report.
function unblocked(store) {
  return Object.values(store.contributions).filter((record) => store.blocked[record.id] === undefined);
}

// The stored contributions that reach the seed (its sums, absorbed and proofs): not blocked, and not of a disputed
// unit, whose stored version may be the made-up one (absorbed at its seq would make clients delete the owner's copies,
// its proof would make them refuse the owner's versions and blame whoever relays them).
function included(store) {
  return unblocked(store).filter((record) => store.disputed[`${record.id}@${record.epoch}`] === undefined);
}

function sumContributions(store) {
  const entries = {}; // place key -> { id, cell } of every contribution there (an ID may have several epochs)
  for (const record of included(store)) {
    for (const [build, buildCells] of Object.entries(record.builds)) {
      for (const [key, cell] of Object.entries(buildCells)) {
        const mapID = key.match(PLACE_KEY)[1];
        const reset = store.resets[mapID];
        if (reset && compareBuilds(build, reset) < 0) {
          continue;
        }
        (entries[key] = entries[key] || []).push({ id: record.id, cell });
      }
    }
  }
  const cells = {};
  for (const [key, list] of Object.entries(entries)) {
    const totals = new Map();
    const casts = new Map();
    for (const { id, cell } of list) {
      totals.set(id, (totals.get(id) || 0) + cell.c);
      casts.set(id, (casts.get(id) || 0) + cell.c + cell.m);
    }
    const players = [...totals.values()].filter((c) => c > 0).length;
    const factors = weightFactors(totals, players);
    const castFactors = weightFactors(casts, players);
    // k: the contributors who caught something there, as the views count players (CatchDB.lua).
    const sum = { c: 0, m: 0, t: 0, k: players, i: {} };
    let cut = 0; // the casts cut short (spec 032), within sum.m: each scaled cell keeps u <= m
    let castCatches = 0; // the catches weighted by casts
    let rawCatches = 0;
    for (const { id, cell: original } of list) {
      const factor = factors.has(id) ? factors.get(id) : 1;
      const castFactor = castFactors.has(id) ? castFactors.get(id) : 1;
      const cell = factor !== 1 || castFactor !== 1 ? scaleCell(original, factor, castFactor) : original;
      // The same factor for both: the rounded catches, so x appears only where the cast weighting differs.
      castCatches += castFactor === factor ? cell.c : original.c * castFactor;
      rawCatches += original.c;
      sum.c += cell.c;
      sum.m += cell.m;
      sum.t += cell.t;
      cut += cell.u || 0;
      if (cell.px !== undefined) {
        sum.px = (sum.px || 0) + cell.px;
        sum.py = (sum.py || 0) + cell.py;
      }
      addItems(sum.i, cell.i);
      if (cell.p) {
        // Misses and cut casts summed only while every pool part has them (an older build's has none, research R17).
        sum.p = sum.p || { c: 0, m: 0, u: 0, i: {} };
        sum.p.c += cell.p.c;
        if (sum.p.m !== undefined && cell.p.m !== undefined) {
          sum.p.m += cell.p.m;
          sum.p.u += cell.p.u || 0;
        } else {
          delete sum.p.m;
          delete sum.p.u;
        }
        addItems(sum.p.i, cell.p.i);
      }
      for (const [areaID, count] of Object.entries(cell.a || {})) {
        sum.a = sum.a || {};
        sum.a[areaID] = (sum.a[areaID] || 0) + count;
      }
      // The camp bonus parts, summed per mask, each with its own players, raw catches and catches weighted by
      // casts (spec 020, research R15): the views read a bonus's players and threshold from them.
      for (const [mask, part] of Object.entries(cell.q || {})) {
        sum.q = sum.q || {};
        const total = sum.q[mask] || { c: 0, m: 0, u: 0, i: {}, players: new Set(), raw: 0, cast: 0 };
        sum.q[mask] = total;
        const raw = original.q[mask];
        total.c += part.c;
        total.m += part.m;
        total.u += part.u || 0;
        addItems(total.i, part.i);
        total.raw += raw.c;
        total.cast += castFactor === factor ? part.c : raw.c * castFactor;
        if (raw.c > 0) {
          total.players.add(id);
        }
      }
      // The Luremaster part (spec 028), summed per rank: the views read it as extras per catch of that rank.
      for (const [rank, part] of Object.entries(cell.l || {})) {
        sum.l = sum.l || {};
        const total = sum.l[rank] || { c: 0, i: {} };
        sum.l[rank] = total;
        total.c += part.c;
        addItems(total.i, part.i);
      }
    }
    if (sum.p && !(sum.p.u > 0)) {
      delete sum.p.u;
    }
    if (sum.q) {
      for (const [mask, total] of Object.entries(sum.q)) {
        const part = { c: total.c, m: total.m, ...(total.u > 0 ? { u: total.u } : {}), k: total.players.size,
          i: total.i };
        if (Math.round(total.cast) !== total.c) {
          part.x = Math.round(total.cast);
        }
        if (total.raw !== total.c) {
          part.r = total.raw;
        }
        sum.q[mask] = part;
      }
    }
    if (sum.a) {
      sum.a = largestAreas(sum.a, MAX_AREAS); // a client keeps at most MAX_AREAS per cell
    }
    if (cut > 0) {
      sum.u = cut;
    }
    // The catches weighted by casts, when they differ from those weighted by catches: the views take the miss rate
    // from x + m (CatchDB.lua), so it is the one weighted by casts, while c gives the chances.
    if (Math.round(castCatches) !== sum.c) {
      sum.x = Math.round(castCatches);
      sum.t = Math.max(sum.t, sum.x + sum.m);
    }
    // The raw catches, when the weights changed them: the views' little-data threshold and catch count read them.
    if (rawCatches !== sum.c) {
      sum.r = rawCatches;
    }
    cells[key] = sum;
  }
  return cells;
}

// --- The contest map (spec 025, research R17) -------------------------------------------------------------------
// The squares of the Stranglethorn Fishing Extravaganza's map: on map 1434, a grid of 50 x 50, each square the
// weighted Speckled Tastyfish of the contest points in it. A contest point is one player's cell on the map whose
// Tastyfish are at least half its catches, at the player's own point; Contest/Map.lua reads it the same way.
export const CONTEST = { map: "1434", grid: 50, item: "19807" }; // grid: Contest/Map.lua's GRID

// The square index (row * grid + col) and the Tastyfish of a cell, or null when it is no contest point.
export function contestPoint(cell) {
  const tasty = cell.i?.[CONTEST.item]?.["1"] || 0;
  const n = cell.c + cell.m;
  if (tasty <= 0 || tasty * 2 < cell.c || cell.px === undefined || cell.py === undefined || n <= 0) {
    return null;
  }
  const x = cell.px / n / 1000;
  const y = cell.py / n / 1000;
  if (!(x >= 0 && x <= 1 && y >= 0 && y <= 1)) {
    return null;
  }
  const col = Math.min(CONTEST.grid - 1, Math.floor(x * CONTEST.grid));
  const row = Math.min(CONTEST.grid - 1, Math.floor(y * CONTEST.grid));
  return { index: row * CONTEST.grid + col, tasty };
}

// The seed's contest table from the contributions it includes (resets honoured): per square the Tastyfish weighted
// by the catalog's cap (from 5 players, none above a fifth of the square), one decimal, and the players.
export function contestSquares(store) {
  const bySquare = new Map(); // index -> Map(contributor ID -> Tastyfish)
  for (const record of included(store)) {
    for (const [build, buildCells] of Object.entries(record.builds)) {
      for (const [key, cell] of Object.entries(buildCells)) {
        const mapID = key.match(PLACE_KEY)[1];
        const reset = store.resets[mapID];
        if (mapID !== CONTEST.map || (reset && compareBuilds(build, reset) < 0)) {
          continue;
        }
        const point = contestPoint(cell);
        if (point) {
          const totals = bySquare.get(point.index) || new Map();
          totals.set(record.id, (totals.get(record.id) || 0) + point.tasty);
          bySquare.set(point.index, totals);
        }
      }
    }
  }
  const squares = {};
  for (const [index, totals] of bySquare) {
    const factors = weightFactors(totals, totals.size);
    let t = 0;
    for (const [id, tasty] of totals) {
      t += tasty * (factors.has(id) ? factors.get(id) : 1);
    }
    t = Math.round(t * 10) / 10;
    if (t > 0) {
      squares[index] = { t, p: totals.size };
    }
  }
  return { map: Number(CONTEST.map), grid: CONTEST.grid, squares };
}

// --- The outlier report (part 3, research R11) ----------------------------------------------------------------
// Contributions whose numbers look odd next to the others at the same places. The author judges; the thresholds
// only point at what to look at.
const FAST_CAST_SECONDS = 3; // casting faster than this per cast on average is not fishing
const FAST_MIN_CASTS = 50;
const SHARE_REST_CATCHES = 100; // the others' catches a cell needs before its item shares are compared
const SHARE_OWN_CATCHES = 50; // the contribution's own catches at that cell
const SHARE_DISTANCE = 0.5; // total variation between the two item shares
const SHARE_MIN_CELLS = 3;
const PIECES_FACTOR = 3; // pieces per catch of an item this many times the others'
const PIECES_MIN_CATCHES = 20;

// Item ID -> share of the item catches in a list of item tables.
function itemShares(itemTables) {
  const counts = {};
  let total = 0;
  for (const items of itemTables) {
    for (const [itemID, entry] of Object.entries(items || {})) {
      counts[itemID] = (counts[itemID] || 0) + entry["1"];
      total += entry["1"];
    }
  }
  return { counts, total };
}

// The item IDs of a cell: its catches' and the Luremaster part's of every rank (spec 028).
function cellItemIDs(cell) {
  const ids = Object.keys(cell.i || {});
  for (const part of Object.values(cell.l || {})) {
    ids.push(...Object.keys((part && part.i) || {}));
  }
  return ids;
}

// An item entry { 1: catches, 2: pieces } whose pieces per catch are PIECES_FACTOR times the others' entries'.
function oddPieces(entry, otherEntries) {
  const otherCatches = otherEntries.reduce((sum, e) => sum + e["1"], 0);
  const otherPieces = otherEntries.reduce((sum, e) => sum + e["2"], 0);
  return entry["1"] >= PIECES_MIN_CATCHES && otherCatches >= PIECES_MIN_CATCHES
    && entry["2"] / entry["1"] >= PIECES_FACTOR * (otherPieces / otherCatches);
}

// The extra pieces of a Luremaster part, all items.
function talentPieces(part) {
  return Object.values(part.i || {}).reduce((sum, entry) => sum + entry["2"], 0);
}

function outlierReport(store, oldItems) {
  const records = unblocked(store);
  const byKey = {}; // place key -> [{ record, cell }]
  const itemOwners = {}; // item ID -> Set of contribution IDs
  for (const record of records) {
    for (const buildCells of Object.values(record.builds)) {
      for (const [key, cell] of Object.entries(buildCells)) {
        (byKey[key] = byKey[key] || []).push({ record, cell });
        for (const itemID of cellItemIDs(cell)) {
          (itemOwners[itemID] = itemOwners[itemID] || new Set()).add(record.id);
        }
      }
    }
  }
  const lines = [];
  for (const record of records) {
    const reasons = [];
    let odd = 0;
    let pieces = false;
    let talentPiecesOdd = false;
    let talentExtras = false;
    const lonely = new Set();
    for (const buildCells of Object.values(record.builds)) {
      for (const [key, cell] of Object.entries(buildCells)) {
        const others = byKey[key].filter((entry) => entry.record !== record);
        const rest = others.reduce((sum, entry) => sum + entry.cell.c, 0);
        if (rest >= SHARE_REST_CATCHES && cell.c >= SHARE_OWN_CATCHES) {
          const mine = itemShares([cell.i]);
          const theirs = itemShares(others.map((entry) => entry.cell.i));
          const ids = new Set([...Object.keys(mine.counts), ...Object.keys(theirs.counts)]);
          let distance = 0;
          for (const itemID of ids) {
            distance += Math.abs((mine.counts[itemID] || 0) / (mine.total || 1)
              - (theirs.counts[itemID] || 0) / (theirs.total || 1));
          }
          if (distance / 2 >= SHARE_DISTANCE) {
            odd += 1;
          }
        }
        // Only where the others fished too: a lone item of a place nobody else fished is just new data. An item only
        // in the Luremaster part counts the others' catches that could have brought an extra (spec 031 review): beside
        // players without the talent, an extra nobody else has is no surprise.
        const talentRest = others.reduce((sum, entry) => sum
          + Object.values(entry.cell.l || {}).reduce((partSum, part) => partSum + part.c, 0), 0);
        for (const itemID of cellItemIDs(cell)) {
          const seen = cell.i && cell.i[itemID] ? rest : talentRest;
          if (itemOwners[itemID].size === 1 && !oldItems.has(itemID) && seen >= SHARE_REST_CATCHES) {
            lonely.add(itemID);
          }
        }
        for (const [itemID, entry] of Object.entries(cell.i || {})) {
          if (oddPieces(entry, others.map((e) => e.cell.i && e.cell.i[itemID]).filter(Boolean))) {
            pieces = true;
          }
        }
        // The Luremaster part (spec 028), against the others' part of the same rank (spec 031): pieces per extra catch
        // of each item, and the extra pieces per catch of the rank. Others without any extra count as one, and only
        // with SHARE_REST_CATCHES could-proc catches: extras where many catches of the others brought none stand out,
        // while a small sample without an extra by chance calls nobody odd.
        for (const [rank, part] of Object.entries(cell.l || {})) {
          const otherParts = others.map((e) => e.cell.l && e.cell.l[rank]).filter(Boolean);
          for (const [itemID, entry] of Object.entries(part.i || {})) {
            if (oddPieces(entry, otherParts.map((p) => p.i && p.i[itemID]).filter(Boolean))) {
              talentPiecesOdd = true;
            }
          }
          const otherCatches = otherParts.reduce((sum, p) => sum + p.c, 0);
          const sumExtras = otherParts.reduce((sum, p) => sum + talentPieces(p), 0);
          const otherExtras = Math.max(1, sumExtras);
          const enough = sumExtras > 0 ? PIECES_MIN_CATCHES : SHARE_REST_CATCHES;
          if (part.c >= PIECES_MIN_CATCHES && otherCatches >= enough
            && talentPieces(part) / part.c >= PIECES_FACTOR * (otherExtras / otherCatches)) {
            talentExtras = true;
          }
        }
      }
    }
    const { casts, seconds } = rawCasts(record);
    if (casts >= FAST_MIN_CASTS && seconds / casts < FAST_CAST_SECONDS) {
      reasons.push(`casts every ${(seconds / casts).toFixed(1)} s on average`);
    }
    if (odd >= SHARE_MIN_CELLS) {
      reasons.push(`item shares unlike the others' at ${odd} cells`);
    }
    if (lonely.size > 0) {
      reasons.push(`items nobody else reports: ${[...lonely].sort(byNumber).join(", ")}`);
    }
    if (pieces) {
      reasons.push(`pieces per catch ${PIECES_FACTOR} times the others'`);
    }
    if (talentPiecesOdd) {
      reasons.push(`pieces per Luremaster extra fish ${PIECES_FACTOR} times the others'`);
    }
    if (talentExtras) {
      reasons.push(`extra pieces per catch ${PIECES_FACTOR} times the others'`);
    }
    if (reasons.length > 0) {
      lines.push(`  outlier   ${record.id}@${record.epoch}: ${reasons.join("; ")}`);
    }
  }
  if (lines.length > 0) {
    lines.push('  block one with: npm run harvest -- --block <id> "why"');
  }
  return lines;
}

// --- Writing SeedData.lua --------------------------------------------------------------------------------------

const byNumber = (a, b) => Number(a) - Number(b);

// --- The problem reports (spec 041, research R8, contracts/harvest-report.md) ----------------------------------

const CANDIDATE_PLAYERS = 3; // contributions behind an unanswered item before it is a candidate for the bundled list
const CURRENT_VERSIONS = 2; // the newest addon versions among the reports; the others are "older"

// The section "Problem reports": the run's reports (the newest unit of each contribution ID in the input), without
// blocked IDs and disputed units. One contribution counts once per item and per error group.
export function problemReport(store, reports) {
  const list = [];
  for (const [id, { epoch, r }] of reports) {
    if (r && store.blocked[id] === undefined && store.disputed[`${id}@${epoch}`] === undefined) {
      list.push({ id, r });
    }
  }
  if (!list.length) {
    return [];
  }
  const current = [...new Set(list.map(({ r }) => r.a).filter((version) => BUILD.test(version)))]
    .sort((a, b) => compareBuilds(b, a)).slice(0, CURRENT_VERSIONS);
  const perVersion = new Map(current.map((version) => [version, 0]));
  const items = new Map(); // item ID -> Set of contribution IDs (current versions)
  const groups = new Map(current.map((version) => [version, new Map()])); // version -> key -> group
  const older = { contributions: 0, entries: 0, items: new Set() };
  for (const { id, r } of list) {
    if (!perVersion.has(r.a)) {
      older.contributions += 1;
      older.entries += (r.e || []).length;
      (r.u || []).forEach((itemID) => older.items.add(itemID));
      continue;
    }
    perVersion.set(r.a, perVersion.get(r.a) + 1);
    for (const itemID of r.u || []) {
      (items.get(itemID) || items.set(itemID, new Set()).get(itemID)).add(id);
    }
    const byKey = groups.get(r.a);
    for (const entry of r.e || []) {
      const key = [entry.x, entry.m, (entry.s || [])[0] || ""].join("\n");
      const group = byKey.get(key) || byKey.set(key, { entry, ids: new Set(), count: 0 }).get(key);
      group.ids.add(id);
      group.count += entry.n;
    }
  }
  const counts = current.map((version) => `${version}: ${perVersion.get(version)}`);
  if (older.contributions) {
    counts.push(`older: ${older.contributions}`);
  }
  const lines = [`Problem reports: ${list.length} contribution(s) (${counts.join(", ")})`];
  if (items.size) {
    lines.push(`  Auction items the house did not answer (${current.join(", ")}):`);
    const sorted = [...items].sort(([a, x], [b, y]) => y.size - x.size || a - b);
    for (const [itemID, ids] of sorted) {
      const mark = ids.size >= CANDIDATE_PLAYERS ? "   candidate for GameData/AuctionUnanswered.lua" : "";
      lines.push(`    ${String(itemID).padEnd(8)}${ids.size} player(s)${mark}`);
    }
  }
  for (const version of current) {
    const sorted = [...groups.get(version).values()].sort((a, b) => b.ids.size - a.ids.size || b.count - a.count);
    if (!sorted.length) {
      continue;
    }
    lines.push(`  Errors of ${version}:`);
    for (const { entry, ids, count } of sorted) {
      lines.push(`    ${ids.size} player(s), ${`${count}x`.padEnd(4)} ${entry.x}  ${entry.m}`);
      if (entry.s) {
        lines.push(`        at ${entry.s.join(" < ")}`);
      }
    }
  }
  if (older.contributions) {
    lines.push(`  Older versions: ${older.entries} error entries from ${older.contributions} contribution(s), `
      + `${older.items.size} auction item(s)`);
  }
  return lines;
}

// --- The patch report (spec 041, research R9) --------------------------------------------------------------------
// The thresholds were set against the noise of random splits of the players of a map (research R9); tune them here.
const PATCH_PLACE_BEFORE = 100; // catches a place needs before the newest game version to be compared
const PATCH_PLACE_AFTER = 50; // and under it
const PATCH_SCORE = 0.4; // the map's catch-weighted mean of the places' total variation
const PATCH_MAP_AFTER = 200; // catches after over the compared places
const PATCH_PLAYERS = 3; // contributions with catches after over the compared places
const PATCH_NEW_CATCHES = 10; // catches after of an item the map never had before
const PATCH_NEW_PLAYERS = 3; // contributions behind them
const PATCH_NEW_BEFORE = 2000; // catches before on the map, so an item missing before is not just rare

const itemCatches = (entry) => (isTable(entry) ? Number(entry["1"]) || 0 : 0); // as checkItems reads it

// Total variation distance between two item -> catches tables.
function shareDistance(a, b) {
  const totalA = Object.values(a).reduce((sum, n) => sum + n, 0);
  const totalB = Object.values(b).reduce((sum, n) => sum + n, 0);
  if (!totalA || !totalB) {
    return 0;
  }
  let distance = 0;
  for (const itemID of new Set([...Object.keys(a), ...Object.keys(b)])) {
    distance += Math.abs((a[itemID] || 0) / totalA - (b[itemID] || 0) / totalB);
  }
  return distance / 2;
}

// The section "Patch report": the maps whose catch the newest game version changed, from the included contributions;
// nothing while they hold one game version. A map reset to the newest version is left out, one reset to an older
// version compares only from its reset on.
export function patchReport(store, newest) {
  const records = included(store);
  const builds = new Set(records.flatMap((record) => Object.keys(record.builds)));
  if (!newest || builds.size < 2) {
    return [];
  }
  const maps = new Map();
  const mapOf = (mapID) => maps.get(mapID) || maps.set(mapID, { places: new Map(), seenBefore: new Set(),
    before: 0, after: 0, afterIDs: new Set(), fresh: new Map() }).get(mapID);
  for (const record of records) {
    for (const [build, buildCells] of Object.entries(record.builds)) {
      for (const [key, cell] of Object.entries(buildCells)) {
        const mapID = key.match(PLACE_KEY)[1];
        const reset = store.resets[mapID];
        if (reset && (compareBuilds(reset, newest) >= 0 || compareBuilds(build, reset) < 0)) {
          continue;
        }
        const after = compareBuilds(build, newest) === 0;
        const map = mapOf(mapID);
        const place = map.places.get(key) || map.places.set(key, { before: {}, after: {}, beforeC: 0, afterC: 0,
          ids: new Set() }).get(key);
        const side = after ? place.after : place.before;
        for (const [itemID, entry] of Object.entries(cell.i || {})) {
          const catches = itemCatches(entry);
          side[itemID] = (side[itemID] || 0) + catches;
          if (!after && catches > 0) {
            map.seenBefore.add(itemID);
          } else if (after && catches > 0) {
            const fresh = map.fresh.get(itemID) || map.fresh.set(itemID, { catches: 0, ids: new Set() }).get(itemID);
            fresh.catches += catches;
            fresh.ids.add(record.id);
          }
        }
        if (after) {
          place.afterC += cell.c;
          map.after += cell.c;
          if (cell.c > 0) {
            place.ids.add(record.id);
            map.afterIDs.add(record.id);
          }
        } else {
          place.beforeC += cell.c;
          map.before += cell.c;
        }
      }
    }
  }
  const listed = [];
  for (const [mapID, map] of maps) {
    let weighted = 0;
    let before = 0;
    let after = 0;
    let places = 0;
    const ids = new Set();
    for (const place of map.places.values()) {
      if (place.beforeC >= PATCH_PLACE_BEFORE && place.afterC >= PATCH_PLACE_AFTER) {
        places += 1;
        weighted += shareDistance(place.before, place.after) * place.afterC;
        before += place.beforeC;
        after += place.afterC;
        place.ids.forEach((id) => ids.add(id));
      }
    }
    const score = after ? weighted / after : 0;
    const share = places > 0 && score >= PATCH_SCORE && after >= PATCH_MAP_AFTER && ids.size >= PATCH_PLAYERS;
    const fresh = map.before < PATCH_NEW_BEFORE ? [] : [...map.fresh]
      .filter(([itemID, item]) => !map.seenBefore.has(itemID) && item.catches >= PATCH_NEW_CATCHES
        && item.ids.size >= PATCH_NEW_PLAYERS)
      .sort(([a, x], [b, y]) => y.catches - x.catches || Number(a) - Number(b));
    if (share || fresh.length) {
      listed.push({ mapID, share, score, places, before, after, ids, map, fresh });
    }
  }
  listed.sort((a, b) => Number(b.share) - Number(a.share) || (a.share ? b.score - a.score : 0)
    || Number(a.mapID) - Number(b.mapID));
  const lines = [`Patch report: ${newest} against the earlier game versions (share change >= ${PATCH_SCORE} over `
    + `places of ${PATCH_PLACE_BEFORE} / ${PATCH_PLACE_AFTER} catches,`,
  `  >= ${PATCH_MAP_AFTER} catches and ${PATCH_PLAYERS} contributions after; new items >= ${PATCH_NEW_CATCHES} `
    + `catches from ${PATCH_NEW_PLAYERS} contributions, ${PATCH_NEW_BEFORE} catches before)`];
  if (!listed.length) {
    lines.push("  no map over the thresholds");
  }
  for (const { mapID, share, score, places, before, after, ids, map, fresh } of listed) {
    lines.push(share
      ? `  map ${mapID}: share change ${score.toFixed(2)} over ${places} place(s), ${before} catches before, `
        + `${after} after from ${ids.size} contribution(s)`
      : `  map ${mapID}: no share change measured, ${map.before} catches before, ${map.after} after from `
        + `${map.afterIDs.size} contribution(s)`);
    if (fresh.length) {
      lines.push(`    new items: ${fresh.map(([itemID, item]) => `${itemID} (${item.catches} catches)`).join(", ")}`);
    }
    lines.push(`    if the catch changed: npm run harvest -- --reset ${mapID}`);
  }
  return lines;
}

// `open part, part, ... part close` on lines of at most MAX_LINE characters; continuation lines start with
// `indent`. Without parts: `open close` with "{ }" written as "{}".
function wrap(open, parts, indent, close) {
  if (parts.length === 0) {
    return [`${open}${close}`.replace("{ }", "{}")];
  }
  const lines = [];
  let line = open;
  parts.forEach((part, index) => {
    const token = index < parts.length - 1 ? `${part},` : part;
    if (line !== open && line !== indent && `${line} ${token}`.length > MAX_LINE) {
      lines.push(line);
      line = indent + token;
    } else {
      line = line === indent ? indent + token : `${line} ${token}`;
    }
  });
  if (`${line}${close}`.length > MAX_LINE) {
    lines.push(line);
    line = indent + close.trim();
  } else {
    line += close;
  }
  lines.push(line);
  return lines;
}

const entryKey = (entry) => `${entry[0]},${entry[1]}`;

// The different { catches, pieces } entries of every cell's items and of its parts', sorted by both numbers: the list
// P of the seed file. The game then holds one table for all equal entries.
function differentEntries(cells) {
  const entries = new Map();
  for (const cell of Object.values(cells)) {
    for (const part of [cell, cell.p, ...Object.values(cell.q || {}), ...Object.values(cell.l || {})]) {
      for (const entry of Object.values(part?.i || {})) {
        entries.set(entryKey(entry), entry);
      }
    }
  }
  return [...entries.values()].sort((a, b) => a[0] - b[0] || a[1] - b[1]);
}

// places: entryKey -> the entry's place in P.
function cellLines(key, cell, places) {
  const itemParts = (items) => Object.keys(items).sort(byNumber)
    .map((id) => `[${id}] = P[${places.get(entryKey(items[id]))}]`);
  const head = [`c = ${cell.c}`, `m = ${cell.m}`];
  if (cell.u !== undefined && cell.u > 0) {
    head.push(`u = ${cell.u}`); // the casts cut short among the misses (spec 032)
  }
  head.push(`t = ${cell.t}`);
  if (cell.x !== undefined) {
    head.push(`x = ${cell.x}`);
  }
  if (cell.r !== undefined) {
    head.push(`r = ${cell.r}`);
  }
  if (cell.px !== undefined) {
    head.push(`px = ${cell.px}`, `py = ${cell.py}`);
  }
  head.push(`k = ${cell.k}`);
  const lines = wrap(`    ["${key}"] = {`, head, "      ", ",");
  if (cell.a && Object.keys(cell.a).length > 0) {
    lines.push(...wrap("      a = {", Object.keys(cell.a).sort(byNumber).map((id) => `[${id}] = ${cell.a[id]}`),
      "        ", " },"));
  }
  // The parts follow i in the order q, p, l (spec 020, 040, 028); the last one closes the cell.
  const talent = cell.l && Object.keys(cell.l).length > 0;
  const pool = cell.p !== undefined;
  const end = talent ? "," : " },";
  const qEnd = pool ? "," : end;
  if (cell.q) {
    // The camp bonus parts (spec 020), keyed by the mask as a string: q = { ["1"] = { c, m, [x, r,] k, i } }.
    lines.push(...wrap("      i = {", itemParts(cell.i), "        ", " },"));
    lines.push("      q = {");
    for (const mask of Object.keys(cell.q).sort(byNumber)) {
      const part = cell.q[mask];
      const head = [`c = ${part.c}`, `m = ${part.m}`];
      if (part.u !== undefined && part.u > 0) {
        head.push(`u = ${part.u}`);
      }
      if (part.x !== undefined) {
        head.push(`x = ${part.x}`);
      }
      if (part.r !== undefined) {
        head.push(`r = ${part.r}`);
      }
      head.push(`k = ${part.k}`);
      lines.push(...wrap(`        ["${mask}"] = { ${head.join(", ")}, i = {`, itemParts(part.i), "          ",
        " } },"));
    }
    lines.push(`      }${qEnd}`);
  } else {
    lines.push(...wrap("      i = {", itemParts(cell.i), "        ", pool ? " }," : ` }${end}`));
  }
  if (pool) {
    // p = { c, [m, u,] i }: its misses since spec 040, u only above 0.
    const head = [`c = ${cell.p.c}`];
    if (cell.p.m !== undefined) {
      head.push(`m = ${cell.p.m}`);
    }
    if (cell.p.u !== undefined && cell.p.u > 0) {
      head.push(`u = ${cell.p.u}`);
    }
    lines.push(...wrap(`      p = { ${head.join(", ")}, i = {`, itemParts(cell.p.i), "        ", ` } }${end}`));
  }
  if (talent) {
    // l = { ["1"] = { c, i } }, keyed by the rank as a string.
    lines.push("      l = {");
    for (const rank of Object.keys(cell.l).sort(byNumber)) {
      const part = cell.l[rank];
      lines.push(...wrap(`        ["${rank}"] = { c = ${part.c}, i = {`, itemParts(part.i), "          ", " } },"));
    }
    lines.push("      } },");
  }
  return lines;
}

// A field of the seed table with one entry per line, or `name = {},` when it is empty.
function block(name, entries) {
  return entries.length > 0 ? [`  ${name} = {`, ...entries, "  },"] : [`  ${name} = {},`];
}

// The text of SeedData.lua (exported for the tests).
export function seedText(seed) {
  const entries = differentEntries(seed.cells);
  const places = new Map(entries.map((entry, index) => [entryKey(entry), index + 1]));
  const lines = [
    "-- Generated by npm run harvest; do not edit.",
    "-- P: every different { catches, pieces } of the cells' items once; an item's entry is P[n].",
    "local _, ns = ...",
    ...wrap("local P = {", entries.map((entry) => `{ ${entry[0]}, ${entry[1]} }`), "  ", " }"),
    "ns.SeedData = {",
    `  epoch = ${seed.epoch},`,
    `  built = "${seed.built}",`,
    `  build = "${seed.build}",`,
    ...block("absorbed", Object.keys(seed.absorbed).sort().flatMap((id) => wrap(`    ["${id}"] = {`,
      Object.keys(seed.absorbed[id]).sort(byNumber).map((epoch) => `[${epoch}] = ${seed.absorbed[id][epoch]}`),
      "      ", " },"))),
    ...block("proofs", Object.keys(seed.proofs || {}).sort().flatMap((id) => wrap(`    ["${id}"] = {`,
      Object.keys(seed.proofs[id]).sort(byNumber).map((epoch) => `[${epoch}] = "${seed.proofs[id][epoch]}"`),
      "      ", " },"))),
    ...block("blocked", Object.keys(seed.blocked || {}).sort().map((id) => `    ["${id}"] = true,`)),
    ...block("resets", Object.keys(seed.resets).sort(byNumber)
      .map((mapID) => `    [${mapID}] = "${seed.resets[mapID]}",`)),
    "  cells = {",
  ];
  for (const key of Object.keys(seed.cells).sort()) {
    lines.push(...cellLines(key, seed.cells[key], places));
  }
  lines.push("  },");
  if (seed.contest) {
    // The contest map (spec 025): one square per line, by index.
    const squares = Object.keys(seed.contest.squares).sort(byNumber)
      .map((index) => `      [${index}] = { t = ${seed.contest.squares[index].t}, p = ${seed.contest.squares[index].p} },`);
    lines.push("  contest = {", `    map = ${seed.contest.map},`, `    grid = ${seed.contest.grid},`,
      ...(squares.length > 0 ? ["    squares = {", ...squares, "    },"] : ["    squares = {},"]), "  },");
  }
  if (seed.pools) {
    lines.push(...poolLines(seed.pools)); // spec 040: names, spots and the author's blocklist
  }
  lines.push("}", "");
  return lines.join("\n");
}

// --- The harvest -----------------------------------------------------------------------------------------------

function accountFiles(dir) {
  if (!dir) {
    return [];
  }
  const accounts = path.resolve(dir, "..", "..", "WTF", "Account");
  if (!fs.existsSync(accounts)) {
    return [];
  }
  return fs.readdirSync(accounts)
    .map((account) => ({ file: path.join(accounts, account, "SavedVariables", "OneKeyFishing.lua"),
      name: `account ${account}` }))
    .filter(({ file }) => fs.existsSync(file));
}

function loadStore(file) {
  if (!fs.existsSync(file)) {
    return { epoch: 0, resets: {}, contributions: {}, blocked: {}, disputed: {} };
  }
  const store = JSON.parse(fs.readFileSync(file, "utf8"));
  return { epoch: store.epoch || 0, resets: store.resets || {}, contributions: store.contributions || {},
    blocked: store.blocked || {}, disputed: store.disputed || {} };
}

// The two files a harvest writes, inside the output folder (the repository by default).
const outputFiles = (outDir) => ({ seedFile: path.join(outDir, ADDON, SEED_FILE),
  storeFile: path.join(outDir, "seed", "contributions.json"),
  poolBlocklistFile: path.join(outDir, "seed", "pool-blocklist.json") });

function writeFile(file, text) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, text);
}

const kb = (bytes) => `${Math.ceil(bytes / 1024)} KB`;

// options: { addonsDir, files, reset, outDir, synthetic, now }; returns { ok, report, bytes }.
export function harvest(options = {}) {
  const outDir = options.outDir || ROOT;
  const now = options.now || new Date();
  const report = [];
  if (options.synthetic) {
    const seed = syntheticSeed(options.synthetic, now);
    const text = seedText(seed);
    writeFile(outputFiles(outDir).seedFile, text);
    report.push(`Wrote ${ADDON}/${SEED_FILE}: synthetic seed of ${Object.keys(seed.cells).length} places, `
      + `${kb(Buffer.byteLength(text))}`);
    report.push(`synthetic seed: do not commit, restore with git checkout ${ADDON}/${SEED_FILE}`);
    return { ok: true, report, bytes: Buffer.byteLength(text) };
  }

  const { seedFile, storeFile, poolBlocklistFile } = outputFiles(outDir);
  const store = loadStore(storeFile);
  const previousText = fs.existsSync(seedFile) ? fs.readFileSync(seedFile, "utf8") : null;
  const previous = previousText && parseSeed(previousText);
  const files = [...accountFiles(options.addonsDir),
    ...(options.files || []).map((file) => ({ file, name: path.basename(file) }))];
  const notes = [];
  const units = new Set(); // every <id>@<epoch> accepted from the input, however often it came
  // The problem reports of this run (spec 041, research R8): contribution ID -> { epoch, seq, r } of its newest unit
  // in the input. Never stored: seed/contributions.json keeps checkRecord's fields only.
  const reports = new Map();
  let read = 0;
  let rejected = 0;
  for (const { file, name } of files) {
    let db;
    try {
      db = readSavedVariables(file);
    } catch (error) {
      rejected += 1;
      notes.push(`  rejected  ${name}: does not parse (${error.message})`);
      continue;
    }
    // The own record (keyed by its ID) and other players' records the client received (keyed by <id>@<epoch>,
    // with a local `seen`): neither the key nor seen matters, checkRecord rebuilds { id, epoch, seq, builds }.
    for (const [key, record] of Object.entries(db?.shared?.records || {})) {
      read += 1;
      try {
        const clean = checkRecord(record, notes);
        const storeKey = `${clean.id}@${clean.epoch}`;
        const stored = store.contributions[storeKey];
        if (!stored || clean.seq > stored.seq) {
          const problem = stored && chainProblem(stored, clean);
          if (problem) {
            store.disputed[storeKey] = name; // not on one chain: either may be made up, the stored one too
            throw new Error(problem);
          }
          store.contributions[storeKey] = clean;
        } else if (versionsSplit(clean, stored)) {
          store.disputed[storeKey] = name;
        }
        units.add(storeKey);
        const held = reports.get(clean.id);
        // The same unit twice: a copy relayed by a client before 041 lost its r, so the copy with one wins.
        const same = held && clean.epoch === held.epoch && clean.seq === held.seq;
        if (!held || clean.epoch > held.epoch || (clean.epoch === held.epoch && clean.seq > held.seq)
          || (same && !held.r)) {
          reports.set(clean.id, { epoch: clean.epoch, seq: clean.seq, r: cleanReport(record.r) });
        }
      } catch (error) {
        rejected += 1;
        notes.push(`  rejected  ${name} ${String(key).slice(0, 4)}...: ${error.message}`);
      }
    }
  }

  const resetNotes = [];
  for (const { id, note } of [].concat(options.block || [])) {
    if (!ID.test(String(id))) {
      return { ok: false, report: [`error: --block needs a contribution ID (8 base32 characters), got "${id}"`] };
    }
    store.blocked[id] = note || "";
    resetNotes.push(`Blocked: ${id}${note ? ` (${note})` : ""}`);
  }
  for (const id of [].concat(options.unblock || [])) {
    if (store.blocked[id] === undefined) {
      return { ok: false, report: [`error: --unblock ${id}: it is not blocked`] };
    }
    delete store.blocked[id];
    resetNotes.push(`Unblocked: ${id}`);
  }
  // The newest game version among the contributions that reach the seed: a blocked or disputed one (maybe made up,
  // with any version number) must not decide the seed's build or where a --reset cuts a map off.
  let newest = null;
  for (const record of included(store)) {
    for (const build of Object.keys(record.builds)) {
      if (!newest || compareBuilds(build, newest) > 0) {
        newest = build;
      }
    }
  }
  for (const mapID of [].concat(options.reset || [])) {
    if (!/^\d+$/.test(String(mapID))) {
      return { ok: false, report: [`error: --reset needs a map ID, got "${mapID}"`] };
    }
    if (!newest) {
      return { ok: false, report: [`error: --reset ${mapID}: no contributions with a game version yet`] };
    }
    store.resets[String(mapID)] = newest;
    resetNotes.push(`Reset: map ${mapID} (data before ${newest} left out)`);
  }

  const cells = sumContributions(store);
  // Every unit summed, with the seq summed: a client keeps a newer seq of it (the rest goes to the next harvest),
  // and deletes the versions up to it.
  const absorbed = {};
  const proofs = {}; // the proof of every absorbed version: a newer one must continue it (research R9 of part 3)
  for (const record of included(store)) {
    absorbed[record.id] = { ...absorbed[record.id], [record.epoch]: record.seq };
    if (PROOF.test(record.proof || "")) {
      proofs[record.id] = { ...proofs[record.id], [record.epoch]: record.proof };
    }
  }
  // The epoch only grows, also when the contributions file was lost while the shipped seed is newer: an epoch that
  // repeated or went back would let clients count their own record next to a seed that already holds it.
  const baseEpoch = Math.max(store.epoch, Number.isInteger(previous?.epoch) ? previous.epoch : 0);
  const seed = { epoch: baseEpoch + 1, built: now.toISOString().slice(0, 10), build: newest || "", absorbed,
    proofs, blocked: Object.fromEntries(Object.keys(store.blocked).map((id) => [id, true])), resets: store.resets,
    cells, contest: contestSquares(store), pools: poolKnowledge(store, readPoolBlocklist(poolBlocklistFile)) };
  const text = seedText(seed);
  const bytes = Buffer.byteLength(text);
  if (/[^\x00-\x7f]/.test(text)) {
    return { ok: false, report: ["error: the seed is not ASCII; nothing was written"], bytes };
  }
  // The same seed as the current file (apart from its epoch and date): nothing to release.
  const unchanged = previous && seedText({ ...seed, epoch: previous.epoch, built: previous.built }) === previousText;

  const oldCells = previous?.cells || {};
  // Items of the catch part and of the Luremaster part (an item may come only as an extra).
  const oldItems = new Set(Object.values(oldCells).flatMap(cellItemIDs));
  const newPlaces = Object.keys(cells).filter((key) => !(key in oldCells)).length;
  const newItems = new Set(Object.values(cells).flatMap(cellItemIDs).filter((id) => !oldItems.has(id))).size;
  report.push(`Harvest: ${files.length} file(s), ${read} record(s) read, ${rejected} rejected`);
  report.push(...notes);
  for (const unit of Object.keys(store.disputed).sort()) {
    report.push(`Disputed: ${unit}: versions that are not on one chain (one is made up); left out of the seed, `
      + "since the version stored may be the made-up one (the owner's next epoch is a new unit)");
  }
  report.push(`Contributions: ${units.size} (each <id>@<epoch> once, its newest seq)`);
  report.push(`New places: ${newPlaces}   New items: ${newItems}   Places in total: ${Object.keys(cells).length}`);
  report.push(...resetNotes);
  report.push(...outlierReport(store, oldItems));
  report.push(...problemReport(store, reports));
  report.push(...patchReport(store, newest));
  if (bytes > MAX_SEED_BYTES) {
    report.push(`error: the seed would be ${kb(bytes)}, more than the 1 MB limit; nothing was written`);
    return { ok: false, report, bytes };
  }
  if (unchanged) {
    writeFile(storeFile, `${JSON.stringify(store, null, 1)}\n`); // newer seqs with the same sums
    report.push(`Nothing new: ${ADDON}/${SEED_FILE} stays at epoch ${previous.epoch}`);
    return { ok: true, report, bytes };
  }
  store.epoch = seed.epoch;
  writeFile(seedFile, text);
  writeFile(storeFile, `${JSON.stringify(store, null, 1)}\n`);
  report.push(`Wrote ${ADDON}/${SEED_FILE}: epoch ${seed.epoch}, ${kb(bytes)}`);
  return { ok: true, report, bytes };
}

// --- A random seed for the load test (V8) ----------------------------------------------------------------------

function syntheticSeed(places, now) {
  let state = 12345;
  const random = (n) => {
    state = (state * 1103515245 + 12345) % 2147483648;
    return state % n;
  };
  const cells = {};
  for (let index = 0; index < places; index += 1) {
    const mapID = 1400 + Math.floor(index / 10);
    const key = `${mapID}:${random(5)}:${random(10)}${random(10)}`;
    const c = 50 + random(2000);
    const m = random(200);
    const items = {};
    let left = c;
    for (let n = 3 + random(6); n > 0 && left > 0; n -= 1) {
      const withItem = n === 1 ? left : 1 + random(left);
      items[6000 + random(900)] = [withItem, withItem + random(withItem)];
      left -= withItem;
    }
    cells[key] = { c, m, t: (c + m) * 12, px: (c + m) * random(1000), py: (c + m) * random(1000), k: 1 + random(20),
      i: items };
  }
  return { epoch: 0, built: now.toISOString().slice(0, 10), build: "1.60.1", absorbed: {}, resets: {}, cells };
}

// --- Command line ----------------------------------------------------------------------------------------------

// The command line as harvest() options ({ files, reset, block, unblock, synthetic }), or { error }.
export function parseArgs(argv) {
  const files = [];
  const reset = [];
  const block = [];
  const unblock = [];
  let synthetic;
  let poolCheck;
  for (let i = 0; i < argv.length; i += 1) {
    if (argv[i] === "--pool-check") {
      poolCheck = argv[++i];
      if (!poolCheck) {
        return { error: "error: --pool-check needs a ForeverTDB export (objectID,uiMapID,x,y)" };
      }
    } else if (argv[i] === "--reset") {
      reset.push(argv[++i]);
    } else if (argv[i] === "--block") {
      const id = argv[++i];
      // The note is the next argument unless it is an option or a saved file (one that exists, or a .lua name).
      const next = argv[i + 1];
      const file = next !== undefined && (next.toLowerCase().endsWith(".lua")
        || (fs.existsSync(next) && fs.statSync(next).isFile()));
      const note = next !== undefined && !next.startsWith("--") && !file ? argv[++i] : "";
      block.push({ id, note });
    } else if (argv[i] === "--unblock") {
      unblock.push(argv[++i]);
    } else if (argv[i] === "--synthetic") {
      synthetic = Number(argv[++i]);
      if (!Number.isInteger(synthetic) || synthetic <= 0) {
        return { error: "error: --synthetic needs a number of places" };
      }
    } else {
      files.push(path.resolve(argv[i]));
    }
  }
  return { files, reset, block, unblock, synthetic, poolCheck };
}

function main(argv) {
  const args = parseArgs(argv);
  if (args.error) {
    console.error(args.error);
    return 1;
  }
  const { files, reset, block, unblock, synthetic, poolCheck } = args;
  if (poolCheck) {
    const report = poolCheckReport(fs.readFileSync(poolCheck, "latin1"),
      fs.readFileSync(path.join(ROOT, ADDON, SPOTS_FILE), "latin1"));
    report.forEach((line) => console.log(line));
    return 0;
  }
  // The accounts come from WOW_ADDONS_DIR; with friends' files only, it may be left unset.
  const dir = synthetic ? null : addonsDir({ optional: files.length > 0 });
  const result = harvest({ addonsDir: dir, files, reset, block, unblock, synthetic });
  for (const line of result.report) {
    (line.startsWith("error") ? console.error : console.log)(line);
  }
  return result.ok ? 0 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  process.exitCode = main(process.argv.slice(2));
}
