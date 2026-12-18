import { describe, expect, it } from "vitest";
import type { GameState } from "@/domain/simulation/state.js";
import { applyCommand } from "@/domain/simulation/commands.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import { getColonyStats } from "@/application/queries/stats.js";
import {
  BASE_MATERIAL_CAPACITY,
  MATERIAL_PER_DEPOT,
  MATERIAL_PER_LARGE_DEPOT,
  clampStorage,
  foodCapacity,
  materialCapacity,
  waterCapacity,
} from "@/domain/storage/storage.js";
import { freeCell, grantTech, mustOk, stripToAnchor , stockedState} from "./helpers.js";

const CONFIG = { seed: "storage-test", width: 16, height: 16 };

function freshState(): GameState {
  return stockedState(CONFIG);
}

/** Funded isolated colony, then an operational warehouse (2-tick build). */
function placeWarehouse(state: GameState): string {
  stripToAnchor(state);
  grantTech(state, "masonry"); // Step179 : l'entrepôt demande Maçonnerie
  state.resources.money = 1000;
  state.resources.planks = 10;
  const spot = freeCell(state);
  mustOk(applyCommand(state, { kind: "placeBuilding", type: "warehouse", x: spot.x, y: spot.y }));
  stepTicks(state, 2);
  const id = Object.keys(state.buildings).find((k) => state.buildings[k]?.type === "warehouse");
  if (!id) throw new Error("warehouse missing");
  return id;
}

describe("material capacity — the depot (Step188)", () => {
  it("caps wood, stone and planks at the base, and wastes the overflow", () => {
    const state = freshState();
    stripToAnchor(state);
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY);
    state.resources.wood = BASE_MATERIAL_CAPACITY + 40;
    state.resources.stone = BASE_MATERIAL_CAPACITY + 2;
    state.resources.planks = BASE_MATERIAL_CAPACITY;
    expect(clampStorage(state)).toMatchObject({ woodWasted: 40, stoneWasted: 2, planksWasted: 0 });
    expect(state.resources).toMatchObject({
      wood: BASE_MATERIAL_CAPACITY,
      stone: BASE_MATERIAL_CAPACITY,
      planks: BASE_MATERIAL_CAPACITY,
    });
  });

  it("raises the ceiling by one step per operational depot, and loses it when mothballed", () => {
    const state = freshState();
    stripToAnchor(state);
    state.resources.wood = 20; // le dépôt coûte 5 bois
    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "depot", x: spot.x, y: spot.y }));
    stepTicks(state, 2); // operational
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY + MATERIAL_PER_DEPOT);

    state.resources.wood = BASE_MATERIAL_CAPACITY + MATERIAL_PER_DEPOT;
    expect(clampStorage(state).woodWasted).toBe(0);

    const depot = Object.values(state.buildings).find((b) => b.type === "depot");
    if (!depot) throw new Error("depot missing");
    mustOk(applyCommand(state, { kind: "setBuildingActive", id: depot.id, active: false }));
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY);
    expect(clampStorage(state).woodWasted).toBe(MATERIAL_PER_DEPOT);
  });
});

describe("large depot — the Age-2 storehouse (Step189)", () => {
  it("is refused before Age 2 and before Masonry, pays planks and stone, then lifts the ceiling three depots' worth", () => {
    const state = freshState();
    stripToAnchor(state);
    state.resources.planks = 4;
    state.resources.stone = 8;
    const spot = freeCell(state);
    expect(
      applyCommand(state, { kind: "placeBuilding", type: "largeDepot", x: spot.x, y: spot.y }),
    ).toEqual({ ok: false, reason: "techLocked" });

    const stoneAge = freshState();
    stoneAge.age = 1;
    stoneAge.resources.planks = 4;
    stoneAge.resources.stone = 8;
    const old = freeCell(stoneAge);
    expect(
      applyCommand(stoneAge, { kind: "placeBuilding", type: "largeDepot", x: old.x, y: old.y }),
    ).toEqual({ ok: false, reason: "ageLocked" });

    grantTech(state, "masonry");
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "largeDepot", x: spot.x, y: spot.y }));
    expect(state.resources).toMatchObject({ planks: 0, stone: 0 });
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY); // under construction
    stepTicks(state, 2);
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY + MATERIAL_PER_LARGE_DEPOT);
    expect(MATERIAL_PER_LARGE_DEPOT).toBe(3 * MATERIAL_PER_DEPOT);

    state.resources.wood = BASE_MATERIAL_CAPACITY + MATERIAL_PER_LARGE_DEPOT + 30;
    expect(clampStorage(state).woodWasted).toBe(30);

    const depot = Object.values(state.buildings).find((b) => b.type === "largeDepot");
    if (!depot) throw new Error("large depot missing");
    mustOk(applyCommand(state, { kind: "setBuildingActive", id: depot.id, active: false }));
    expect(materialCapacity(state)).toBe(BASE_MATERIAL_CAPACITY);
  });
});

