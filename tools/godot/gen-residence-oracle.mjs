#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour les maisons, le chauffage et l'acces :
 *   - residence_oracle.json : paliers, couchages, montee de palier, entretien,
 *     coffres, demande de feu, porteurs, livraison, combustion, chaleur
 *   - jobs_access_oracle.json : reseau d'acces, ordre de dotation, eligibilite
 * Ecrit les deux fichiers dans godot/tests/fixtures/.
 *
 * Usage : node tools/godot/gen-residence-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const RESOURCE_FIELDS = ["food", "water", "money", "wood", "stone", "planks", "tools"];
const BASE_CONFIG = { seed: "res-world", width: 6, height: 6 };

const center = (x = 2, y = 2) => ({ id: "colony-center", type: "colonyCenter", x, y });
const house = (id, x, y, extra = {}) => ({ id, type: "residence", x, y, ...extra });
const work = (id, type, x, y, extra = {}) => ({ id, type, x, y, ...extra });

const toTsConfig = (config) => ({
  seed: config.seed,
  width: config.width,
  height: config.height,
  blockedCells: config.blocked_cells,
  woodDeposits: [],
  stoneDeposits: [],
  foodDeposits: [],
});

const sortCells = (keys) =>
  [...keys].sort((a, b) => {
    const [ax, ay] = a.split(",").map(Number);
    const [bx, by] = b.split(",").map(Number);
    return ay - by || ax - bx;
  });

