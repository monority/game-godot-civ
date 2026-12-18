#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour l'ouverture de l'age 1 (`domain/opening`) :
 * kit de depart du village et pose du Centre avec son depot.
 * Ecrit godot/tests/fixtures/opening_oracle.json.
 *
 * Usage : node tools/godot/gen-opening-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const PLACE_CASES = [
  {
    name: "blocked_neighbor_skipped",
    config: { seed: "open-a", width: 6, height: 5, blocked_cells: ["3,2"] },
    center: { x: 2, y: 2 },
  },
  {
    name: "deposit_and_blocked_skipped",
    config: {
      seed: "open-b",
      width: 6,
      height: 5,
      blocked_cells: ["3,2"],
      stone_deposits: [{ x: 1, y: 2, amount: 100 }],
      food_deposits: [{ x: 2, y: 1, amount: 100 }],
    },
    center: { x: 2, y: 2 },
  },
  {
    name: "no_free_neighbor",
    config: {
      seed: "open-c",
      width: 3,
      height: 3,
      blocked_cells: ["2,1", "0,1", "1,2"],
      food_deposits: [{ x: 1, y: 0, amount: 100 }],
    },
    center: { x: 1, y: 1 },
  },
];

const RESOURCE_FIELDS = ["food", "water", "money", "wood", "stone", "planks"];

const toTsConfig = (config) => ({
  seed: config.seed,
  width: config.width,
  height: config.height,
  blockedCells: config.blocked_cells ?? [],
  woodDeposits: config.wood_deposits ?? [],
  stoneDeposits: config.stone_deposits ?? [],
  foodDeposits: config.food_deposits ?? [],
});

await with_modules(async (load) => {
  const stateModule = await load("/src/domain/simulation/state.ts");
  const opening = await load("/src/domain/simulation/opening.ts");

  const kitState = stateModule.createInitialState(
    toTsConfig({ seed: "kit", width: 4, height: 4 }),
    { opening: "village" },
  );
  const resources = {};
  for (const field of RESOURCE_FIELDS) resources[field] = kitState.resources[field];
  const kit = { population: kitState.population, resources };

  const place_cases = PLACE_CASES.map((item) => {
    const state = stateModule.createInitialState(toTsConfig(item.config), {
      opening: "village",
    });
    opening.placeColonyCenter(state, item.center.x, item.center.y);
    const buildings = {};
    for (const [id, building] of Object.entries(state.buildings)) {
      buildings[id] = {
        type: building.type,
        x: building.x,
        y: building.y,
        status: building.status,
        construction_ticks_left: building.constructionTicksLeft,
      };
    }
    return {
      name: item.name,
      config: item.config,
      center: item.center,
      expected: { buildings },
    };
  });

  write_oracle("opening", { kit, place_cases });
});
