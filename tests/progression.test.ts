import { describe, expect, it } from "vitest";
import { cellKey } from "@/domain/shared/cells.js";
import { type GameState } from "@/domain/simulation/state.js";
import { applyCommand } from "@/domain/simulation/commands.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import { AGE_MILESTONES } from "@/content/progression.js";
import { TECH_DEFINITIONS } from "@/content/techs.js";
import { canAdvanceAge } from "@/domain/progression/progression.js";
import { hasTech } from "@/domain/progression/progression.js";
import { satisfactionPalier } from "@/domain/population/satisfaction.js";
import { DISCONTENT_THRESHOLD } from "@/domain/population/needs.js";
import { SAVE_VERSION, parseSave, serialize } from "@/application/persistence/save.js";
import {
  stockedState,
  adjacentFree,
  freeCell,
  grantTech,
  mustOk,
  researchNow,
  stripToAnchor,
} from "./helpers.js";

const CONFIG = { seed: "progression-test", width: 16, height: 16 };

function freshState(): GameState {
  return stockedState(CONFIG);
}

function staffedBuilding(state: GameState, type: "farm" | "workshop"): void {
  const road = freeCell(state);
  mustOk(applyCommand(state, { kind: "placeRoads", cells: [cellKey(road.x, road.y)] }));
  const adj = adjacentFree(state, road.x, road.y);
  mustOk(applyCommand(state, { kind: "placeBuilding", type, x: adj.x, y: adj.y }));
}

describe("technology research", () => {
  it("pays once, records, and refuses unknown, later-age and unaffordable techs", () => {
    const state = freshState();
    // The stocked fixture is an Age-2 colony (2026-12-04); this test is about
    // the AGE gate, so it starts where the gate is still shut.
    state.age = 1;
    state.resources.money = 100;
    // Age 1 buys knowledge with TIMBER (2026-12-04): masonry is 10 wood and no
    // money at all, so the treasury must not move. Step183 (propriétaire,
    // 2026-12-11 : « Crop rotation est pour moi age 2 ») : c'est la SEULE techno
    // que l'âge 1 propose encore, puisque la rotation des cultures améliore des
    // fermes qui n'existent qu'à l'âge 2.
    const wood = state.resources.wood;
    mustOk(applyCommand(state, { kind: "researchTech", techId: "masonry" }));
    // 2026-12-11 : la commande PAIE et ouvre le projet ; les ticks livrent.
    expect(state.research).toEqual({ techId: "masonry", progress: 0 });
    expect(state.researchedTechs).toEqual([]);
    expect(state.resources.money).toBe(100);
    expect(state.resources.wood).toBe(wood - 10);
    // Un seul projet à la fois : la seconde commande est refusée, sans frais.
    expect(applyCommand(state, { kind: "researchTech", techId: "masonry" })).toEqual({
      ok: false,
      reason: "researchInProgress",
    });
    expect(state.resources.wood).toBe(wood - 10);
    const stoneTicks = TECH_DEFINITIONS.masonry?.researchTicks;
    if (stoneTicks === undefined) throw new Error("masonry left the catalogue");
    stepTicks(state, stoneTicks);
    expect(state.researchedTechs).toEqual(["masonry"]);
    expect(state.research).toBeNull();
    expect(
      applyCommand(state, { kind: "researchTech", techId: "masonry" }),
    ).toEqual({ ok: false, reason: "alreadyResearched" });
    expect(state.researchedTechs).toHaveLength(1);

    expect(applyCommand(state, { kind: "researchTech", techId: "nope" })).toEqual({
      ok: false,
      reason: "unknownTech",
    });
    expect(
      applyCommand(state, { kind: "researchTech", techId: "irrigation" }),
    ).toEqual({ ok: false, reason: "techRequiresLaterAge" });
    // Step183 : la rotation des cultures est une techno d'ÂGE 2 elle aussi —
    // l'âge est un minimum, donc elle est refusée ici pour la même raison.
    expect(
      applyCommand(state, { kind: "researchTech", techId: "cropRotation" }),
    ).toEqual({ ok: false, reason: "techRequiresLaterAge" });

    // age-2 techs unlock after advancing, and an unaffordable one is a timber
    // shortage, not a purse one.
    state.age = 2;
    state.resources.money = 200;
    state.resources.wood = 3;
    expect(applyCommand(state, { kind: "researchTech", techId: "cropRotation" })).toEqual({
      ok: false,
      reason: "insufficientWood",
    });
    state.resources.wood = 20;
    researchNow(state, "cropRotation");
    researchNow(state, "irrigation");
    expect(hasTech(state, "irrigation")).toBe(true);
  });

  // 2026-12-11 : des prérequis entre technos, sans monnaie de plus. Le refus
  // arrive avant le prix (une techno qu'on ne peut pas tenter ne doit rien
  // coûter), et une techno d'un âge passé reste achetable plus tard.
  it("refuses a technology whose prerequisite is missing, before charging", () => {
    const state = freshState();
    state.age = 2;
    state.resources.money = 400;
    const money = state.resources.money;
    expect(
      applyCommand(state, { kind: "researchTech", techId: "irrigation" }),
    ).toEqual({ ok: false, reason: "techRequiresTech" });
    expect(state.resources.money).toBe(money);
    expect(hasTech(state, "irrigation")).toBe(false);

    // Rotation des cultures est une techno d'âge 2 (Step183) : son âge est un
    // minimum, pas une fenêtre. Les projets se suivent (un seul à la fois),
    // chacun livré par ses ticks.
    researchNow(state, "cropRotation");
    researchNow(state, "irrigation");
    expect(hasTech(state, "irrigation")).toBe(true);
  });

  it("keeps every prerequisite in the catalogue and never in a later age", () => {
    // La liste est filtrée puis pinnée : une boucle qui saute les entrées sans
    // prérequis ne prouve rien le jour où le catalogue n'en a plus (audit R4/R5).
    const withPrerequisite = Object.values(TECH_DEFINITIONS).filter(
      (tech) => tech.requires !== undefined,
    );
    expect(withPrerequisite.length).toBe(4);
    for (const tech of withPrerequisite) {
      const requires = TECH_DEFINITIONS[tech.requires!];
      expect(requires, `${tech.id} requires an unknown ${tech.requires}`).toBeDefined();
      expect(requires!.age, `${tech.id} requires a later age`).toBeLessThanOrEqual(
        tech.age,
      );
    }
  });

  it("tradeRoutes adds +1 commerce per connected workshop", () => {
    const state = freshState();
    stripToAnchor(state);
    // L'entretien (et donc la ligne « taxes + commerce − entretien » que ce
    // test lit) commence à l'âge 3 (propriétaire, 2026-12-05).
    state.age = 3;
    state.population = 0;
    state.resources.money = 300;
    state.resources.water = 2;
    staffedBuilding(state, "workshop");
    state.population = 8; // unlocks the commerce floor (Step021 gate)
    // tradeRoutes is bought with 12 wood in Age 1 (2026-12-04), and the wood is
    // then removed: the plank throughput bonus (+2 commerce) would ride on top
    // of the tech's +1 and hide the rule under test.
    state.resources.wood = 12;
    stepTicks(state, 2); // operational, connected, vacant
    researchNow(state, "tradeRoutes");
    state.resources.wood = 0;
    const before = state.resources.money;
    stepTicks(state, 1);
    // +8 taxes +3 commerce (2 base + 1 tech) −1 maintenance → net +10
    expect(state.resources.money).toBe(before + 10);
  });
});