describe("storage capacity (Step031)", () => {
  it("counts operational warehouses only, gates on planks, and reaches the stats surface", () => {
    const state = freshState();
    const id = placeWarehouse(state);
    // Step169: the base reserve is ONE SEASON at the Age-1 door (20 mouths x
    // 30 ticks = 600), food and water alike; one warehouse adds 600 / 400.
    expect(foodCapacity(state)).toBe(1200);
    expect(waterCapacity(state)).toBe(1000);
    expect(getColonyStats(state)).toMatchObject({ foodCapacity: 1200, waterCapacity: 1000 });

    mustOk(applyCommand(state, { kind: "setBuildingActive", id, active: false }));
    expect(foodCapacity(state)).toBe(600);
    expect(waterCapacity(state)).toBe(600);

    const building = freshState();
    stripToAnchor(building);
    grantTech(building, "masonry"); // Step179 : l'entrepôt demande Maçonnerie
    building.resources.money = 1000;
    building.resources.planks = 10;
    const spot = freeCell(building);
    mustOk(applyCommand(building, { kind: "placeBuilding", type: "warehouse", x: spot.x, y: spot.y }));
    expect(foodCapacity(building)).toBe(600); // under construction adds nothing

    const broke = freshState();
    stripToAnchor(broke);
    grantTech(broke, "masonry"); // la porte mesurée ici est celle des planches
    broke.resources.money = 1000;
    broke.resources.planks = 0;
    const other = freeCell(broke);
    expect(
      applyCommand(broke, { kind: "placeBuilding", type: "warehouse", x: other.x, y: other.y }).ok,
    ).toBe(false); // warehouse placement requires planks (industry gate)
  });

  it("discards overflow, clamps after consumption, and never exceeds capacity", () => {
    const overflow = freshState();
    stripToAnchor(overflow);
    // Step188 : ce cas parle de la nourriture et de l'eau ; les matériaux sont
    // mis à zéro pour que leur propre débordement ne brouille pas la lecture.
    overflow.resources.wood = 0;
    overflow.resources.stone = 0;
    overflow.resources.planks = 0;
    overflow.resources.food = 700;
    overflow.resources.water = 700;
    expect(clampStorage(overflow)).toEqual({
      foodWasted: 100,
      waterWasted: 100,
      woodWasted: 0,
      stoneWasted: 0,
      planksWasted: 0,
    });
    expect(overflow.resources).toMatchObject({ food: 600, water: 600 });

    const pinned = freshState();
    stripToAnchor(pinned);
    pinned.population = 0; // no consumption: pure production vs cap
    pinned.resources.food = 600;
    pinned.resources.water = 600;
    stepTicks(pinned, 1); // colony-center trickle +1, then clamp
    // Step101: conservation needs inhabitants, and this colony has none, so
    // the 601 units are clamped to the cap untouched: the granary pins at
    // 600. Water is unchanged (no degradation) and pins at 600 the same way.
    expect(pinned.resources).toMatchObject({ food: 600, water: 600 });

    const grown = freshState();
    stepTicks(grown, 50);
    expect(grown.resources.food).toBeLessThanOrEqual(foodCapacity(grown));
    expect(grown.resources.water).toBeLessThanOrEqual(waterCapacity(grown));
  });

});
