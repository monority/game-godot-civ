#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/economy`.
 * Appelle le modele d'argent de l'ancien code (`economy.ts` et la partie sans
 * eau de `economy.bills.ts`) sur des etats partiels et ecrit les cas dans
 * godot/tests/fixtures/economy_oracle.json. Les cles passent en snake_case.
 *
 * Usage : node tools/godot/gen-economy-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

const ROAD_CELLS = ["5,5", "6,5"];

const residence = (x, y, level = 1, extra = {}) => ({
  type: "residence",
  x,
  y,
  status: "operational",
  active: true,
  level,
  ...extra,
});
const workshop = (x, y, extra = {}) => ({
  type: "workshop",
  x,
  y,
  status: "operational",
  active: true,
  level: 1,
  ...extra,
});
const other = (type, x, y, extra = {}) => ({
  type,
  x,
  y,
  status: "operational",
  active: true,
  level: 1,
  ...extra,
});

const DEPOTS = Array.from({ length: 12 }, (_, index) =>
  other("depot", 10 + index, 20),
);

const WATER_CASES = [
  { name: "no_thirst_calm", pressure: 0, stock: 0, population: 4, wells: 0, money: 10, unserved_paid: 0 },
  { name: "below_grave_with_unserved", pressure: 74, stock: 0, population: 3, wells: 0, money: 10, unserved_paid: 3 },
  { name: "at_threshold_bills", pressure: 75, stock: 0, population: 4, wells: 0, money: 10, unserved_paid: 4 },
  { name: "partial_stock_poor_treasury", pressure: 100, stock: 3, population: 10, wells: 0, money: 2, unserved_paid: 7 },
  { name: "covered_by_well", pressure: 90, stock: 0, population: 10, wells: 1, money: 5, unserved_paid: 0 },
  { name: "two_wells_cover_twelve", pressure: 100, stock: 0, population: 12, wells: 2, money: 0, unserved_paid: 0 },
];

const CASES = [
  {
    name: "stone_age_everything_zero",
    age: 1,
    population: 30,
    buildings: [
      other("colonyCenter", 0, 0),
      residence(1, 1, 2),
      residence(2, 2, 3),
      workshop(4, 5),
      workshop(5, 4),
    ],
    roads: { r1: { id: "r1", cells: ["5,5"] } },
    researched_techs: ["tradeRoutes"],
    events: [{ kind: "tradeClosure", ticksLeft: 5 }],
    planks_produced: 4,
    money: 10,
  },
  {
    name: "age2_opening",
    age: 2,
    population: 10,
    buildings: [
      other("colonyCenter", 0, 0),
      residence(1, 1),
      residence(2, 2),
      other("depot", 3, 3),
      workshop(4, 5),
    ],
    roads: { r1: { id: "r1", cells: ROAD_CELLS } },
    researched_techs: [],
    events: [],
    planks_produced: 0,
    money: 0,
  },
  {
    name: "age2_low_population_planks",
    age: 2,
    population: 7,
    buildings: [workshop(4, 5)],
    roads: { r1: { id: "r1", cells: ROAD_CELLS } },
    researched_techs: [],
    events: [],
    planks_produced: 3,
    money: 1,
  },
  {
    name: "age2_trade_closure_with_tech",
    age: 2,
    population: 12,
    buildings: [workshop(4, 5), workshop(6, 4), workshop(20, 20)],
    roads: { r1: { id: "r1", cells: ROAD_CELLS } },
    researched_techs: ["tradeRoutes"],
    events: [{ kind: "tradeClosure", ticksLeft: 10 }],
    planks_produced: 2,
    money: 5,
  },
  {
    name: "age2_house_quality",
    age: 2,
    population: 10,
    buildings: [
      residence(1, 1, 1),
      residence(2, 2, 2),
      residence(3, 3, 3),
      residence(4, 4, 3, { status: "underConstruction" }),
      residence(5, 5, 2, { active: false }),
    ],
    roads: {},
    researched_techs: [],
    events: [],
    planks_produced: 0,
    money: 0,
  },
  {
    name: "age3_maintenance",
    age: 3,
    population: 24,
    buildings: [
      other("colonyCenter", 0, 0),
      residence(1, 1),
      residence(2, 2, 1, { active: false }),
      workshop(4, 5),
      workshop(5, 5, 1, { active: false }),
      workshop(6, 6, 1, { status: "underConstruction" }),
      other("depot", 3, 3),
      other("well", 7, 7),
    ],
    roads: {},
    researched_techs: [],
    events: [],
    planks_produced: 0,
    money: 1,
  },
  {
    name: "age3_poor_treasury",
    age: 3,
    population: 15,
    buildings: [
      other("colonyCenter", 0, 0),
      other("well", 2, 2),
      other("workshop", 3, 3),
      ...DEPOTS,
    ],
    roads: {},
    researched_techs: [],
    events: [],
    planks_produced: 0,
    money: 0,
  },
];

