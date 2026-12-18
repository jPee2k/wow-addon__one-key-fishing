// npm run pool-spots: writes the bundled fishing pool spots OneKeyFishing/GameData/PoolSpots.lua (spec 040, research
// R14) from two MIT-licensed sources, downloaded at a pinned commit into the gitignored static/ folder:
//   npm run pool-spots -- <pfQuest db/objects.lua> <pfQuest commit> <Forever Nodes Data.lua> <Forever Nodes commit>
// Both files are parsed as data (luaparse), never executed; nothing of them is copied. The pool objects of
// GameData.Pools.ORDER are kept, Forever Nodes' kind names become object IDs by the enUS names of
// GameData.PoolNames, the points become tenths of a percent and points within MERGE_YARDS of one map merge into one
// spot (pfQuest's position wins, the kinds join). A point of a kind on a map its zones do not list is dropped and
// printed, so the author can add the map to GameData/Pools.lua (as Riverglades 2548). A rerun after a source's update
// gives a reviewable diff.
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
import { ADDON_DIR, MAX_LINE_LENGTH, fail } from "./addon.mjs";
import { luaTable, parseLua } from "./harvest.mjs";

export const SPOTS_FILE = "GameData/PoolSpots.lua";
export const MERGE_YARDS = 8; // Pools' MERGE_YARDS: one pool, the sources' rounding (up to 7 yards)

// The pool zones: pfQuest's zone (AreaTable ID) -> uiMapID, and each map's size in yards { width (x), height (y) }.
// From the Forever client's DB2 UiMapAssignment (wago.tools, product wowf, build 1.60.1.71427, CSV): width is
// Region_4 - Region_1, height Region_3 - Region_0, as C_Map.GetMapWorldSize gives them.
export const AREA_TO_MAP = {
  17: 1413, 36: 1416, 45: 1417, 130: 1421, 267: 1424, 12: 1429, 38: 1432, 44: 1433, 33: 1434, 40: 1436, 11: 1437,
  148: 1439, 331: 1440, 406: 1442, 405: 1443, 357: 1444, 15: 1445, 440: 1446, 16: 1447, 16591: 2548,
};
export const MAP_YARDS = {
  1413: [10133.33, 6756.25], 1416: [2800, 1866.67], 1417: [3600, 2400], 1421: [4200, 2800], 1424: [3200, 2133.33],
  1429: [3470.83, 2314.58], 1432: [2758.33, 1839.58], 1433: [2170.83, 1447.92], 1434: [6381.25, 4254.17],
  1436: [3500, 2333.33], 1437: [4135.42, 2756.25], 1439: [6550, 4366.67], 1440: [5766.67, 3843.75],
  1442: [4883.33, 3256.25], 1443: [4495.83, 2997.92], 1444: [6950, 4633.33], 1445: [5250, 3500], 1446: [6900, 4600],
  1447: [5070.83, 3381.25], 2548: [4850, 3233.33],
};

// The distance in yards of two points { x, y } (map fractions) of one map, or Infinity for a map of unknown size.
export function yardsBetween(mapID, a, b) {
  const size = MAP_YARDS[mapID];
  if (!size) {
    return Infinity;
  }
  return Math.hypot((a.x - b.x) * size[0], (a.y - b.y) * size[1]);
}

// The table assigned to `GameData.<name>` in a GameData file's text, as plain values.
function gameDataTable(text, name) {
  for (const node of parseLua(text).body) {
    const variable = node.type === "AssignmentStatement" && node.variables[0];
    if (variable && variable.type === "MemberExpression" && variable.identifier.name === name
      && node.init[0].type === "TableConstructorExpression") {
      return luaTable(node.init[0]);
    }
  }
  throw new Error(`no GameData.${name} table`);
}

const list = (table) => Object.keys(table || {}).sort((a, b) => a - b).map((key) => table[key]);

// The kinds from the texts of GameData/Pools.lua and GameData/PoolNames.lua: { order: [id], zones: { id: Set },
// byName: { enUS name: [id] }, names: { id: { locale: name } } } (names as bytes when the texts were read as latin1).
export function readKinds(poolsText, namesText) {
  const pools = gameDataTable(poolsText, "Pools");
  const names = gameDataTable(namesText, "PoolNames");
  const order = list(pools.ORDER);
  const zones = {};
  const byName = {};
  for (const id of order) {
    zones[id] = new Set(list(pools.KINDS[id].zones));
    const name = names[id] && names[id].enUS;
    if (name) {
      (byName[name] = byName[name] || []).push(id);
    }
  }
  return { order, zones, byName, names };
}

// Keeps a point when its kind spawns on its map; else adds it to `dropped`. Returns the points kept.
function keep(points, kinds, dropped) {
  return points.filter((point) => {
    if (kinds.zones[point.id] && kinds.zones[point.id].has(point.mapID)) {
      return true;
    }
    dropped.push(point);
    return false;
  });
}

