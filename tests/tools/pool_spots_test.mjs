// tools/pool-spots.mjs: small fixtures of pfQuest's and Forever Nodes' formats give the expected
// GameData/PoolSpots.lua (spec 040, research R14). Run by tests/run.mjs (exports `tests`).
import assert from "node:assert/strict";
import {
  foreverNodesPoints, gatherLiteNotice, mergeSpots, pfQuestPoints, readKinds, spotsText, yardsBetween,
} from "../../tools/pool-spots.mjs";

const POOLS = `
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData
GameData.Pools = {
    ORDER = { 180712, 180750, 180751, 180752, 180684 },
    KINDS = {
        [180712] = { items = { [13422] = true }, max = 6, zones = { 1446, 2548 }, sign = 13422 },
        [180750] = { items = { [6358] = true }, max = 6, zones = { 1446 }, sign = 6358 },
        [180751] = { items = { [21228] = true }, max = 4, zones = { 1446 }, sign = 21228 },
        [180752] = { items = { [6359] = true }, max = 6, zones = { 1446 }, sign = 6359 },
        [180684] = { items = { [21153] = true }, max = 6, zones = { 1416, 2548 }, sign = 21153 },
    },
    ONLY = {},
    NOT_POOLS = {},
}
`;
const NAMES = `
GameData.PoolNames = {
    [180712] = { enUS = "Stonescale Eel Swarm" },
    [180750] = { enUS = "Oily Blackmouth School" },
    [180751] = { enUS = "Floating Wreckage" },
    [180752] = { enUS = "Firefin Snapper School" },
    [180684] = { enUS = "Greater Sagefish School" },
}
`;
// pfQuest: x, y in percent, the zone an AreaTable ID (440 Tanaris), the respawn. 180750's second point is in Feralas
// (357), a zone its kind does not list; 99999 is no pool.
const PFQUEST = `
pfDB["objects"]["data"] = {
  [99999] = { ["coords"] = { [1] = { 10, 10, 440, 0 } } },
  [180712] = { ["coords"] = { [1] = { 67.7, 21.0, 440, 180 } } },
  [180750] = { ["coords"] = { [1] = { 67.71, 21.0, 440, 180 }, [2] = { 30, 30, 357, 180 } } },
  [180752] = { ["coords"] = { [1] = { 50, 50, 440, 180 } } },
}
`;
// Forever Nodes: map fractions per uiMapID. The wreckage point lies 3.6 yards from pfQuest's spot; Riverglades 2548
// has the Greater Sagefish; Sagefish School is a name no kind of the fixture has.
const FOREVER_NODES = `
local _, FN = ...
FN.nodes = {
    { key = "peacebloom", kind = "herb", name = "Peacebloom" },
    { key = "floating_wreckage", kind = "fish", name = "Floating Wreckage" },
    { key = "greater_sagefish_school", kind = "fish", name = "Greater Sagefish School" },
    { key = "sagefish_school", kind = "fish", name = "Sagefish School" },
}
FN.points = {
    peacebloom = { [1446] = { 0.1, 0.1 } },
    floating_wreckage = { [1446] = { 0.6775, 0.2105 } },
    greater_sagefish_school = { [2548] = { 0.616, 0.57 } },
    sagefish_school = { [1446] = { 0.2, 0.2 } },
}
`;
const NOTICES = {
  pfQuestLicense: "MIT License\n\nCopyright (c) 2017-2021 Eric Mauser (Shagu)\n\nPermission text.",
  pfQuestCommit: "aaaa",
  foreverNodesLicense: "MIT License\n\nCopyright (c) 2026 Lvcid\n\nPermission text.",
  foreverNodesCommit: "bbbb",
  gatherLiteNotice: "MIT License - Copyright (c) 2019 Wuild\nPermission text. SOFTWARE.",
};

function build() {
  const kinds = readKinds(POOLS, NAMES);
  const pfQuest = pfQuestPoints(PFQUEST, kinds);
  const foreverNodes = foreverNodesPoints(FOREVER_NODES, kinds);
  return { kinds, pfQuest, foreverNodes, spots: mergeSpots([...pfQuest.points, ...foreverNodes.points], kinds) };
}