await with_modules(async (load) => {
  const economy = await load("/src/domain/economy/economy.ts");
  const bills = await load("/src/domain/economy/economy.bills.ts");
  const road = await load("/src/domain/road/road.ts");
  const production = await load("/src/domain/production/production.ts");
  const water = await load("/src/domain/water/water.ts");
  const difficulties = await load("/src/content/difficulties.ts");
  const standardRules = difficulties.resolveRules("standard");

  const cases = CASES.map((item) => {
    const state = {
      age: item.age,
      population: item.population,
      buildings: item.buildings,
      roads: item.roads,
      researchedTechs: item.researched_techs,
      events: item.events,
      resources: {
        food: 0,
        water: 0,
        money: item.money,
        wood: 0,
        stone: 0,
        planks: 0,
        tools: 0,
      },
    };
    const road_cells = [...road.allRoadCells(item.roads)].sort();
    const trade_closed = item.events.some((event) => event.kind === "tradeClosure");
    const money_exists = economy.moneyExists(state);
    const taxes = economy.taxesPerTick(state);
    const commerce_per_workshop = economy.commercePerWorkshop(state);
    const connected_workshops = economy.connectedWorkshops(state);
    const commerce = economy.commercePerTick(state, item.planks_produced);
    const maintenance = economy.maintenancePerTick(state);
    const operational_building_count = economy.operationalBuildingCount(state);
    const crowding = bills.crowdingCostPerTick(state);
    const revenue = economy.collectRevenue(state, item.planks_produced);
    const money_after_revenue = state.resources.money;
    const pay_maintenance = bills.payMaintenance(state);
    const money_after_maintenance = state.resources.money;
    const pay_crowding = bills.payCrowding(state);
    const money_after_crowding = state.resources.money;
    return {
      name: item.name,
      age: item.age,
      population: item.population,
      buildings: item.buildings,
      road_cells,
      researched_techs: item.researched_techs,
      trade_closed,
      planks_produced: item.planks_produced,
      money: item.money,
      expected: normalize({
        money_exists,
        taxes,
        commerce_per_workshop,
        connected_workshops,
        commerce,
        maintenance,
        operational_building_count,
        crowding,
        revenue,
        money_after_revenue,
        pay_maintenance,
        money_after_maintenance,
        pay_crowding,
        money_after_crowding,
      }),
    };
  });

  const water_cases = WATER_CASES.map((item) => {
    const buildings = {};
    for (let index = 0; index < item.wells; index += 1) {
      buildings["w-" + index] = {
        id: "w-" + index,
        type: "well",
        x: index,
        y: 0,
        status: "operational",
        active: true,
        staffed: true,
      };
    }
    const state = {
      age: 2,
      population: item.population,
      buildings,
      roads: {},
      researchedTechs: [],
      events: [],
      restingWorkplaces: {},
      resources: {
        food: 0,
        water: item.stock,
        money: item.money,
        wood: 0,
        stone: 0,
        planks: 0,
        tools: 0,
      },
      waterPressure: item.pressure,
      rules: standardRules,
    };
    const water_production = production.waterProductionPerTick(state);
    const water_served = water.waterServed(item.stock, water_production, item.population);
    const bill = bills.waterEmergencyCostPerTick(state);
    const pay = bills.payWaterEmergency(state, item.unserved_paid);
    const money_after = state.resources.money;
    return {
      name: item.name,
      pressure: item.pressure,
      water_stock: item.stock,
      water_production,
      water_served,
      population: item.population,
      unserved_paid: item.unserved_paid,
      money: item.money,
      expected: normalize({ bill, pay, money_after }),
    };
  });

  write_oracle("economy", { cases, water_cases });
});
