#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `buildingActivity` :
 *   - activity_oracle.json : chaque cas donne un etat et un batiment, et la
 *     raison rendue par l'ancien code (operationnel, sans ouvrier, matiere
 *     insuffisante, hors reseau, arret, chantier, outils epuises).
 * Ecrit dans godot/tests/fixtures/activity_oracle.json.
 *
 * Usage : node tools/godot/gen-activity-oracle.mjs
 */
import { with_modules, write_oracle } from "./oracle.mjs";

const RESOURCE_FIELDS = ["food", "water", "money", "wood", "stone", "planks", "tools"];
const BASE_CONFIG = { seed: "activity-world", width: 6, height: 6 };

const b = (id, type, x, y, extra = {}) => ({ id, type, x, y, ...extra });
const d = (x, y, amount, kind) => (kind === undefined ? { x, y, amount } : { x, y, amount, kind });

const cases = [
  ["staffed_well_produces", { population: 1, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 1, 2, { status: "operational" })] }, "w1"],
  ["no_worker_left", { population: 0, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 1, 2, { status: "operational" })] }, "w1"],
  ["disconnected_well", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 0, 0, { status: "operational" })] }, "w1"],
  ["inactive_well", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 1, 2, { status: "operational", active: false })] }, "w1"],
  ["under_construction_well", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 1, 2, { status: "underConstruction", construction_ticks_left: 3 })] }, "w1"],
  ["lumber_camp_empty_deposit", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("c1", "lumberCamp", 1, 2, { status: "operational" })] }, "c1"],
  ["lumber_camp_has_deposit", { population: 2, deposits: { wood: [d(0, 2, 10)] }, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("c1", "lumberCamp", 1, 2, { status: "operational" })] }, "c1"],
  ["gathering_hut_empty_ground", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("h1", "gatheringHut", 1, 2, { status: "operational" })] }, "h1"],
  ["gathering_hut_game_only", { population: 2, deposits: { food: [d(0, 2, 20, "game")] }, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("h1", "gatheringHut", 1, 2, { status: "operational" })] }, "h1"],
  ["hunting_camp_game_ground", { population: 2, deposits: { food: [d(0, 2, 20, "game")] }, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("k1", "huntingCamp", 1, 2, { status: "operational" })] }, "k1"],
  ["well_resting_for_tools", { population: 2, resting_workplaces: { w1: true }, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("w1", "well", 1, 2, { status: "operational" })] }, "w1"],
  ["hut_disconnected_before_input", { population: 2, buildings: [b("center", "colonyCenter", 2, 2, { status: "operational" }), b("h1", "gatheringHut", 0, 0, { status: "operational" })] }, "h1"],
];

const suites = cases.map(([name, raw, building_id]) => {
  const roads = (raw.roads ?? []).map((r) => ({ id: r.id, cells: [...r.cells] }));
  const buildings = (raw.buildings ?? []).map((item) => ({
    id: item.id,
    type: item.type,
    x: item.x,
    y: item.y,
    status: item.status ?? "operational",
    construction_ticks_left: item.construction_ticks_left ?? 0,
    active: item.active ?? true,
    staffed: item.staffed ?? false,
    level: item.level ?? 1,
    wood: item.wood ?? 0,
  }));
  const deposits = {
    wood: raw.deposits?.wood ?? [],
    stone: raw.deposits?.stone ?? [],
    food: raw.deposits?.food ?? [],
  };
  return {
    name,
    building_id,
    config: { ...BASE_CONFIG, blocked_cells: [] },
    tick: 0,
    age: 1,
    population: raw.population ?? 0,
    resources: raw.resources ?? {},
    resting_workplaces: raw.resting_workplaces ?? {},
    roads,
    buildings,
    deposits,
  };
});

await with_modules(async (load) => {
  const stateModule = await load("/src/domain/simulation/state.ts");
  const buildingModule = await load("/src/domain/building/building.ts");
  const roadModule = await load("/src/domain/road/road.ts");
  const depositsModule = await load("/src/domain/world/deposits.ts");
  const activity = await load("/src/domain/building/activity.ts");
  const finished = suites.map((spec) => {
    const state = stateModule.createInitialState(
      {
        seed: spec.config.seed,
        width: spec.config.width,
        height: spec.config.height,
        blockedCells: spec.config.blocked_cells,
      },
      { opening: "village" },
    );
    state.tick = spec.tick;
    state.population = spec.population;
    for (const field of RESOURCE_FIELDS) state.resources[field] = 0;
    for (const [field, value] of Object.entries(spec.resources)) state.resources[field] = value;
    state.restingWorkplaces = { ...spec.resting_workplaces };
    state.woodDeposits = depositsModule.normalizeDeposits(spec.deposits.wood);
    state.stoneDeposits = depositsModule.normalizeDeposits(spec.deposits.stone);
    state.foodDeposits = depositsModule.normalizeDeposits(spec.deposits.food);
    for (const item of spec.roads) state.roads[item.id] = roadModule.createRoad(item.id, item.cells);
    for (const item of spec.buildings) {
      const building = buildingModule.createBuilding(item.id, item.type, item.x, item.y);
      building.status = item.status;
      building.constructionTicksLeft = item.construction_ticks_left;
      building.active = item.active;
      building.staffed = item.staffed;
      building.level = item.level;
      building.wood = item.wood;
      state.buildings[item.id] = building;
    }
    const building = state.buildings[spec.building_id];
    return { ...spec, expected: activity.buildingActivity(state, building) };
  });
  write_oracle("activity", { cases: finished });
});
