#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/network`.
 * Appelle `isAdjacentToCells` de l'ancien code sur des ensembles de cases et
 * ecrit les cas dans godot/tests/fixtures/network_oracle.json.
 *
 * Usage : node tools/godot/gen-network-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const CASES = [
  { name: "empty", cells: [], x: 0, y: 0 },
  { name: "east", cells: ["1,0"], x: 0, y: 0 },
  { name: "west", cells: ["-1,0"], x: 0, y: 0 },
  { name: "north", cells: ["0,-1"], x: 0, y: 0 },
  { name: "south", cells: ["0,1"], x: 0, y: 0 },
  { name: "diagonal_is_not_adjacent", cells: ["1,1"], x: 0, y: 0 },
  { name: "own_cell_is_not_adjacent", cells: ["0,0"], x: 0, y: 0 },
  { name: "negative_coordinates", cells: ["-4,-7"], x: -3, y: -7 },
];

await with_modules(async (load) => {
  const network = await load("/src/domain/network/network.ts");
  const cases = CASES.map((item) => ({
    name: item.name,
    cells: item.cells,
    x: item.x,
    y: item.y,
    expected: network.isAdjacentToCells(new Set(item.cells), item.x, item.y),
  }));
  write_oracle("network", { cases });
});
