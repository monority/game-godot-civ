#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour la pose (age 1) :
 *   - validation de batiment (`validatePlacement`)
 *   - validation de route (`validateRoads`)
 *   - commande `placeBuilding` (prix, chantier, compteur)
 *   - commande `placeRoads` (cases uniques triees, prix, compteur)
 * Ecrit godot/tests/fixtures/placement_oracle.json.
 *
 * Usage : node tools/godot/gen-placement-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const RESOURCE_FIELDS = ["food", "water", "money", "wood", "stone", "planks"];
const CENTER = { x: 2, y: 2 };

const BASE_CONFIG = { seed: "place-a", width: 6, height: 5 };

/** Reponse normalisee : raison vide quand la validation accepte. */
const reply = (result) => (result.ok ? { ok: true, reason: "" } : { ok: false, reason: result.reason });

const PLACEMENT_CASES = [
  { name: "valid_residence", query: { type: "residence", x: 0, y: 0 } },
  { name: "unknown_type", query: { type: "castle", x: 0, y: 0 } },
  { name: "out_of_bounds", query: { type: "residence", x: -1, y: 0 } },
  {
    name: "blocked_cell",
    config: { blocked_cells: ["0,0"] },
    query: { type: "residence", x: 0, y: 0 },
  },
  {
    name: "deposit_blocked",
    config: { food_deposits: [{ x: 0, y: 0, amount: 100 }] },
    query: { type: "residence", x: 0, y: 0 },
  },
  { name: "occupied_building", query: { type: "residence", x: 2, y: 2 } },
  { name: "occupied_road", setup: { roads: ["0,1"] }, query: { type: "residence", x: 0, y: 1 } },
  { name: "center_exists", query: { type: "colonyCenter", x: 0, y: 0 } },
  { name: "age_locked", query: { type: "farm", x: 0, y: 0 } },
  { name: "age_before_site", query: { type: "farm", x: 2, y: 2 } },
  {
    name: "tech_locked",
    setup: { age: 2 },
    query: { type: "warehouse", x: 0, y: 0 },
  },
  {
    name: "tech_before_site",
    setup: { age: 2 },
    query: { type: "warehouse", x: 2, y: 2 },
  },
  {
    name: "insufficient_water",
    setup: { age: 2, resources: { wood: 30, stone: 6, planks: 10, water: 0 } },
    query: { type: "workshop", x: 0, y: 0 },
  },
  {
    name: "insufficient_wood",
    setup: { resources: { wood: 2 } },
    query: { type: "residence", x: 0, y: 0 },
  },
  {
    name: "insufficient_planks",
    setup: { age: 2, resources: { wood: 0, planks: 2 } },
    query: { type: "residence", x: 0, y: 0 },
  },
  {
    name: "insufficient_stone",
    setup: { resources: { wood: 30, stone: 0 } },
    query: { type: "huntingCamp", x: 0, y: 0 },
  },
  {
    name: "well_free_stone_at_age_one",
    setup: { resources: { wood: 5, stone: 0 } },
    query: { type: "well", x: 0, y: 0 },
  },
  {
    name: "quarry_valid",
    setup: { resources: { wood: 8 } },
    query: { type: "quarry", x: 0, y: 0 },
  },
  {
    name: "depot_valid",
    setup: { resources: { wood: 5 } },
    query: { type: "depot", x: 0, y: 0 },
  },
];

const ROAD_CASES = [
  { name: "road_empty", cells: [] },
  { name: "road_valid", cells: ["0,0", "0,1"] },
  { name: "road_out_of_bounds", cells: ["6,0"] },
  { name: "road_blocked", setup: { config: { blocked_cells: ["0,0"] } }, cells: ["0,0"] },
  { name: "road_occupied_building", cells: ["2,2"] },
  { name: "road_occupied_road", setup: { roads: ["0,1"] }, cells: ["0,1"] },
  {
    name: "road_insufficient_money",
    setup: { age: 3, resources: { money: 4 } },
    cells: ["0,0", "0,1"],
  },
  {
    name: "road_valid_age_three_paid",
    setup: { age: 3, resources: { money: 10 } },
    cells: ["0,1", "0,0", "0,1"],
  },
];

const PLACE_BUILDING_CASES = [
  {
    name: "build_residence",
    setup: { resources: { wood: 30, stone: 6 } },
    command: { kind: "placeBuilding", type: "residence", x: 0, y: 0 },
  },
  {
    name: "build_well_free_stone",
    setup: { resources: { wood: 30, stone: 0 } },
    command: { kind: "placeBuilding", type: "well", x: 0, y: 0 },
  },
  {
    name: "build_hunting_camp",
    setup: { resources: { wood: 30, stone: 5 } },
    command: { kind: "placeBuilding", type: "huntingCamp", x: 0, y: 0 },
  },
  {
    name: "build_quarry",
    setup: { resources: { wood: 30 } },
    command: { kind: "placeBuilding", type: "quarry", x: 0, y: 0 },
  },
  {
    name: "build_depot",
    setup: { resources: { wood: 30 } },
    command: { kind: "placeBuilding", type: "depot", x: 0, y: 0 },
  },
  {
    name: "build_refused_insufficient_wood",
    setup: { resources: { wood: 2 } },
    command: { kind: "placeBuilding", type: "residence", x: 0, y: 0 },
  },
  {
    name: "build_refused_occupied",
    command: { kind: "placeBuilding", type: "residence", x: 2, y: 2 },
  },
  {
    name: "build_colony_center_free",
    setup: { center: null, resources: { wood: 30 } },
    command: { kind: "placeBuilding", type: "colonyCenter", x: 2, y: 2 },
  },
  {
    name: "build_refused_age_locked",
    command: { kind: "placeBuilding", type: "farm", x: 0, y: 0 },
  },
];