export const tests = [
  {
    name: "pool-spots: Tanaris's yards put the spike's player 16 yards from the Steamwheedle Port spot",
    fn: () => {
      const yards = yardsBetween(1446, { x: 0.6747, y: 0.2111 }, { x: 0.677, y: 0.21 });
      assert.ok(Math.abs(yards - 16) <= 2, `16 yards within 2 (got ${yards.toFixed(1)})`);
      assert.equal(yardsBetween(9999, { x: 0, y: 0 }, { x: 0, y: 0 }), Infinity, "a map of unknown size");
    },
  },
  {
    name: "pool-spots: the kinds' order, zones and enUS names come from the GameData files",
    fn: () => {
      const kinds = readKinds(POOLS, NAMES);
      assert.deepEqual(kinds.order, [180712, 180750, 180751, 180752, 180684]);
      assert.ok(kinds.zones[180684].has(2548), "Riverglades for the Greater Sagefish");
      assert.deepEqual(kinds.byName["Floating Wreckage"], [180751]);
    },
  },
  {
    name: "pool-spots: pfQuest's pool points per uiMap, a point outside its kind's zones dropped",
    fn: () => {
      const { pfQuest } = build();
      assert.equal(pfQuest.points.length, 3, "three points kept (no pool 99999)");
      assert.deepEqual(pfQuest.points[0], { source: "pfQuest", mapID: 1446, x: 0.677, y: 0.21, id: 180712 });
      assert.equal(pfQuest.dropped.length, 1, "the Feralas point of a kind that lists only Tanaris");
      assert.equal(pfQuest.dropped[0].mapID, 1444);
    },
  },
  {
    name: "pool-spots: Forever Nodes' fish kinds become object IDs by name and map",
    fn: () => {
      const { foreverNodes } = build();
      assert.deepEqual(foreverNodes.points.map((point) => [point.mapID, point.id]), [[1446, 180751], [2548, 180684]]);
      assert.equal(foreverNodes.dropped.length, 1, "Sagefish School: no kind of that name on Tanaris");
    },
  },
  {
    name: "pool-spots: points within 8 yards join, pfQuest's position wins, the kinds' bits join",
    fn: () => {
      const { spots } = build();
      assert.deepEqual(spots, {
        1446: [{ x: 500, y: 500, mask: 8 }, { x: 677, y: 210, mask: 1 + 2 + 4 }],
        2548: [{ x: 616, y: 570, mask: 16 }],
      });
    },
  },
  {
    name: "pool-spots: the written file carries both MIT notices, the commits and lines of at most 120 characters",
    fn: () => {
      const text = spotsText(build().spots, NOTICES);
      assert.ok(text.includes("-- Copyright (c) 2017-2021 Eric Mauser (Shagu)"), "pfQuest's notice");
      assert.ok(text.includes("-- Copyright (c) 2026 Lvcid"), "Forever Nodes' notice");
      assert.ok(text.includes("-- MIT License - Copyright (c) 2019 Wuild"), "GatherLite's notice");
      assert.ok(text.includes("at commit aaaa") && text.includes("at commit bbbb"), "the commits");
      assert.ok(text.includes("    [1446] = {\n        500, 500, 8, 677, 210, 7,\n    },"), "Tanaris's spots");
      assert.ok(text.split("\n").every((line) => line.length <= 120), "line length");
      assert.ok(/^[\x00-\x7f]*$/.test(text), "ASCII");
    },
  },
  {
    name: "pool-spots: GatherLite's notice is cut from Forever Nodes' credits",
    fn: () => {
      const credits = "Forever Nodes bundles third-party work:\n\n    MIT License - Copyright (c) 2019 Wuild\n\n"
        + "    Permission is hereby granted.\n    IN THE\n    SOFTWARE.\n\nLibs\\HereBeDragons by Nevcairiel.";
      assert.equal(gatherLiteNotice(credits),
        "MIT License - Copyright (c) 2019 Wuild\n\nPermission is hereby granted.\nIN THE\nSOFTWARE.");
    },
  },
];
