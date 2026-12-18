import { describe, expect, it } from "vitest";
import { applyCommand } from "@/domain/simulation/commands.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import type { GameState } from "@/domain/simulation/state.js";
import {
  MANOEUVRE_POOL_MAX,
  constructionSites,
  freeHands,
  manoeuvreCount,
  mannedSiteIds,
} from "@/domain/jobs/manoeuvres.js";
import { freeCell, mustOk, stockedState, stripToAnchor } from "./helpers.js";

/**
 * Step188 étape 4 — le manœuvre : les mains libres accélèrent les chantiers,
 * dans un pool borné et lu sur les drapeaux écrits par l'affectation.
 */

const CONFIG = { seed: "manoeuvres-test", width: 16, height: 16, woodDeposits: [], stoneDeposits: [] };

function board(population: number): GameState {
  const state = stockedState(CONFIG);
  stripToAnchor(state);
  state.population = population;
  return state;
}

function placeHouses(state: GameState, count: number): void {
  for (let i = 0; i < count; i++) {
    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "residence", x: spot.x, y: spot.y }));
  }
}

describe("the manœuvre pool (Step188 étape 4)", () => {
  it("is zero when no site waits, or when nobody is free", () => {
    const quiet = board(5);
    expect(constructionSites(quiet)).toHaveLength(0);
    expect(manoeuvreCount(quiet)).toBe(0);

    const busy = board(0);
    placeHouses(busy, 1);
    expect(freeHands(busy)).toBe(0);
    expect(manoeuvreCount(busy)).toBe(0);
  });

  it("gives one manœuvre per site, and never more than the free hands", () => {
    const one = board(5);
    placeHouses(one, 1);
    expect(freeHands(one)).toBe(5);
    expect(manoeuvreCount(one)).toBe(1);

    const four = board(5);
    placeHouses(four, 4);
    expect(manoeuvreCount(four)).toBe(4);

    const thin = board(2);
    placeHouses(thin, 4);
    expect(manoeuvreCount(thin)).toBe(2);
  });

  it("stops at the pool ceiling, however many hands and sites there are", () => {
    const wide = board(20);
    placeHouses(wide, 6);
    expect(manoeuvreCount(wide)).toBe(MANOEUVRE_POOL_MAX);
  });

  it("finishes a site in 2 ticks with a manœuvre, and lets it wait without one (Step188 étape 5)", () => {
    const manned = board(1);
    placeHouses(manned, 1);
    stepTicks(manned, 1); // portage des matériaux
    expect(constructionSites(manned)).toHaveLength(1);
    stepTicks(manned, 1); // construction
    expect(constructionSites(manned)).toHaveLength(0);
    expect(Object.values(manned.buildings).some((b) => b.status === "operational" && b.type === "residence")).toBe(true);

    const alone = board(0);
    placeHouses(alone, 1);
    stepTicks(alone, 4);
    expect(constructionSites(alone)).toHaveLength(1);
  });

  it("names the first sites in canonical order as the ones with a worker", () => {
    const thin = board(1);
    placeHouses(thin, 2);
    const sites = constructionSites(thin).map((site) => site.id);
    expect(sites).toHaveLength(2);
    expect([...mannedSiteIds(thin)]).toEqual([sites[0]]);

    const wide = board(2);
    placeHouses(wide, 2);
    expect([...mannedSiteIds(wide)].sort()).toEqual([...constructionSites(wide).map((s) => s.id)].sort());

    const quiet = board(2);
    expect(mannedSiteIds(quiet).size).toBe(0);
  });

  it("is deterministic: two identical boards give the same pool", () => {
    const a = board(3);
    placeHouses(a, 2);
    const b = board(3);
    placeHouses(b, 2);
    expect(manoeuvreCount(a)).toBe(manoeuvreCount(b));
    expect(manoeuvreCount(a)).toBe(2);
  });
});
