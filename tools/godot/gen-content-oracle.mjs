#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour la couche `content`.
 * Lit l'ancien TypeScript par Vite (comme tools/testing/ai-age1.mjs) et ecrit
 * catalogues, constantes et fonctions de reference dans
 * godot/tests/fixtures/content_oracle.json.
 *
 * Les noms de champs sont passes en snake_case (convention Godot) ; les
 * identifiants (types de batiment, ids de technologie) restent tels quels.
 * Les champs optionnels de l'ancien code prennent leur valeur par defaut
 * explicite, comme dans le portage GDScript.
 *
 * Usage : node tools/godot/gen-content-oracle.mjs
 */
import { writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "vite";

const AGES = [1, 2, 3];
const ROAD_AGES = [1, 2, 3, 4];
const RESIDENCE_LEVELS = [-1, 0, 1, 2, 3, 4];
const WATER_LEVELS = ["normal", "tension", "crisis", "grave", "critical"];

const snake = (key) => key.replace(/[A-Z]/g, (letter) => "_" + letter.toLowerCase());

/** Normalise les cles d'un objet (champs), recursivement. */
const normalize = (value) => {
  if (Array.isArray(value)) return value.map(normalize);
  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [snake(key), normalize(item)]),
    );
  }
  return value;
};

/** Normalise les valeurs d'une table indexee par identifiant (cles gardees). */
const mapValues = (record, fn) =>
  Object.fromEntries(Object.entries(record).map(([key, value]) => [key, fn(value, key)]));

const server = await createServer({
  server: { middlewareMode: true },
  appType: "custom",
  logLevel: "error",
});
try {
  const load = (path) => server.ssrLoadModule(path);
  const buildings = await load("/src/content/buildings.ts");
  const prices = await load("/src/content/prices.ts");
  const techs = await load("/src/content/techs.ts");
  const progression = await load("/src/content/progression.ts");
  const residence = await load("/src/content/residence.ts");
  const research = await load("/src/content/research.ts");
  const conservation = await load("/src/content/conservation.ts");
  const heating = await load("/src/content/heating.ts");
  const roads = await load("/src/content/roads.ts");
  const water = await load("/src/content/water.ts");
  const seasons = await load("/src/content/seasons.ts");
  const gathering = await load("/src/content/gathering.ts");
  const openings = await load("/src/content/openings.ts");
  const world = await load("/src/content/world.ts");

  const buildingTypes = Object.keys(buildings.BUILDING_DEFINITIONS);

  const materialCosts = [];
  const stoneCosts = [];
  for (const type of buildingTypes) {
    for (const age of AGES) {
      materialCosts.push({ type, age, ...prices.buildingMaterialCost(type, age) });
      stoneCosts.push({ type, age, stone: prices.buildingStoneCost(type, age) });
    }
  }

  const oracle = {
    buildings: mapValues(buildings.BUILDING_DEFINITIONS, (definition) =>
      normalize({
        ...definition,
        requiredAge: definition.requiredAge ?? 1,
        requiresTech: definition.requiresTech ?? "",
      }),
    ),
    material_costs: materialCosts,
    stone_costs: stoneCosts,
    requiring_tech: mapValues(techs.TECH_DEFINITIONS, (_, id) => buildings.buildingsRequiringTech(id)),
    techs: mapValues(techs.TECH_DEFINITIONS, (definition) =>
      normalize({
        ...definition,
        requires: definition.requires ?? "",
        shipped: definition.shipped ?? true,
      }),
    ),
    progression: {
      starting_age: progression.STARTING_AGE,
      max_age: progression.maxAge(),
      age_names: progression.AGE_NAMES,
      age_milestones: mapValues(progression.AGE_MILESTONES, (list) =>
        list.map((milestone) =>
          normalize({
            ...milestone,
            buildingType: milestone.buildingType ?? "",
            resource: milestone.resource ?? "",
            ticks: milestone.ticks ?? 0,
          }),
        ),
      ),
    },
    residence: {
      levels: residence.RESIDENCE_LEVELS.map(normalize),
      starting_level: residence.RESIDENCE_STARTING_LEVEL,
      max_level: residence.maxResidenceLevel(),
      definitions: RESIDENCE_LEVELS.map((level) => ({
        level,
        definition: normalize(residence.residenceLevelDefinition(level) ?? null),
      })),
    },
    research: normalize(research.RESEARCH_SPEED),
    conservation: {
      food_spoilage_rate_per_tick: conservation.FOOD_SPOILAGE_RATE_PER_TICK,
      lean_season_spoilage_surcharge: conservation.LEAN_SEASON_SPOILAGE_SURCHARGE,
    },
    heating: {
      house_chest_wood_by_age: heating.HOUSE_CHEST_WOOD_BY_AGE,
      wood_per_carrier_per_tick: heating.WOOD_PER_CARRIER_PER_TICK,
      houses_per_carrier: heating.HOUSES_PER_CARRIER,
      population_per_carrier: heating.POPULATION_PER_CARRIER,
      heating_satisfaction_bonus: heating.HEATING_SATISFACTION_BONUS,
    },
    roads: {
      money_cost_per_cell: roads.ROAD_MONEY_COST_PER_CELL,
      costs: ROAD_AGES.map((age) => ({
        age,
        cost: roads.roadMoneyCostPerCell({ age }),
      })),
    },
    water_labels: Object.fromEntries(
      WATER_LEVELS.map((level) => [level, water.pressureLevelLabel(level)]),
    ),
    seasons: {
      length_ticks: seasons.SEASON_LENGTH_TICKS,
      seasons: seasons.SEASONS.map(normalize),
      lean_idle_farm_share: seasons.LEAN_SEASON_IDLE_FARM_SHARE,
      lean_affordable_stock_share: seasons.LEAN_SEASON_AFFORDABLE_STOCK_SHARE,
    },
    gathering: {
      food_ground_amount_per_cell: gathering.FOOD_GROUND_AMOUNT_PER_CELL,
      d2_food_grounds: gathering.D2_FOOD_GROUNDS,
      game_ground_amount_per_cell: gathering.GAME_GROUND_AMOUNT_PER_CELL,
      game_reproduction_min_share: gathering.GAME_REPRODUCTION_MIN_SHARE,
      food_per_hunting_camp_per_tick: gathering.FOOD_PER_HUNTING_CAMP_PER_TICK,
      game_herd_range: gathering.GAME_HERD_RANGE,
      game_herd_move_every: gathering.GAME_HERD_MOVE_EVERY,
      game_herd_move_chance: gathering.GAME_HERD_MOVE_CHANCE,
      food_ground_regrowth_ticks: gathering.FOOD_GROUND_REGROWTH_TICKS,
      food_ground_winter_regrowth_ticks: gathering.FOOD_GROUND_WINTER_REGROWTH_TICKS,
    },
    openings: {
      d2_opening: normalize(openings.D2_OPENING),
      start_kit: normalize(openings.START_KIT),
    },
    world: normalize(world.SHIPPED_WORLD_CONFIG),
  };

  const dir = new URL("../../godot/tests/fixtures/", import.meta.url);
  mkdirSync(dir, { recursive: true });
  writeFileSync(new URL("content_oracle.json", dir), JSON.stringify(oracle, null, 2) + "\n");
  console.log("oracle ecrit : content_oracle.json");
} finally {
  await server.close();
}
