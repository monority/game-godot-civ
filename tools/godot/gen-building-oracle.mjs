#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/building`.
 * Appelle les constantes, `createBuilding`, `isWorking`, `isFoodPost` et
 * `countActiveOfType` de l'ancien code et ecrit les cas dans
 * godot/tests/fixtures/building_oracle.json. Les cles passent en snake_case.
 *
 * Usage : node tools/godot/gen-building-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

/** Filtres nommes : l'oracle porte un nom, le test Godot construit le Callable. */
const FILTERS = {
  none: undefined,
  staffed: (building) => building.staffed,
  active: (building) => building.active,
};

const COUNT_BUILDINGS = [
  { type: "warehouse", status: "operational", active: true, staffed: true },
  { type: "warehouse", status: "operational", active: true, staffed: false },
  { type: "warehouse", status: "operational", active: false, staffed: true },
  { type: "warehouse", status: "underConstruction", active: true, staffed: true },
  { type: "depot", status: "operational", active: true, staffed: true },
];

const WORKING_CASES = [];
for (const status of ["operational", "underConstruction"]) {
  for (const active of [true, false]) {
    for (const staffed of [true, false]) {
      WORKING_CASES.push({ status, active, staffed });
    }
  }
}

await with_modules(async (load) => {
  const building = await load("/src/domain/building/building.ts");
  const content = await load("/src/content/buildings.ts");

  const types = Object.keys(content.BUILDING_DEFINITIONS);
  const create_cases = types.map((type, index) => {
    const id = "b-" + type;
    const x = index - 6;
    const y = index + 1;
    return {
      id,
      type,
      x,
      y,
      expected: normalize(building.createBuilding(id, type, x, y)),
    };
  });

  const is_working_cases = WORKING_CASES.map((fields) => ({
    ...fields,
    expected: building.isWorking(fields),
  }));

  const is_food_post = Object.fromEntries(
    types.map((type) => [type, building.isFoodPost(type)]),
  );

  const count_buildings = Object.fromEntries(
    COUNT_BUILDINGS.map((item, index) => ["b-" + index, item]),
  );
  const count_cases = [];
  for (const type of ["warehouse", "depot"]) {
    for (const [filter, where] of Object.entries(FILTERS)) {
      count_cases.push({
        name: `${type}_${filter}`,
        type,
        filter,
        expected: building.countActiveOfType(count_buildings, type, where),
      });
    }
  }

  write_oracle("building", {
    constants: {
      colony_center_id: building.COLONY_CENTER_ID,
      starting_depot_id: building.STARTING_DEPOT_ID,
    },
    create_cases,
    is_working_cases,
    is_food_post,
    count_buildings: COUNT_BUILDINGS,
    count_cases,
  });
});