const PLACE_ROAD_CASES = [
  {
    name: "road_age_one_free",
    setup: { resources: { money: 0 } },
    command: { kind: "placeRoads", cells: ["1,0", "0,0"] },
  },
  {
    name: "road_age_three_paid",
    setup: { age: 3, resources: { money: 20 } },
    command: { kind: "placeRoads", cells: ["1,0", "0,0", "1,0"] },
  },
  {
    name: "road_refused_empty",
    command: { kind: "placeRoads", cells: [] },
  },
  {
    name: "road_refused_occupied",
    command: { kind: "placeRoads", cells: ["2,2"] },
  },
];

const toTsConfig = (config) => ({
  seed: config.seed ?? BASE_CONFIG.seed,
  width: config.width ?? BASE_CONFIG.width,
  height: config.height ?? BASE_CONFIG.height,
  blockedCells: config.blocked_cells ?? [],
  woodDeposits: config.wood_deposits ?? [],
  stoneDeposits: config.stone_deposits ?? [],
  foodDeposits: config.food_deposits ?? [],
});

const pick = (state) => Object.fromEntries(RESOURCE_FIELDS.map((field) => [field, state.resources[field]]));

const snapshot = (state) => ({
  age: state.age,
  resources: pick(state),
  buildings: Object.fromEntries(
    Object.entries(state.buildings).map(([id, b]) => [
      id,
      {
        type: b.type,
        x: b.x,
        y: b.y,
        status: b.status,
        construction_ticks_left: b.constructionTicksLeft,
      },
    ]),
  ),
  roads: Object.fromEntries(
    Object.entries(state.roads).map(([id, road]) => [id, { cells: [...road.cells] }]),
  ),
  building_counter: state.buildingCounter,
  road_counter: state.roadCounter,
});

await with_modules(async (load) => {
  const stateModule = await load("/src/domain/simulation/state.ts");
  const opening = await load("/src/domain/simulation/opening.ts");
  const placement = await load("/src/domain/building/placement.ts");
  const commands = await load("/src/domain/simulation/commands.ts");
  const roadModule = await load("/src/domain/road/road.ts");

  const buildState = (configInput, setup = {}) => {
    const config = { ...BASE_CONFIG, ...(configInput ?? {}) };
    const state = stateModule.createInitialState(toTsConfig(config), { opening: "village" });
    const center = "center" in setup ? setup.center : CENTER;
    if (center !== null) opening.placeColonyCenter(state, center.x, center.y);
    state.age = setup.age ?? 1;
    for (const [field, value] of Object.entries(setup.resources ?? {})) {
      state.resources[field] = value;
    }
    (setup.roads ?? []).forEach((key, index) => {
      const id = `seed-road-${index}`;
      state.roads[id] = roadModule.createRoad(id, [key]);
    });
    return { config, state };
  };

  /** Champs partages d'un cas : ce que le test Godot recree a l'identique. */
  const caseFields = (item, config, setup) => ({
    name: item.name,
    config,
    center: "center" in setup ? setup.center : CENTER,
    age: setup.age ?? 1,
    resources: setup.resources ?? {},
    roads: setup.roads ?? [],
  });

  const placement_cases = PLACEMENT_CASES.map((item) => {
    const setup = item.setup ?? {};
    const { config, state } = buildState(item.config, setup);
    const { type, x, y } = item.query;
    const result = placement.validatePlacement(state, type, x, y);
    return {
      ...caseFields(item, config, setup),
      query: item.query,
      expected: reply(result),
    };
  });

  const road_cases = ROAD_CASES.map((item) => {
    const setup = item.setup ?? {};
    const { config, state } = buildState(setup.config, setup);
    const result = placement.validateRoads(state, item.cells);
    return {
      ...caseFields(item, config, setup),
      cells: item.cells,
      expected: reply(result),
    };
  });

  const command_case = (item) => {
    const setup = item.setup ?? {};
    const { config, state } = buildState(item.config, setup);
    const result = commands.applyCommand(state, item.command);
    return {
      ...caseFields(item, config, setup),
      command: item.command,
      expected: { result: reply(result), state: snapshot(state) },
    };
  };

  write_oracle("placement", {
    placement_cases,
    road_cases,
    place_building_cases: PLACE_BUILDING_CASES.map(command_case),
    place_road_cases: PLACE_ROAD_CASES.map(command_case),
  });
});