// pfQuest's db/objects.lua: pfDB["objects"]["data"][id].coords = { { x, y, zone, respawn }, ... } (x, y in percent,
// zone an AreaTable ID). Returns { points: [{ source, mapID, x, y, id }], dropped }.
export function pfQuestPoints(text, kinds) {
  let data;
  for (const node of parseLua(text).body) {
    if (node.type === "AssignmentStatement" && node.init[0] && node.init[0].type === "TableConstructorExpression"
      && node.variables[0].type === "IndexExpression" && node.variables[0].index.type === "StringLiteral"
      && /data/.test(node.variables[0].index.raw)) {
      data = node.init[0];
      break;
    }
  }
  if (!data) {
    throw new Error('no pfDB["objects"]["data"] table');
  }
  const wanted = new Set(kinds.order);
  const points = [];
  const dropped = [];
  for (const field of data.fields) {
    const id = field.type === "TableKey" && field.key.type === "NumericLiteral" ? field.key.value : null;
    if (!wanted.has(id)) {
      continue;
    }
    const object = luaTable(field.value);
    for (const coord of list(object.coords)) {
      const [x, y, zone] = list(coord);
      const mapID = AREA_TO_MAP[zone];
      if (!mapID) {
        dropped.push({ source: "pfQuest", mapID: `zone ${zone}`, x: x / 100, y: y / 100, id });
        continue;
      }
      points.push({ source: "pfQuest", mapID, x: x / 100, y: y / 100, id });
    }
  }
  return { points: keep(points, kinds, dropped), dropped };
}

// Forever Nodes' Data.lua: FN.nodes = { { key, kind = "fish", name }, ... } and FN.points[key][uiMapID] = { x, y, ... }
// (map fractions). A fish kind's name stands for the IDs of that enUS name that spawn on the map. Returns { points,
// dropped }.
export function foreverNodesPoints(text, kinds) {
  let nodes;
  let byKey;
  for (const node of parseLua(text).body) {
    const variable = node.type === "AssignmentStatement" && node.variables[0];
    if (variable && variable.type === "MemberExpression" && node.init[0].type === "TableConstructorExpression") {
      if (variable.identifier.name === "nodes") {
        nodes = list(luaTable(node.init[0]));
      } else if (variable.identifier.name === "points") {
        byKey = luaTable(node.init[0]);
      }
    }
  }
  if (!nodes || !byKey) {
    throw new Error("no FN.nodes or FN.points table");
  }
  const points = [];
  const dropped = [];
  for (const node of nodes) {
    if (node.kind !== "fish") {
      continue;
    }
    for (const [mapText, flat] of Object.entries(byKey[node.key] || {})) {
      const mapID = Number(mapText);
      const values = list(flat);
      const ids = (kinds.byName[node.name] || []).filter((id) => kinds.zones[id].has(mapID));
      for (let i = 0; i + 1 < values.length; i += 2) {
        const point = { source: "Forever Nodes", mapID, x: values[i], y: values[i + 1] };
        if (ids.length === 0) {
          dropped.push({ ...point, id: node.name });
        }
        for (const id of ids) {
          points.push({ ...point, id });
        }
      }
    }
  }
  return { points, dropped };
}

// The points merged into spots per map: { [mapID]: [{ x, y, mask }] }, x and y in tenths of a percent. The points
// are taken in the order given (pfQuest's first), so the first point of a spot keeps its position; a later point
// within MERGE_YARDS joins its kind to the spot.
export function mergeSpots(points, kinds) {
  const bit = {};
  kinds.order.forEach((id, index) => { bit[id] = 2 ** index; });
  const spots = {};
  for (const point of points) {
    const mapSpots = spots[point.mapID] = spots[point.mapID] || [];
    const near = mapSpots.find((spot) => yardsBetween(point.mapID, spot, point) <= MERGE_YARDS);
    if (near) {
      near.mask |= bit[point.id];
    } else {
      mapSpots.push({ x: point.x, y: point.y, mask: bit[point.id] });
    }
  }
  const result = {};
  for (const mapID of Object.keys(spots).sort((a, b) => a - b)) {
    result[mapID] = spots[mapID]
      .map((spot) => ({ x: Math.round(spot.x * 1000), y: Math.round(spot.y * 1000), mask: spot.mask }))
      .sort((a, b) => a.x - b.x || a.y - b.y);
  }
  return result;
}

// A license text as Lua comment lines.
const commentLines = (text) => text.trim().split(/\r?\n/).map((line) => (line.trim() ? `-- ${line.trim()}` : "--"));

