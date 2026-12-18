#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/world` (herds).
 * Appelle `moveGameHerds` et `herdRangeCells` de l'ancien code sur des etats
 * partiels et ecrit les cas dans godot/tests/fixtures/herds_oracle.json.
 *
 * Usage : node tools/godot/gen-herds-oracle.mjs
 */
import { clone_data, serialize_deposits, write_oracle, with_modules } from "./oracle.mjs";

const game = (remaining = 800, capacity = 800, home) => ({
  remaining,
  capacity,
  kind: "game",
  ...(home === undefined ? {} : { home }),
});
const wood = () => ({ remaining: 400, capacity: 400 });

const WORLD = { seed: "herd-test", width: 12, height: 12, blocked_cells: [] };

const MOVE_CASES = [
  {
    name: "not_move_tick",
    tick: 5,
    world: WORLD,
    food_deposits: { "5,5": game(800, 800, "5,5") },
  },
  {
    name: "empty_herd_does_not_move",
    tick: 10,
    world: WORLD,
    food_deposits: { "5,5": game(0, 800, "5,5") },
  },
  {
    name: "forage_not_moved",
    tick: 10,
    world: WORLD,
    food_deposits: { "5,5": { remaining: 500, capacity: 2000 } },
  },
  {
    name: "missing_home_defaults_to_key",
    tick: 0,
    world: WORLD,
    food_deposits: { "5,5": game(800, 800) },
  },
  {
    name: "all_targets_blocked",
    tick: 10,
    world: { seed: "herd-blocked", width: 6, height: 7, blocked_cells: ["4,4"] },
    food_deposits: { "4,5": game(800, 800, "4,5") },
    wood_deposits: { "5,5": wood() },
    stone_deposits: { "3,5": wood() },
    buildings: [{ id: "b1", x: 4, y: 6 }],
    roads: [{ id: "r1", cells: ["4,4"] }],
  },
  {
    name: "corner_out_of_bounds",
    tick: 20,
    world: { seed: "herd-corner", width: 4, height: 4, blocked_cells: [] },
    food_deposits: { "0,0": game(800, 800, "0,0") },
  },
];

for (const tick of [0, 10, 20, 30, 40, 50, 60, 70, 80, 90]) {
  MOVE_CASES.push({
    name: "open_field_t" + tick,
    tick,
    world: WORLD,
    food_deposits: { "5,5": game(800, 800, "5,5") },
  });
  MOVE_CASES.push({
    name: "radius_boundary_t" + tick,
    tick,
    world: WORLD,
    food_deposits: { "6,5": game(800, 800, "5,5") },
  });
  MOVE_CASES.push({
    name: "far_step_excluded_t" + tick,
    tick,
    world: WORLD,
    food_deposits: { "7,5": game(800, 800, "5,5") },
  });
}

MOVE_CASES.push({
  name: "two_herds_sorted",
  tick: 10,
  world: WORLD,
  food_deposits: {
    "7,5": game(800, 800, "7,5"),
    "2,2": game(600, 800, "2,2"),
  },
});

const RANGE_CASES = [
  {
    name: "living_herd_home",
    key: "7,5",
    food_deposits: { "7,5": game(800, 800, "5,5") },
  },
  {
    name: "living_herd_no_home",
    key: "3,4",
    food_deposits: { "3,4": game(800, 800) },
  },
  {
    name: "dead_herd",
    key: "5,5",
    food_deposits: { "5,5": game(0, 800, "5,5") },
  },
  {
    name: "forage_ground",
    key: "5,5",
    food_deposits: { "5,5": { remaining: 500, capacity: 2000 } },
  },
  { name: "unknown_key", key: "1,1", food_deposits: {} },
];

const toState = (item) => ({
  tick: item.tick,
  world: {
    width: item.world.width,
    height: item.world.height,
    blockedCells: Object.fromEntries(
      (item.world.blocked_cells ?? []).map((key) => [key, true]),
    ),
  },
  worldConfig: { seed: item.world.seed },
  foodDeposits: clone_data(item.food_deposits),
  woodDeposits: clone_data(item.wood_deposits ?? {}),
  stoneDeposits: clone_data(item.stone_deposits ?? {}),
  roads: Object.fromEntries((item.roads ?? []).map((road) => [road.id, road])),
  buildings: Object.fromEntries(
    (item.buildings ?? []).map((building) => [building.id, building]),
  ),
});

await with_modules(async (load) => {
  const herds = await load("/src/domain/world/herds.ts");

  const move_cases = MOVE_CASES.map((item) => {
    const state = toState(item);
    const moved = herds.moveGameHerds(state);
    return {
      name: item.name,
      tick: item.tick,
      world: item.world,
      food_deposits: item.food_deposits,
      wood_deposits: item.wood_deposits ?? {},
      stone_deposits: item.stone_deposits ?? {},
      buildings: item.buildings ?? [],
      roads: item.roads ?? [],
      expected: { moved, food_deposits: serialize_deposits(state.foodDeposits) },
    };
  });

  const range_cases = RANGE_CASES.map((item) => {
    const state = { foodDeposits: clone_data(item.food_deposits) };
    const cells = herds.herdRangeCells(state, item.key);
    return {
      name: item.name,
      key: item.key,
      food_deposits: item.food_deposits,
      expected: cells ? cells.map((cell) => `${cell.x},${cell.y}`) : [],
    };
  });

  write_oracle("herds", { move_cases, range_cases });
});
