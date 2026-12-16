#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/storage`.
 * Appelle les capacites et `clampStorage` de l'ancien code sur des etats
 * partiels (rules, buildings, resources) et ecrit les cas dans
 * godot/tests/fixtures/storage_oracle.json. Les cles passent en snake_case.
 *
 * Usage : node tools/godot/gen-storage-oracle.mjs
 */
import { writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "vite";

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

const server = await createServer({
  server: { middlewareMode: true },
  appType: "custom",
  logLevel: "error",
});
try {
  const storage = await server.ssrLoadModule("/src/domain/storage/storage.ts");
  const difficulties = await server.ssrLoadModule("/src/content/difficulties.ts");
  const rules = difficulties.resolveRules("standard");

  const cases = CASES.map((item) => {
    const buildings = Object.fromEntries(
      item.buildings.map((building, index) => [`b-${index}`, building]),
    );
    const state = { rules, buildings, resources: { ...item.resources } };
    const waste = storage.clampStorage(state);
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
        waste: normalize(waste),
        resources_after: state.resources,
      },
    };
  });

  const oracle = { cases };
  const dir = new URL("../../godot/tests/fixtures/", import.meta.url);
  mkdirSync(dir, { recursive: true });
  writeFileSync(new URL("storage_oracle.json", dir), JSON.stringify(oracle, null, 2) + "\n");
  console.log("oracle ecrit : storage_oracle.json");
} finally {
  await server.close();
}
