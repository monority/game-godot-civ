import { describe, expect, it } from "vitest";
import { BUILDING_DETAIL } from "@/app/ui/copy/buildings.js";
import { buildingLabel, buildingStatusLine } from "@/app/ui/copy/inspection.js";
import { RESIDENCE_LEVELS } from "@/content/residence.js";
import {
  FOOD_PER_COLONIST_PER_TICK,
  FOOD_PER_FARM_PER_TICK,
  WATER_PER_SERVED_COLONIST_PER_TICK,
  WATER_PER_WELL_PER_TICK,
} from "@/domain/production/production.js";
import { FOOD_PER_GATHERING_HUT_PER_TICK } from "@/domain/production/gathering.js";
import {
  FOOD_PER_HUNTING_CAMP_PER_TICK,
  GAME_REPRODUCTION_MIN_SHARE,
} from "@/content/gathering.js";
import {
  STONE_PER_QUARRY_PER_TICK,
  WOOD_PER_COLONY_CENTER_PER_TICK,
  WOOD_PER_LUMBER_CAMP_PER_TICK,
} from "@/domain/production/extraction.js";
import {
  PLANKS_PER_WORKSHOP_PER_TICK,
  WOOD_PER_PLANK_BATCH,
} from "@/domain/production/transformation.js";
import { COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK } from "@/domain/economy/economy.js";
import { pollutionContributionPerTick } from "@/domain/environment/environment.js";
import { WOOD_REGROWTH_PER_PARK_PER_TICK } from "@/domain/resource/forest.js";
import {
  BASE_FOOD_CAPACITY,
  BASE_MATERIAL_CAPACITY,
  BASE_WATER_CAPACITY,
  FOOD_PER_WAREHOUSE,
  MATERIAL_PER_DEPOT,
  MATERIAL_PER_LARGE_DEPOT,
  WATER_PER_WAREHOUSE,
} from "@/domain/storage/storage.js";

/**
 * The inspection lines must say the numbers the simulation APPLIES (Step172).
 *
 * Step170 had already fixed one line by hand (the warehouse still said
 * "base 2 400 / 1 600" two lots after the caps became 600 / 600). The other
 * eleven carried numbers copied from the law, and a copy cannot follow a
 * rebalance. The texts now read their sources; this guard compares each figure
 * it shows with the figure the law holds, so a hard-coded value that drifts
 * fails here instead of lying to the player.
 */
describe("the building copy reads the law, it does not copy it", () => {
  it("says the beds of every rung, from the ladder itself", () => {
    for (const { housing } of RESIDENCE_LEVELS) {
      expect(BUILDING_DETAIL.residence).toContain(`${String(housing)} lits`);
    }
    expect(BUILDING_DETAIL.residence).toContain(String(FOOD_PER_COLONIST_PER_TICK));
    expect(BUILDING_DETAIL.residence).toContain(
      String(WATER_PER_SERVED_COLONIST_PER_TICK),
    );
  });

  it("says the food and water yields read by the tick", () => {
    expect(BUILDING_DETAIL.gatheringHut).toContain(
      String(FOOD_PER_GATHERING_HUT_PER_TICK),
    );
    // Step190 : le camp de chasseurs annonce son rendement, et le seuil
    // laissé au troupeau pour qu'il se reproduise (un quart, lu sur la loi).
    expect(BUILDING_DETAIL.huntingCamp).toContain(
      String(FOOD_PER_HUNTING_CAMP_PER_TICK),
    );
    expect(BUILDING_DETAIL.huntingCamp).toContain("repousse");
    expect(BUILDING_DETAIL.huntingCamp).toContain(
      `${String(Math.round(GAME_REPRODUCTION_MIN_SHARE * 100))} %`,
    );
    expect(BUILDING_DETAIL.farm).toContain(String(FOOD_PER_FARM_PER_TICK));
    expect(BUILDING_DETAIL.well).toContain(String(WATER_PER_WELL_PER_TICK));
  });

  it("says the wood, stone and centre yields read by the tick", () => {
    expect(BUILDING_DETAIL.lumberCamp).toContain(
      String(WOOD_PER_LUMBER_CAMP_PER_TICK),
    );
    expect(BUILDING_DETAIL.quarry).toContain(String(STONE_PER_QUARRY_PER_TICK));
    expect(BUILDING_DETAIL.colonyCenter).toContain(
      String(WOOD_PER_COLONY_CENTER_PER_TICK),
    );
  });

  it("says the workshop's commerce, batch, planks and emission", () => {
    expect(BUILDING_DETAIL.workshop).toContain(
      String(COMMERCE_PER_CONNECTED_WORKSHOP_PER_TICK),
    );
    expect(BUILDING_DETAIL.workshop).toContain(String(WOOD_PER_PLANK_BATCH));
    expect(BUILDING_DETAIL.workshop).toContain(
      String(PLANKS_PER_WORKSHOP_PER_TICK),
    );
    expect(BUILDING_DETAIL.workshop).toContain(
      String(pollutionContributionPerTick("workshop")),
    );
  });

  it("names a building in the player's words, never the model's", () => {
    // Step191 bis : l'inspecteur affichait `building-1 — huntingCamp ·
    // underConstruction`. Le nom vient du catalogue, l'état est en français.
    expect(
      buildingLabel({
        displayName: "Camp de chasseurs",
        status: "underConstruction",
        active: true,
        levelLine: "",
      }),
    ).toBe("Camp de chasseurs · en construction");
    expect(buildingStatusLine("Camp de chasseurs", "underConstruction")).toBe(
      "Camp de chasseurs : en construction",
    );
    expect(
      buildingLabel({
        displayName: "Maison",
        status: "operational",
        active: false,
        levelLine: "niveau 1",
      }),
    ).toBe("Maison · opérationnel · au repos · niveau 1");
  });

  it("says the park's absorption and regrowth, and the warehouses' storage", () => {
    expect(BUILDING_DETAIL.park).toContain(
      String(-pollutionContributionPerTick("park")),
    );
    expect(BUILDING_DETAIL.park).toContain(
      String(WOOD_REGROWTH_PER_PARK_PER_TICK),
    );
    expect(BUILDING_DETAIL.warehouse).toContain(String(FOOD_PER_WAREHOUSE));
    expect(BUILDING_DETAIL.warehouse).toContain(String(WATER_PER_WAREHOUSE));
    expect(BUILDING_DETAIL.warehouse).toContain(String(BASE_FOOD_CAPACITY));
    expect(BUILDING_DETAIL.warehouse).toContain(String(BASE_WATER_CAPACITY));
    // Step189 : les deux dépôts annoncent le plafond qu'ils élèvent.
    expect(BUILDING_DETAIL.depot).toContain(String(MATERIAL_PER_DEPOT));
    expect(BUILDING_DETAIL.largeDepot).toContain(String(MATERIAL_PER_LARGE_DEPOT));
    expect(BUILDING_DETAIL.largeDepot).toContain(String(BASE_MATERIAL_CAPACITY));
  });
});
