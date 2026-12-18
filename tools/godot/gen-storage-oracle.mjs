#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/storage`.
 * Appelle les capacites et `clampStorage` de l'ancien code sur des etats
 * partiels (rules, buildings, resources) et ecrit les cas dans
 * godot/tests/fixtures/storage_oracle.json. Les cles passent en snake_case.
 *
 * Usage : node tools/godot/gen-storage-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

const warehouseUp = { type: "warehouse", status: "operational", active: true };
const warehouseOff = { type: "warehouse", status: "operational", active: false };
const warehouseWip = { type: "warehouse", status: "underConstruction", active: true };
const depotUp = { type: "depot", status: "operational", active: true };
const largeDepotUp = { type: "largeDepot", status: "operational", active: true };
const largeDepotOff = { type: "largeDepot", status: "operational", active: false };
const house = { type: "house", status: "operational", active: true };

const CASES = [
  {
    name: "empty_overflow",
    buildings: [],
    resources: { food: 700, water: 700, wood: 190, stone: 152, planks: 150 },
  },
  {
    name: "warehouse_active",
    buildings: [warehouseUp],
    resources: { food: 1300, water: 1050, wood: 150, stone: 150, planks: 150 },
  },
  {
    name: "warehouse_wip_and_off",
    buildings: [warehouseWip, warehouseOff],
    resources: { food: 610, water: 600, wood: 0, stone: 0, planks: 0 },
  },
  {
    name: "depot_active",
    buildings: [depotUp],
    resources: { food: 0, water: 0, wood: 300, stone: 320, planks: 300 },
  },
  {
    name: "two_depots_and_large_depot",
    buildings: [depotUp, depotUp, largeDepotUp],
    resources: { food: 0, water: 0, wood: 950, stone: 900, planks: 899 },
  },
  {
    name: "large_depot_off",
    buildings: [largeDepotOff],
    resources: { food: 0, water: 0, wood: 151, stone: 150, planks: 150 },
  },
  {
    name: "house_is_ignored",
    buildings: [house],
    resources: { food: 600, water: 600, wood: 150, stone: 150, planks: 150 },
  },
];

/** Les pertes de l'ancien code, nommees comme les champs de `Storage.Waste`. */
const wasteFields = (waste) => {
  const fields = normalize(waste);
  return {
    food: fields.food_wasted,
    water: fields.water_wasted,
    wood: fields.wood_wasted,
    stone: fields.stone_wasted,
    planks: fields.planks_wasted,
  };
};

await with_modules(async (load) => {
  const storage = await load("/src/domain/storage/storage.ts");
  const difficulties = await load("/src/content/difficulties.ts");
  const rules = difficulties.resolveRules("standard");

  const cases = CASES.map((item) => {
    const buildings = Object.fromEntries(
      item.buildings.map((building, index) => [`b-${index}`, building]),
    );
    const state = { rules, buildings, resources: { ...item.resources } };
    const waste = wasteFields(storage.clampStorage(state));
    return {
      name: item.name,
      buildings: item.buildings,
      resources: item.resources,
      expected: {
        capacities: {
          food: storage.foodCapacity(state),
          water: storage.waterCapacity(state),
          material: storage.materialCapacity(state),
        },
        waste,
        resources_after: state.resources,
      },
    };
  });

  write_oracle("storage", { cases });
});