/**
 * Step167 P4 — the age doors (owner decisions D8, 2026-12-08): 20 mouths then
 * 50, each with a satisfaction band held long enough to be a village and not a
 * photograph. The four Step154 rows they replace measured the D2 board that no
 * longer ships, and the granary row was measured IMPOSSIBLE on the empty one:
 * the village of Step167 reaches 56 mouths at 100 % and can never hold 100
 * food, because it eats 56 a tick.
 */
const milestonesOf = (age: number) => AGE_MILESTONES[age] ?? [];

describe("age doors (Step167 P4)", () => {
  it("asks a self-feeding village and a held band to leave Age 1, then 50 and a better band", () => {
    // Step179 L5: the doors also count technologies — one at Age 1 (of the two
    // it offers at 10 wood), two at Age 2 (of the four it offers at 150 $).
    // Step184 (2026-12-12) : l'âge 1 demande aussi de quoi se nourrir — 24
    // bouches ET 200 de réserve, mesuré **t57** avec le joueur livré. Le
    // plafond de 60 ticks est celui du contrat de session (`first season`), pas
    // une préférence : la porte a été mesurée sous lui, pas au-delà.
    expect(milestonesOf(1).map((m) => [m.id, m.dimension, m.threshold, m.ticks])).toEqual([
      ["pop28", "population", 24, undefined],
      ["granier200", "stock", 200, undefined],
      ["satCorrect", "satisfaction", 70, 30],
      ["tech1", "techs", 1, undefined],
    ]);
    expect(milestonesOf(2).map((m) => [m.id, m.dimension, m.threshold, m.ticks])).toEqual([
      ["pop50", "population", 50, undefined],
      ["satProspere", "satisfaction", 85, 60],
      ["tech2", "techs", 2, undefined],
    ]);
  });

  it("reads its two bands off the bar's own floors, never a second scale", () => {
    // The door's threshold must BE the band's floor: 70 is exactly `correct`,
    // 85 exactly `prospere`, and one point under each is the band below. If the
    // paliers ever move, this fails instead of silently asking another bar.
    // Step184 : les lignes se lisent par DIMENSION, pas par position — la porte
    // de l'âge 1 porte désormais quatre lignes et la satisfaction n'y est plus
    // la deuxième (`granier200` s'est glissée devant elle).
    for (const age of [1, 2] as const) {
      const threshold =
        milestonesOf(age).find((m) => m.dimension === "satisfaction")?.threshold ?? 0;
      expect(threshold).toBeGreaterThan(0);
      expect(satisfactionPalier(threshold, DISCONTENT_THRESHOLD)).toBe(
        age === 1 ? "correct" : "prospere",
      );
      expect(satisfactionPalier(threshold - 1, DISCONTENT_THRESHOLD)).not.toBe(
        age === 1 ? "correct" : "prospere",
      );
    }
  });

  it("stays shut while the band has not been held, and opens when it has", () => {
    const state = freshState();
    state.age = 1;
    state.population = 24; // Step184 : 24 mouths and a full pair of hands
    state.resources.food = 200; // Step184 : the door also asks for a larder
    state.satisfaction = 100;
    state.satisfactionPalierTicks = 29;
    grantTech(state, "cropRotation"); // Step179 L5: the door asks one technology
    expect(canAdvanceAge(state)).toBe(false); // one tick of band missing
    state.satisfactionPalierTicks = 30;
    expect(canAdvanceAge(state)).toBe(true);

    // Step179 L5: the same village with everything held but no research stays
    // shut — the technology row is a condition, not a caption.
    state.researchedTechs = [];
    expect(canAdvanceAge(state)).toBe(false);
    grantTech(state, "masonry");
    expect(canAdvanceAge(state)).toBe(true);
    state.researchedTechs = ["cropRotation"];

    // 23 mouths, 100 %: the bar is perfect and the village is still a hamlet.
    state.population = 23;
    expect(canAdvanceAge(state)).toBe(false);

    // 24 mouths, a full band, but an empty larder: the village is not feeding
    // itself yet, so the age does not end (Step184).
    state.population = 24;
    state.resources.food = 199;
    expect(canAdvanceAge(state)).toBe(false);
    state.resources.food = 200;
    expect(canAdvanceAge(state)).toBe(true);

    // 24 mouths at 60 %: people are there, the band is not.
    state.satisfaction = 60;
    expect(canAdvanceAge(state)).toBe(false);
  });

  it("asks more of Age 2 than of Age 1, and never less", () => {
    const state = freshState();
    state.age = 2;
    state.population = 50;
    state.satisfaction = 85;
    state.satisfactionPalierTicks = 59;
    grantTech(state, "cropRotation");
    grantTech(state, "masonry"); // Step179 L5: the door asks two technologies
    expect(canAdvanceAge(state)).toBe(false);
    state.satisfactionPalierTicks = 60;
    expect(canAdvanceAge(state)).toBe(true);
    state.population = 49;
    expect(canAdvanceAge(state)).toBe(false);
    // One technology short: the rest of the village is exactly the same.
    state.population = 50;
    state.researchedTechs = ["cropRotation"];
    expect(canAdvanceAge(state)).toBe(false);
  });
});

