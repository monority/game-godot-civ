#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour le tick de l'age 1 :
 *   - tick_oracle.json : scenarios multi-ticks compares a `stepSimulation`
 *     (construction, dotation, production eau/nourriture/bois/pierre,
 *     cueillette/chasse, conservation, repas, boisson, plafonds, satisfaction,
 *     population, pression hydrique, chauffage, gibier, gisements).
 * Ecrit dans godot/tests/fixtures/tick_oracle.json.
 *
 * Usage : node tools/godot/gen-tick-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const RESOURCE_FIELDS = ["food", "water", "money", "wood", "stone", "planks", "tools"];
const BASE_CONFIG = { seed: "tick-world", width: 8, height: 8 };

const b = (id, type, x, y, extra = {}) => ({ id, type, x, y, ...extra });
const d = (x, y, amount, kind) => (kind === undefined ? { x, y, amount } : { x, y, amount, kind });

await with_modules(async (load) => {
  const stateModule = await load("/src/domain/simulation/state.ts");
  const buildingModule = await load("/src/domain/building/building.ts");
  const roadModule = await load("/src/domain/road/road.ts");
  const depositsModule = await load("/src/domain/world/deposits.ts");
  const tickModule = await load("/src/domain/simulation/tick.ts");

  const normalizeSpec = (raw = {}) => ({
    config: {
      seed: raw.config?.seed ?? BASE_CONFIG.seed,
      width: raw.config?.width ?? BASE_CONFIG.width,
      height: raw.config?.height ?? BASE_CONFIG.height,
      blocked_cells: raw.config?.blocked_cells ?? [],
    },
    ticks: raw.ticks ?? 0,
    state: {
      tick: raw.state?.tick ?? 0,
      population: raw.state?.population ?? 0,
      resources: raw.state?.resources ?? {},
      satisfaction: raw.state?.satisfaction ?? 100,
      satisfaction_palier_ticks: raw.state?.satisfaction_palier_ticks ?? 0,
      mecontentement_ticks: raw.state?.mecontentement_ticks ?? 0,
      water_pressure: raw.state?.water_pressure ?? 0,
      water_crisis_ticks: raw.state?.water_crisis_ticks ?? 0,
      water_reserve_latched: raw.state?.water_reserve_latched ?? false,
      pollution: raw.state?.pollution ?? 0,
      food_spoil_carry: raw.state?.food_spoil_carry ?? 0,
      roads: (raw.state?.roads ?? []).map((r) => ({ id: r.id, cells: [...r.cells] })),
      buildings: (raw.state?.buildings ?? []).map((item) => ({
        id: item.id,
        type: item.type,
        x: item.x,
        y: item.y,
        status: item.status,
        construction_ticks_left: item.construction_ticks_left,
        active: item.active ?? true,
        staffed: item.staffed ?? false,
        level: item.level ?? 1,
        wood: item.wood ?? 0,
      })),
      deposits: {
        wood: raw.state?.deposits?.wood ?? [],
        stone: raw.state?.deposits?.stone ?? [],
        food: raw.state?.deposits?.food ?? [],
      },
    },
  });

  const buildState = (rawSpec) => {
    const spec = normalizeSpec(rawSpec);
    const state = stateModule.createInitialState(
      {
        seed: spec.config.seed,
        width: spec.config.width,
        height: spec.config.height,
        blockedCells: spec.config.blocked_cells,
      },
      { opening: "village" },
    );
    const s = spec.state;
    state.tick = s.tick;
    state.population = s.population;
    for (const field of RESOURCE_FIELDS) state.resources[field] = 0;
    for (const [field, value] of Object.entries(s.resources)) state.resources[field] = value;
    state.satisfaction = s.satisfaction;
    state.satisfactionPalierTicks = s.satisfaction_palier_ticks;
    state.mecontentementTicks = s.mecontentement_ticks;
    state.waterPressure = s.water_pressure;
    state.waterCrisisTicks = s.water_crisis_ticks;
    state.waterReserveLatched = s.water_reserve_latched;
    state.pollution = s.pollution;
    state.foodSpoilCarry = s.food_spoil_carry;
    state.woodDeposits = depositsModule.normalizeDeposits(s.deposits.wood);
    state.stoneDeposits = depositsModule.normalizeDeposits(s.deposits.stone);
    state.foodDeposits = depositsModule.normalizeDeposits(s.deposits.food);
    for (const item of s.roads) state.roads[item.id] = roadModule.createRoad(item.id, item.cells);
    for (const item of s.buildings) {
      const building = buildingModule.createBuilding(item.id, item.type, item.x, item.y);
      if (item.status !== undefined) building.status = item.status;
      if (item.construction_ticks_left !== undefined) {
        building.constructionTicksLeft = item.construction_ticks_left;
      }
      building.active = item.active;
      building.staffed = item.staffed;
      building.level = item.level;
      building.wood = item.wood;
      state.buildings[item.id] = building;
    }
    return state;
  };

  const snapshot = (state) => ({
    tick: state.tick,
    population: state.population,
    resources: Object.fromEntries(RESOURCE_FIELDS.map((field) => [field, state.resources[field]])),
    satisfaction: state.satisfaction,
    satisfaction_palier_ticks: state.satisfactionPalierTicks,
    mecontentement_ticks: state.mecontentementTicks,
    water_pressure: state.waterPressure,
    water_crisis_ticks: state.waterCrisisTicks,
    water_reserve_latched: state.waterReserveLatched,
    pollution: state.pollution,
    food_spoil_carry: state.foodSpoilCarry,
    buildings: Object.fromEntries(
      Object.entries(state.buildings).map(([id, item]) => [
        id,
        {
          type: item.type,
          x: item.x,
          y: item.y,
          status: item.status,
          construction_ticks_left: item.constructionTicksLeft,
          active: item.active,
          staffed: item.staffed,
          level: item.level,
          wood: item.wood,
        },
      ]),
    ),
    roads: Object.fromEntries(
      Object.entries(state.roads).map(([id, road]) => [id, { cells: [...road.cells] }]),
    ),
    wood_deposits: serialize(state.woodDeposits),
    stone_deposits: serialize(state.stoneDeposits),
    food_deposits: serialize(state.foodDeposits),
  });

  const serialize = (deposits) =>
    Object.fromEntries(
      Object.entries(deposits).map(([key, deposit]) => [
        key,
        {
          remaining: deposit.remaining,
          capacity: deposit.capacity,
          ...(deposit.kind === undefined ? {} : { kind: deposit.kind }),
          ...(deposit.home === undefined ? {} : { home: deposit.home }),
        },
      ]),
    );

  const scenarios = [
    [
      "village_well_and_hut_30",
      {
        ticks: 30,
        state: {
          population: 5,
          resources: { food: 0, water: 0, wood: 30 },
          roads: [{ id: "r1", cells: ["2,4"] }],
          buildings: [
            b("colony-center", "colonyCenter", 4, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-1", "well", 3, 4),
            b("building-2", "gatheringHut", 5, 4),
          ],
          deposits: { food: [d(5, 3, 100)] },
        },
      },
    ],
    [
      "village_extraction_40",
      {
        ticks: 40,
        state: {
          population: 6,
          resources: { food: 0, water: 0, wood: 10, stone: 0 },
          buildings: [
            b("colony-center", "colonyCenter", 4, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-1", "residence", 3, 3, { status: "operational", construction_ticks_left: 0 }),
            b("building-2", "gatheringHut", 3, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-3", "huntingCamp", 4, 5, { status: "operational", construction_ticks_left: 0 }),
            b("building-4", "well", 5, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-5", "lumberCamp", 3, 5, { status: "operational", construction_ticks_left: 0 }),
            b("building-6", "quarry", 5, 5, { status: "operational", construction_ticks_left: 0 }),
          ],
          deposits: {
            wood: [d(2, 5, 25), d(4, 3, 10)],
            stone: [d(6, 5, 20)],
            food: [d(2, 4, 100), d(4, 6, 40, "game")],
          },
        },
      },
    ],
    [
      "autumn_winter_heating_45",
      {
        ticks: 45,
        state: {
          tick: 80,
          population: 4,
          resources: { food: 30, water: 0, wood: 15 },
          buildings: [
            b("colony-center", "colonyCenter", 4, 4, { status: "operational", construction_ticks_left: 0 }),
            b("h1", "residence", 3, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-1", "gatheringHut", 3, 3, { status: "operational", construction_ticks_left: 0 }),
            b("building-2", "well", 5, 4, { status: "operational", construction_ticks_left: 0 }),
          ],
          deposits: { food: [d(2, 3, 100)] },
        },
      },
    ],
    [
      "lumber_camp_rate_6",
      {
        ticks: 6,
        state: {
          population: 2,
          resources: { wood: 0 },
          buildings: [
            b("colony-center", "colonyCenter", 4, 4, { status: "operational", construction_ticks_left: 0 }),
            b("building-1", "lumberCamp", 3, 4, { status: "operational", construction_ticks_left: 0 }),
          ],
          deposits: { wood: [d(2, 4, 100)] },
        },
      },
    ],
    [
      "famine_and_thirst_departure_130",
      {
        ticks: 130,
        state: {
          population: 2,
          resources: {},
          buildings: [
            b("colony-center", "colonyCenter", 4, 4, { status: "operational", construction_ticks_left: 0 }),
            b("h1", "residence", 3, 4, { status: "operational", construction_ticks_left: 0 }),
          ],
        },
      },
    ],
  ];

  const cases = scenarios.map(([name, rawSpec]) => {
    const spec = normalizeSpec(rawSpec);
    const state = buildState(spec);
    tickModule.stepTicks(state, spec.ticks);
    return { name, ...spec, expected: snapshot(state) };
  });

  write_oracle("tick", { cases });
});
