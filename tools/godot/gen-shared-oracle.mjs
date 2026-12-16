#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/shared` (rng, cells).
 * Lit l'ancien TypeScript par Vite (comme tools/testing/ai-age1.mjs) et ecrit
 * les valeurs de reference dans godot/tests/fixtures/.
 *
 * Usage : node tools/godot/gen-shared-oracle.mjs
 */
import { writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "vite";

const SEEDS = [0, 1, 7, 42, 123456789, 3735928559, 4294967295];
const DRAWS = 8;
const HASH_STRINGS = ["", "NOVA", "nova|1|3,4", "éàü", "😀", "a|b|c", "|herd|10,10|123"];
const CELL_KEYS = ["3,4", "0,0", "-2,7", "12,-3"];
const SORTED_INPUT = ["3,4", "0,0", "-2,7", "12,-3", "3,2", "3,-2"];
const ID_CELLS = [
  { x: 1, y: 2, id: "b" },
  { x: 1, y: 2, id: "a" },
  { x: 1, y: 1, id: "z" },
];
const DIAMONDS = [
  { x: 3, y: 4, reach: 2 },
  { x: 0, y: 0, reach: 1 },
];
const NEIGHBORS = [
  { x: 5, y: 5 },
  { x: 0, y: 0 },
];

const server = await createServer({
  server: { middlewareMode: true },
  appType: "custom",
  logLevel: "error",
});
try {
  const rng = await server.ssrLoadModule("/src/domain/shared/rng.ts");
  const cells = await server.ssrLoadModule("/src/domain/shared/cells.ts");

  // Les flottants sont stockes en entiers exacts (numerateur sur 2^32) : le
  // lecteur JSON de Godot coupe les decimaux vers 15 chiffres.
  const rngOracle = {
    seeds: SEEDS.map((seed) => {
      const next = rng.createRng(seed);
      const numerators = Array.from({ length: DRAWS }, () =>
        Math.round(next() * 4294967296),
      );
      return { seed, numerators };
    }),
    hashes: HASH_STRINGS.map((text) => ({ text, hash: rng.hashString(text) })),
  };

  const cellsOracle = {
    keys: CELL_KEYS.map((key) => {
      const parsed = cells.parseCellKey(key);
      return { key, x: parsed.x, y: parsed.y };
    }),
    sorted: SORTED_INPUT,
    sortedExpected: cells.sortedCellKeys(SORTED_INPUT),
    diamonds: DIAMONDS.map(({ x, y, reach }) => ({
      x,
      y,
      reach,
      cells: cells.diamondCells(x, y, reach),
    })),
    neighbors: NEIGHBORS.map(({ x, y }) => ({ x, y, cells: cells.orthogonalNeighbors(x, y) })),
    idInput: ID_CELLS,
    idOrder: ID_CELLS.slice().sort(cells.compareCellsWithId),
  };

  const dir = new URL("../../godot/tests/fixtures/", import.meta.url);
  mkdirSync(dir, { recursive: true });
  writeFileSync(new URL("rng_oracle.json", dir), JSON.stringify(rngOracle, null, 2) + "\n");
  writeFileSync(new URL("cells_oracle.json", dir), JSON.stringify(cellsOracle, null, 2) + "\n");
  console.log("oracle ecrit : rng_oracle.json, cells_oracle.json");
} finally {
  await server.close();
}