await with_modules(async (load) => {
  const stateModule = await load("/src/domain/simulation/state.ts");
  const buildingModule = await load("/src/domain/building/building.ts");
  const roadModule = await load("/src/domain/road/road.ts");
  const residence = await load("/src/domain/building/residence.ts");
  const heating = await load("/src/domain/building/heating.ts");
  const jobsAccess = await load("/src/domain/jobs/jobs.access.ts");

  /** Cas normalise (tous les champs explicites) : ce que Godot recree. */
  const normalizeSpec = (spec = {}) => ({
    config: {
      seed: spec.config?.seed ?? BASE_CONFIG.seed,
      width: spec.config?.width ?? BASE_CONFIG.width,
      height: spec.config?.height ?? BASE_CONFIG.height,
      blocked_cells: spec.config?.blocked_cells ?? [],
    },
    tick: spec.tick ?? 0,
    age: spec.age ?? 1,
    population: spec.population ?? 0,
    resources: spec.resources ?? {},
    roads: spec.roads ?? [],
    buildings: (spec.buildings ?? []).map((b) => ({
      id: b.id,
      type: b.type,
      x: b.x,
      y: b.y,
      status: b.status ?? "operational",
      active: b.active ?? true,
      staffed: b.staffed ?? false,
      level: b.level ?? 1,
      wood: b.wood ?? 0,
    })),
  });

  const buildState = (rawSpec) => {
    const spec = normalizeSpec(rawSpec);
    const state = stateModule.createInitialState(toTsConfig(spec.config), {
      opening: "village",
    });
    state.tick = spec.tick;
    state.age = spec.age;
    state.population = spec.population;
    for (const field of RESOURCE_FIELDS) state.resources[field] = 0;
    for (const [field, value] of Object.entries(spec.resources)) {
      state.resources[field] = value;
    }
    for (const road of spec.roads) {
      state.roads[road.id] = roadModule.createRoad(road.id, road.cells);
    }
    for (const item of spec.buildings) {
      const building = buildingModule.createBuilding(item.id, item.type, item.x, item.y);
      building.status = item.status;
      building.active = item.active;
      building.staffed = item.staffed;
      building.level = item.level;
      building.wood = item.wood;
      state.buildings[item.id] = building;
    }
    return { spec, state };
  };

  const snapshot = (state) => ({
    tick: state.tick,
    age: state.age,
    population: state.population,
    resources: Object.fromEntries(RESOURCE_FIELDS.map((field) => [field, state.resources[field]])),
    buildings: Object.fromEntries(
      Object.entries(state.buildings).map(([id, b]) => [
        id,
        {
          type: b.type,
          x: b.x,
          y: b.y,
          status: b.status,
          active: b.active,
          staffed: b.staffed,
          level: b.level,
          wood: b.wood,
        },
      ]),
    ),
    roads: Object.fromEntries(
      Object.entries(state.roads).map(([id, road]) => [id, { cells: [...road.cells] }]),
    ),
  });

  const caseWith = (name, rawSpec, expected) => ({ name, ...normalizeSpec(rawSpec), expected });

  // --- Residence : paliers et couchages -------------------------------------
  const level_for_age = [-2, 0, 1, 2, 3, 4, 10].map((age) => ({
    age,
    expected: residence.residenceLevelForAge(age),
  }));

  const housing_inputs = [
    ["residence", 0], ["residence", 1], ["residence", 2], ["residence", 3], ["residence", 4],
    ["colonyCenter", 1], ["park", 1], ["depot", 1], ["well", 1], ["farm", 1],
    ["gatheringHut", 1], ["huntingCamp", 1], ["lumberCamp", 1], ["quarry", 1],
    ["workshop", 1], ["warehouse", 1], ["largeDepot", 1],
  ];
  const housing_of = housing_inputs.map(([type, level]) => {
    const building = buildingModule.createBuilding("b", type, 0, 0);
    building.level = level;
    return { type, level, expected: residence.housingOf(building) };
  });

  const write_levels_cases = [
    ["age_one_keeps_level_one", { age: 1, buildings: [house("h", 0, 0)] }],
    ["age_two_raises_and_keeps", { age: 2, buildings: [house("a", 0, 0), house("b", 1, 0, { level: 3 })] }],
    ["age_three_other_types_untouched", { age: 3, buildings: [house("h", 0, 0), work("w", "well", 1, 0)] }],
    ["inactive_house_raised_too", { age: 2, buildings: [house("h", 0, 0, { active: false, status: "underConstruction" })] }],
  ].map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    residence.writeResidenceLevels(state);
    return caseWith(name, normalized, { state: snapshot(state) });
  });

  const upkeep_specs = [
    ["not_bill_tick", {
      tick: 19,
      buildings: [house("h", 0, 0, { level: 3 })],
      resources: { planks: 10, tools: 10, wood: 5 },
    }],
    ["paid_in_full", {
      tick: 20,
      buildings: [house("h", 0, 0, { level: 3 })],
      resources: { planks: 10, tools: 10, wood: 5 },
    }],
    ["partial_second_house_unpaid", {
      tick: 20,
      buildings: [house("h1", 0, 0, { level: 3 }), house("h2", 1, 0, { level: 3 })],
      resources: { planks: 3, tools: 1 },
    }],
    ["inactive_excluded", {
      tick: 20,
      buildings: [house("h", 0, 0, { level: 3, active: false })],
      resources: { planks: 10, tools: 10 },
    }],
    ["level_two_excluded", {
      tick: 20,
      buildings: [house("h", 0, 0, { level: 2 })],
      resources: { planks: 10, tools: 10 },
    }],
    ["under_construction_excluded", {
      tick: 20,
      buildings: [house("h", 0, 0, { level: 3, status: "underConstruction" })],
      resources: { planks: 10, tools: 10 },
    }],
    ["cell_order_two_houses", {
      tick: 40,
      buildings: [house("z", 3, 0, { level: 3 }), house("a", 1, 0, { level: 3 })],
      resources: { planks: 4, tools: 2 },
    }],
    ["no_planks_tools_paid", {
      tick: 60,
      buildings: [house("h", 0, 0, { level: 3 })],
      resources: { planks: 0, tools: 5 },
    }],
    ["level_four_owes", {
      tick: 20,
      buildings: [house("h", 0, 0, { level: 4 })],
      resources: { planks: 2, tools: 1 },
    }],
  ];
  const upkeep_cases = upkeep_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    const owing = residence.housesOwingUpkeep(state).map((b) => b.id);
    const due = residence.residenceUpkeepDue(state);
    const unpaid = residence.payResidenceUpkeep(state);
    return caseWith(name, normalized, { owing, due, unpaid, state: snapshot(state) });
  });

  // --- Heating : coffres, demande, porteurs, livraison, feu, chaleur -------
  const chest_cases = [-1, 0, 1, 2, 3, 4, 10].map((age) => {
    const { state } = buildState({ age });
    return { age, expected: heating.houseChestCapacity(state) };
  });

  const demand_specs = [
    ["no_houses", { tick: 90 }],
    ["spring", { tick: 0, buildings: [house("h", 0, 0)] }],
    ["summer", { tick: 30, buildings: [house("h", 0, 0)] }],
    ["autumn", { tick: 60, buildings: [house("h", 0, 0)] }],
    ["winter_one_house", { tick: 90, buildings: [house("h", 0, 0)] }],
    ["winter_two_houses", { tick: 90, buildings: [house("a", 0, 0), house("b", 1, 0)] }],
    ["winter_four_houses", { tick: 95, buildings: [house("a", 0, 0), house("b", 1, 0), house("c", 2, 0), house("d", 3, 0)] }],
    ["winter_level_two_t90", { tick: 90, buildings: [house("h", 0, 0, { level: 2 })] }],
    ["winter_level_two_t91", { tick: 91, buildings: [house("h", 0, 0, { level: 2 })] }],
    ["winter_level_two_t92", { tick: 92, buildings: [house("h", 0, 0, { level: 2 })] }],
    ["winter_level_two_t93", { tick: 93, buildings: [house("h", 0, 0, { level: 2 })] }],
    ["winter_inactive_ignored", { tick: 90, buildings: [house("a", 0, 0), house("b", 1, 0, { active: false })] }],
    ["winter_second_year_t210", { tick: 210, buildings: [house("h", 0, 0)] }],
  ];
  const demand_cases = demand_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    return caseWith(name, normalized, { demand: heating.heatingDemand(state) });
  });

  const autumn = 70;
  const four_houses = [house("a", 1, 1), house("b", 2, 1), house("c", 3, 1), house("d", 1, 2)];
  const five_houses = [...four_houses, house("e", 3, 2)];
  const carrier_specs = [
    ["no_houses", { tick: autumn, population: 10, resources: { wood: 50 }, buildings: [center()] }],
    ["not_autumn", { tick: 10, population: 6, resources: { wood: 50 }, buildings: [center(), house("h", 1, 2)] }],
    ["no_population", { tick: autumn, population: 0, resources: { wood: 50 }, buildings: [center(), house("h", 1, 2)] }],
    ["no_wood", { tick: autumn, population: 6, resources: { wood: 0 }, buildings: [center(), house("h", 1, 2)] }],
    ["chest_full", { tick: autumn, population: 6, resources: { wood: 50 }, buildings: [center(), house("h", 1, 2, { wood: 32 })] }],
    ["one_house_one_colonist", { tick: autumn, population: 1, resources: { wood: 50 }, buildings: [center(), house("h", 1, 2)] }],
    ["four_houses_six_pop", { tick: autumn, population: 6, resources: { wood: 50 }, buildings: [center(), ...four_houses] }],
    ["five_houses_twelve_pop", { tick: autumn, population: 12, resources: { wood: 50 }, buildings: [center(), ...five_houses] }],
    ["five_houses_five_pop", { tick: autumn, population: 5, resources: { wood: 50 }, buildings: [center(), ...five_houses] }],
    ["posted_hands_block", {
      tick: autumn, population: 1, resources: { wood: 50 },
      buildings: [center(), work("w", "well", 2, 3), house("h", 1, 2)],
    }],
    ["one_free_after_post", {
      tick: autumn, population: 2, resources: { wood: 50 },
      buildings: [center(), work("w", "well", 2, 3), house("h", 1, 2)],
    }],
    ["unreachable_house_still_carrier", {
      tick: autumn, population: 6, resources: { wood: 50 },
      buildings: [center(), house("far", 5, 5)],
    }],
    ["inactive_house", {
      tick: autumn, population: 6, resources: { wood: 50 },
      buildings: [center(), house("h", 1, 2, { active: false })],
    }],
  ];
  const carrier_cases = carrier_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    return caseWith(name, normalized, { carriers: heating.carrierCount(state) });
  });

  const deliver_specs = [
    ["summer_no_delivery", {
      tick: 35, population: 6, resources: { wood: 30 },
      buildings: [center(), house("h", 1, 2)],
    }],
    ["no_wood_stock", {
      tick: autumn, population: 6, resources: { wood: 0 },
      buildings: [center(), house("h", 1, 2)],
    }],
    ["single_house_budget", {
      tick: autumn, population: 6, resources: { wood: 30 },
      buildings: [center(), house("h", 1, 2)],
    }],
    ["capacity_cap", {
      tick: autumn, population: 6, resources: { wood: 30 },
      buildings: [center(), house("h", 1, 2, { wood: 30 })],
    }],
    ["sorted_by_wood_then_id_limited_stock", {
      tick: autumn, population: 12, resources: { wood: 6 },
      buildings: [
        center(),
        house("h-31", 1, 1, { wood: 31 }),
        house("b-30", 2, 1, { wood: 30 }),
        house("a-30", 3, 1, { wood: 30 }),
        house("h-28", 1, 2, { wood: 28 }),
        house("h-full", 2, 3, { wood: 32 }),
      ],
    }],
    ["unreachable_skipped", {
      tick: autumn, population: 6, resources: { wood: 50 },
      buildings: [
        center(),
        house("near", 1, 2, { wood: 32 }),
        house("far", 5, 5),
      ],
    }],
    ["road_makes_reachable", {
      tick: autumn, population: 6, resources: { wood: 20 },
      roads: [{ id: "road-1", cells: ["5,2"] }],
      buildings: [center(), house("far", 4, 2)],
    }],
    ["inactive_house_no_delivery", {
      tick: autumn, population: 6, resources: { wood: 30 },
      buildings: [center(), house("h", 1, 2, { active: false })],
    }],
  ];
  const deliver_cases = deliver_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    const run = heating.deliverWood(state);
    return caseWith(name, normalized, { run, state: snapshot(state) });
  });

  const burn_specs = [
    ["summer_no_fire", { tick: 35, buildings: [house("h", 0, 0, { wood: 5 })] }],
    ["winter_no_house", { tick: 90 }],
    ["winter_empty_chest", { tick: 90, buildings: [house("h", 0, 0)] }],
    ["winter_one_log_burned", { tick: 90, buildings: [house("h", 0, 0, { wood: 2 })] }],
    ["rotation_first_start", {
      tick: 90,
      buildings: [house("h1", 0, 0, { wood: 1 }), house("h2", 1, 0), house("h3", 2, 0)],
    }],
    ["rotation_shifted", {
      tick: 91,
      buildings: [house("h1", 0, 0, { wood: 1 }), house("h2", 1, 0, { wood: 1 }), house("h3", 2, 0)],
    }],
    ["inactive_house_ignored", {
      tick: 90,
      buildings: [house("h1", 0, 0, { wood: 1 }), house("h2", 1, 0, { active: false })],
    }],
    ["fractional_due_two_logs", {
      tick: 92,
      buildings: [house("h", 0, 0, { level: 2, wood: 5 })],
    }],
    ["partial_warmth", {
      tick: 90,
      buildings: [house("h1", 0, 0, { wood: 1 }), house("h2", 1, 0)],
    }],
    ["rotation_wraps_on_extra_demand", {
      tick: 92,
      buildings: [
        house("h1", 0, 0),
        house("h2", 1, 0),
        house("h3", 2, 0, { level: 2, wood: 2 }),
      ],
    }],
  ];
  const burn_cases = burn_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    const burn = heating.burnHeatingWood(state);
    return caseWith(name, normalized, { burn, state: snapshot(state) });
  });

  const warmth_specs = [
    ["summer", { tick: 35, buildings: [house("h", 0, 0, { wood: 2 })] }],
    ["winter_no_house", { tick: 90 }],
    ["winter_cold", { tick: 90, buildings: [house("h", 0, 0)] }],
    ["winter_warm", { tick: 90, buildings: [house("h", 0, 0, { wood: 1 })] }],
    ["winter_half", { tick: 90, buildings: [house("a", 0, 0, { wood: 1 }), house("b", 1, 0)] }],
    ["winter_inactive_ignored", {
      tick: 90,
      buildings: [house("a", 0, 0, { wood: 1 }), house("b", 1, 0, { active: false })],
    }],
  ];
  const warmth_cases = warmth_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    return caseWith(name, normalized, { warmth: heating.heatingWarmth(state) });
  });

  write_oracle("residence", {
    level_for_age,
    housing_of,
    write_levels_cases,
    upkeep_cases,
    chest_cases,
    demand_cases,
    carrier_cases,
    deliver_cases,
    burn_cases,
    warmth_cases,
  });

  // --- JobsAccess : acces du village, ordre de dotation, eligibilite -------
  const access_cases = [
    ["empty", {}],
    ["center_only", { buildings: [center()] }],
    ["center_and_roads", {
      roads: [{ id: "road-1", cells: ["4,2", "4,3"] }],
      buildings: [center()],
    }],
    ["roads_without_center", { roads: [{ id: "road-1", cells: ["0,0", "1,0"] }] }],
  ].map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    const keys = sortCells(Array.from(jobsAccess.villageAccessCells(state)));
    return caseWith(name, normalized, { cells: keys });
  });

  const order_specs = [
    ["priority_food_then_well_then_cells", {
      buildings: [
        center(),
        work("well", "well", 2, 3),
        work("hut", "gatheringHut", 1, 2),
        work("farm", "farm", 3, 2),
        work("hunt", "huntingCamp", 2, 1),
        work("camp", "lumberCamp", 3, 3),
        work("quarry", "quarry", 1, 3),
        work("shop", "workshop", 3, 1),
      ],
    }],
    ["inactive_and_idle_excluded", {
      buildings: [
        center(),
        work("well-off", "well", 2, 3, { active: false }),
        work("well-building", "well", 1, 2, { status: "underConstruction" }),
        work("house", "residence", 3, 2),
        work("far", "quarry", 5, 5),
        work("near", "well", 1, 1),
      ],
    }],
    ["road_brings_far_post", {
      roads: [{ id: "road-1", cells: ["5,4"] }],
      buildings: [center(), work("far", "quarry", 5, 5)],
    }],
    ["same_cell_tie_by_id", {
      buildings: [center(), work("b-well", "well", 2, 3), work("a-well", "well", 2, 3)],
    }],
  ];
  const order_cases = order_specs.map(([name, spec]) => {
    const { spec: normalized, state } = buildState(spec);
    const ids = jobsAccess.staffingOrder(state).map((b) => b.id);
    return caseWith(name, normalized, { ids });
  });

  const eligible_inputs = [
    { name: "well_adjacent", type: "well", road_cells: ["1,0"] },
    { name: "well_not_adjacent", type: "well", road_cells: ["3,3"] },
    { name: "well_inactive", type: "well", road_cells: ["1,0"], active: false },
    { name: "well_under_construction", type: "well", road_cells: ["1,0"], status: "underConstruction" },
    { name: "residence_no_job", type: "residence", road_cells: ["1,0"] },
    { name: "depot_no_job", type: "depot", road_cells: ["1,0"] },
    { name: "center_no_job", type: "colonyCenter", road_cells: ["1,0"] },
    { name: "gathering_hut_adjacent", type: "gatheringHut", road_cells: ["1,0"] },
    { name: "well_on_road_cell_not_adjacent", type: "well", road_cells: ["0,0"] },
  ];
  const eligible_cases = eligible_inputs.map((item) => {
    const building = buildingModule.createBuilding("b", item.type, 0, 0);
    building.status = item.status ?? "operational";
    building.active = item.active ?? true;
    const roadCells = new Set(item.road_cells);
    return {
      name: item.name,
      type: item.type,
      x: 0,
      y: 0,
      status: building.status,
      active: building.active,
      road_cells: item.road_cells,
      expected: jobsAccess.isEligibleWorkplace(building, roadCells),
    };
  });

  write_oracle("jobs_access", { access_cases, order_cases, eligible_cases });
});
