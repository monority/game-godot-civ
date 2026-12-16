#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/road`.
 * Appelle `createRoad`, `allRoadCells` et `accessCells` de l'ancien code et
 * ecrit les cas dans godot/tests/fixtures/road_oracle.json.
 *
 * Usage : node tools/godot/gen-road-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

const ROADS = [
  { id: "r1", cells: ["2,0", "1,0"] },
  { id: "r2", cells: ["0,1", "2,0"] },
];

const CREATE_CASES = [
  { id: "r1", cells: ["2,1", "1,2", "1,0", "2,1"] },
  { id: "empty", cells: [] },
  { id: "sorted", cells: ["0,0", "1,0", "2,0"] },
];

const ACCESS_CASES = [
  { name: "no_roads_no_centers", roads: [], centers: [] },
  { name: "single_center_alone", roads: [], centers: [{ x: 3, y: 4 }] },
  { name: "roads_and_center", roads: ROADS, centers: [{ x: -1, y: 0 }] },
  {
    name: "two_centers_overlap",
    roads: [{ id: "r1", cells: ["9,9"] }],
    centers: [
      { x: 0, y: 0 },
      { x: 1, y: 0 },
    ],
  },
];

const toRoads = (items) =>
  Object.fromEntries(items.map((item) => [item.id, item]));

await with_modules(async (load) => {
  const road = await load("/src/domain/road/road.ts");

  const create_cases = CREATE_CASES.map((item) => ({
    id: item.id,
    cells: item.cells,
    expected: normalize(road.createRoad(item.id, item.cells)),
  }));

  const baseRoads = toRoads(ROADS);
  const all_road_cells = {
    roads: ROADS,
    expected: [...road.allRoadCells(baseRoads)].sort(),
  };

  const access_cases = ACCESS_CASES.map((item) => ({
    name: item.name,
    roads: item.roads,
    centers: item.centers,
    expected: [...road.accessCells(toRoads(item.roads), item.centers)].sort(),
  }));

  write_oracle("road", { create_cases, all_road_cells, access_cases });
});