describe("progression persistence", () => {
  it("round-trips age + techs, migrates v15, rejects unknown techs, and stays deterministic", () => {
    // v28 (Step176, 2026-12-10): the wood chest of each house.
    expect(SAVE_VERSION).toBe(29);
    const state = freshState();
    state.age = 2;
    state.researchedTechs = ["cropRotation", "masonry"];
    const restored = parseSave(serialize(state));
    expect(restored).toEqual(state);

    const v15state = freshState();
    v15state.resources.money = 77;
    const doc = serialize(v15state) as unknown as Record<string, unknown>;
    const v15 = { ...doc, formatVersion: 15 } as Record<string, unknown>;
    delete v15.age;
    delete v15.researchedTechs;
    const migrated = parseSave(v15);
    expect(migrated.age).toBe(1);
    expect(migrated.researchedTechs).toEqual([]);
    expect(migrated.resources.money).toBe(77);
    expect(migrated.pollution).toBe(0);

    const corrupt = { ...(serialize(freshState()) as unknown as Record<string, unknown>), researchedTechs: ["teleportation"] };
    expect(() => parseSave(corrupt)).toThrow(/unknown tech/);

    const a = freshState();
    const b = freshState();
    for (const s of [a, b]) {
      s.resources.money = 300;
      applyCommand(s, { kind: "researchTech", techId: "cropRotation" });
      applyCommand(s, { kind: "researchTech", techId: "masonry" });
      stepTicks(s, 5);
    }
    expect(b).toEqual(a);
  });
});