// The text of GameData/PoolSpots.lua: the header with both MIT notices and the sources' commits, then the spots.
export function spotsText(spots, { pfQuestLicense, pfQuestCommit, foreverNodesLicense, foreverNodesCommit,
  gatherLiteNotice }) {
  const lines = [
    "-- GameData/PoolSpots: the fishing pools' spawn points per map (docs/architecture/game-data.md,",
    "-- specs/040-fishing-pools research R14). Data only: no logic and no L lookup. Written by npm run pool-spots",
    "-- (tools/pool-spots.mjs); do not edit by hand. [uiMapID] = { x, y, mask, ... }: x and y in tenths of a percent",
    "-- of the map (0-1000), mask a bit per index of GameData.Pools.ORDER (the kinds seen at the spot). Points within",
    "-- 8 yards are one spot.",
    "--",
    "-- Converted from the data of two MIT-licensed projects (constitution 1.10.0, Technical Constraints):",
    "-- pfQuest (https://github.com/shagu/pfQuest), db/objects.lua",
    `-- at commit ${pfQuestCommit}:`,
    ...commentLines(pfQuestLicense),
    "--",
    "-- Forever Nodes (https://github.com/LvcidLabs/ForeverNodes), Data.lua",
    `-- at commit ${foreverNodesCommit}:`,
    ...commentLines(foreverNodesLicense),
    "--",
    "-- Forever Nodes' coordinates are converted from GatherLite by Wuild (MIT):",
    ...commentLines(gatherLiteNotice),
    "local _, ns = ...",
    "local GameData = ns.GameData or {}",
    "ns.GameData = GameData",
    "",
    "GameData.PoolSpots = {",
  ];
  for (const [mapID, mapSpots] of Object.entries(spots)) {
    lines.push(`    [${mapID}] = {`);
    let line = "       ";
    for (const spot of mapSpots) {
      const piece = ` ${spot.x}, ${spot.y}, ${spot.mask},`;
      if (line.length + piece.length > MAX_LINE_LENGTH) {
        lines.push(line);
        line = "       ";
      }
      line += piece;
    }
    lines.push(line, "    },");
  }
  lines.push("}", "");
  return lines.join("\n");
}

// GatherLite's notice as Forever Nodes' CREDITS.txt quotes it: from "MIT License - Copyright (c) 2019 Wuild" to the
// end of its permission text.
export function gatherLiteNotice(credits) {
  const start = credits.indexOf("MIT License - Copyright (c) 2019 Wuild");
  const end = credits.indexOf("SOFTWARE.", start);
  if (start < 0 || end < 0) {
    throw new Error("GatherLite's MIT notice not found in CREDITS.txt");
  }
  return credits.slice(start, end + "SOFTWARE.".length).split(/\r?\n/).map((line) => line.trim()).join("\n");
}

function main(args) {
  if (args.length !== 4) {
    fail("usage: npm run pool-spots -- <pfQuest objects.lua> <pfQuest commit> <Forever Nodes Data.lua> "
      + "<Forever Nodes commit> (the files at their commit in static/, each folder with its LICENSE; Forever Nodes' "
      + "with CREDITS.txt)");
  }
  const [pfQuestFile, pfQuestCommit, foreverNodesFile, foreverNodesCommit] = args;
  const read = (file) => fs.readFileSync(file, "latin1");
  const kinds = readKinds(read(path.join(ADDON_DIR, "GameData/Pools.lua")),
    read(path.join(ADDON_DIR, "GameData/PoolNames.lua")));
  const pfQuest = pfQuestPoints(read(pfQuestFile), kinds);
  const foreverNodes = foreverNodesPoints(read(foreverNodesFile), kinds);
  const spots = mergeSpots([...pfQuest.points, ...foreverNodes.points], kinds);
  const text = spotsText(spots, {
    pfQuestLicense: read(path.join(path.dirname(pfQuestFile), "LICENSE")),
    pfQuestCommit,
    foreverNodesLicense: read(path.join(path.dirname(foreverNodesFile), "LICENSE")),
    foreverNodesCommit,
    gatherLiteNotice: gatherLiteNotice(read(path.join(path.dirname(foreverNodesFile), "CREDITS.txt"))),
  });
  fs.writeFileSync(path.join(ADDON_DIR, SPOTS_FILE), text);
  const count = Object.values(spots).reduce((sum, mapSpots) => sum + mapSpots.length, 0);
  console.log(`${SPOTS_FILE}: ${count} spots on ${Object.keys(spots).length} maps (${pfQuest.points.length} pfQuest, `
    + `${foreverNodes.points.length} Forever Nodes points)`);
  const droppedByKind = {};
  for (const point of [...pfQuest.dropped, ...foreverNodes.dropped]) {
    const key = `${point.source}: ${point.id} on ${point.mapID}`;
    droppedByKind[key] = (droppedByKind[key] || 0) + 1;
  }
  for (const [key, count] of Object.entries(droppedByKind)) {
    console.log(`dropped (the kind's zones do not list the map): ${key}, ${count} points`);
  }
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  process.exitCode = main(process.argv.slice(2));
}
