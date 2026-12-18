import { describe, expect, it } from "vitest";
import { SHIPPED_WORLD_CONFIG } from "@/content/world.js";
import { START_KIT } from "@/content/openings.js";
import { createInitialState, type GameState } from "@/domain/simulation/state.js";
import { applyCommand } from "@/domain/simulation/commands.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import { canAdvanceAge } from "@/domain/progression/progression.js";
import { TECH_DEFINITIONS } from "@/content/techs.js";
import { cellKey } from "@/domain/shared/cells.js";
import { mustOk } from "./helpers.js";
import { SHIPPED_TUNING, playGame } from "./selfplay.governor.js";

/**
 * The session contract, executable (Step147 C6, re-measured Step167-bis).
 *
 * `docs/game/12-SESSION-CONTRACT.md` §1–§3 makes four claims about the shipped
 * opening. Since Step167 the shipped opening is the EMPTY VILLAGE — the player
 * places the Center — so this file measures that board, not the D2 benchmark:
 *
 *   a. the untouched village survives 120 ticks with its five colonists — the
 *      five come from the kit, and with no house nobody has a roof, so the bar
 *      starts at 0 % and the discontent countdown runs (240 ticks); "no
 *      colonist lost" is a guard, not the challenge;
 *   b. the reference player opens the Age-1 gate within the deadline. The
 *      door asks 24 colonists, 200 of larder and the 70 % band held for 30
 *      ticks (Step184) plus one technology — never a treasury. Measured on
 *      this board on 2026-12-15 (un seul camp de bûcherons à l'âge 1, puis le
 *      camp de chasseurs sur le gibier mobile, Step191) : `ready@38`,
 *      32 colonists, 2 camps de chasseurs staffés ;
 *   c. the passive line does NOT open the gate: with no house the village also
 *      never grows, so `canAdvanceAge` stays false and the command is refused;
 *   d. research alone never opens it either: the village ships timber, so the
 *      first technologies are affordable, and buying them changes neither the
 *      people nor the roofs — the door still asks for a village.
 *
 * Step151 (2026-12-04) moved the Age-1 price from money to timber; Step154
 * moved `tradeRoutes` to Age 2; Step167 P4 replaced the research race with the
 * age's own economy. This file follows the law, not the other way round.
 *
 * The board is `SHIPPED_WORLD_CONFIG`, the one the game boots, not a fixture.
 * The guard on the tick is dated with its cause below : 120 since the reference
 * player builds ONE lumber camp in Age 1 (2026-12-15).
 */

const SESSION_TICKS = 120;
/**
 * L'échéance de la porte : de nouveau « une saison » (60 ticks), re-datée le
 * 2026-12-15 AVEC SA CAUSE.
 *
 * Step188 étape 4 (le manœuvre) : une main libre double la cadence de son
 * chantier, donc les bâtiments finissent en 1 tick au lieu de 2 et la colonie
 * monte plus vite — mesuré **t48** sur la carte livrée, avec 43 bouches, contre
 * **t95** avant (Step188 étape 2-bis, kit de 30 bois en stock). La promesse
 * « dans la première saison » tient de nouveau sur cette mesure, et l'échéance
 * redescend avec elle au lieu de rester élargie.
 *
 * Step188 étape 5 (portage des matériaux, 2026-12-15) : le chantier reprend
 * portage + construction (deux ticks sous un manœuvre), donc la porte rouvre à
 * **t95** comme avant l'étape 4.
 *
 * 2026-12-15 (propriétaire : « un camp de bûcherons puisse tenir l'âge 1
 * entièrement », sans rendre le jeu plus rapide) : le joueur de référence ne
 * pose plus qu'**un** camp à l'âge 1 (le plafond qui suit la population ne
 * s'applique qu'à partir de l'âge 2, `selfplay.governor.ts`). La porte s'ouvre
 * à **t120**, avec 60 bouches — datée avec sa cause : le jeu ne s'accélère pas,
 * il ralentit de 25 ticks, et la promesse « dans la première saison » (60 ticks)
 * ne tient plus depuis Step188 étape 5.
 *
 * 2026-12-15 (Step191) : le joueur de village chasse le gibier mobile —
 * 12 nourriture/tick par camp, plus qu'une hutte — et déplace un camp dont
 * l'aire est vidée vers une aire vivante. La porte s'ouvre à **t38**, avec
 * 32 bouches et 2 camps staffés : l'échéance redescend à cette mesure, avec
 * sa cause.
 */
const GATE_DEADLINE = 38;
/** The Age-1 door (content/progression.ts): floors of the two milestones. */
// Step184 (2026-12-12) : la porte de l'âge 1 demande 24 bouches et 200 de
// réserve — mesures de `src/content/progression.ts`, pas une seconde source.
const GATE_POPULATION = 24;
const GATE_FOOD = 200;
const GATE_SATISFACTION = 70;
const GATE_HELD_TICKS = 30;

/**
 * Le jeu livré, avec le premier acte du joueur : poser son Centre.
 *
 * 2026-12-14 (propriétaire) : « la satisfaction commence à partir du moment où
 * il y a des habitants [...] tant que le Centre n'est pas posé ». Une ligne
 * passive est donc un joueur qui a posé son Centre puis ne fait RIEN — pas un
 * joueur qui n'a pas ouvert la partie. Sans cette pose, la jauge dormait à
 * 100 % et le contrat mesurait un jeu qui n'avait pas commencé.
 */
function boot(): GameState {
  const state = createInitialState(SHIPPED_WORLD_CONFIG, { opening: "village" });
  for (let y = 0; y < state.world.height; y++) {
    for (let x = 0; x < state.world.width; x++) {
      const key = cellKey(x, y);
      if (state.world.blockedCells[key]) continue;
      if (state.woodDeposits[key] || state.stoneDeposits[key] || state.foodDeposits[key]) continue;
      mustOk(applyCommand(state, { kind: "placeBuilding", type: "colonyCenter", x, y }));
      return state;
    }
  }
  throw new Error("no free cell for the Center");
}

/** Advance one tick at a time so the population floor is observable. */
function runTicks(state: GameState, ticks: number): number {
  let floor = state.population;
  for (let i = 0; i < ticks; i++) {
    stepTicks(state, 1);
    if (state.population < floor) floor = state.population;
  }
  return floor;
}

function research(state: GameState, techId: string): void {
  mustOk(applyCommand(state, { kind: "researchTech", techId }));
  // 2026-12-11 : la recherche est un projet ; ce contrat mesure l'EFFET de la
  // techno, donc il attend la livraison au lieu de la supposer instantanée.
  for (let i = 0; i < 100 && !state.researchedTechs.includes(techId); i++) stepTicks(state, 1);
  if (!state.researchedTechs.includes(techId)) throw new Error(`research ${techId} never completed`);
}

// Step183 : la rotation des cultures est passée à l'âge 2 (propriétaire), donc
// l'âge 1 n'a plus qu'une techno. La liste reste ordonnée par âge et la boucle
// saute ce que l'âge courant ne vend pas.
const TECHS = ["masonry", "cropRotation"] as const;

describe("session contract (docs/game/12-SESSION-CONTRACT.md)", () => {
  it("passive line: 120 ticks cost nobody; the gauge announces the first departure at tick 140 (Step215)", () => {
    const state = boot();
    const floor = runTicks(state, SESSION_TICKS);

    expect(state.tick).toBe(SESSION_TICKS);
    // Step215: the gauge falls one point per tick, so the passive village stays
    // above the threshold for 50 ticks and the first departure comes at tick
    // 140 — after the 120-tick contract window. The gauge still announces it.
    expect(floor, "a passive village lost a colonist inside 120 ticks").toBe(START_KIT.population);
    expect(state.population).toBe(START_KIT.population);
    // Re-dated 2026-12-14 avec sa cause : depuis que le contrat pose le Centre
    // (la jauge ne juge qu'une colonie installée), le ruissellement du Centre
    // nourrit UNE bouche par tick (Step166). Une bouche nourrie sur cinq donne
    // une cible de 1 %, pas 0 : la jauge s'y pose et n'en descend plus.
    expect(state.satisfaction).toBe(1);
    // Nothing is produced and five mouths eat the Center's trickle: the granary
    // is empty, and nobody dies of it (Step169).
    expect(state.resources.food).toBe(0);
    // The departure is announced, not a surprise: 20 more ticks and one leaves.
    const after = runTicks(state, 20);
    expect(after).toBe(START_KIT.population - 1);
    expect(state.population).toBe(START_KIT.population - 1);
  });

  it("active line: the player opens the Age-1 gate within the deadline", () => {
    // The gate is read at the tick it opens, before the player's advance: the
    // end of a 120-tick run is an Age-2 colony with more research and a lower
    // granary, which is not what the door asks.
    const gate: { state?: GameState } = {};
    const { state, phases } = playGame({
      opening: "village",
      stopEarly: true,
      config: SHIPPED_WORLD_CONFIG,
      tickBudget: SESSION_TICKS,
      // The Age-1 door asks 24 people; the governor's default cap (14 beds) is
      // the old D2 size and would measure a door that cannot open.
      housingCap: 32,
      tuning: SHIPPED_TUNING,
      onTick: (tickState) => {
        if (!gate.state && canAdvanceAge(tickState)) gate.state = structuredClone(tickState);
      },
    });

    const ready = phases.find((phase) => phase.startsWith("ready@"));
    expect(ready, `the gate did not open (phases: ${phases.join(", ")})`).toBeDefined();
    expect(Number(ready?.split("@")[1]), "the gate did not open inside the deadline").toBeLessThanOrEqual(
      GATE_DEADLINE,
    );
    const opened = gate.state;
    if (!opened) throw new Error("the gate state was never captured");
    expect(opened.age).toBe(1);
    expect(opened.population).toBeGreaterThanOrEqual(GATE_POPULATION);
    expect(opened.resources.food).toBeGreaterThanOrEqual(GATE_FOOD);
    expect(opened.satisfaction).toBeGreaterThanOrEqual(GATE_SATISFACTION);
    expect(opened.satisfactionPalierTicks).toBeGreaterThanOrEqual(GATE_HELD_TICKS);
    // §1's win condition: the player reaches Age 2 "with every colonist they
    // started with". The five from the kit are all still there, and the
    // banner's bilan reads that against the baseline.
    expect(opened.ageStartPopulation).toBe(START_KIT.population);
    expect(opened.population, "a starting colonist was lost").toBeGreaterThanOrEqual(
      opened.ageStartPopulation,
    );
    // Crossing the door sets the next age's baseline to the colony that crossed.
    expect(state.age).toBe(2);
    expect(state.ageStartPopulation).toBe(opened.population);
  });

  it("passive line does not reach Age 2: the door asks for a village", () => {
    const state = boot();
    runTicks(state, SESSION_TICKS);

    // Step215: the first departure is at tick 140, after the 120-tick window.
    expect(state.population).toBe(START_KIT.population);
    expect(canAdvanceAge(state)).toBe(false);
    expect(applyCommand(state, { kind: "advanceAge" }).ok).toBe(false);
  });

  it("the village is required: research alone never finishes the gate", () => {
    const state = boot();
    const day0 = Object.keys(state.buildings).sort();
    // Step169: the village ships no timber at all, so the fixture funds the
    // research it is about. Both Age-1 technologies are affordable — and they
    // change neither the people nor the roofs the door asks about.
    state.resources.wood = 60;
    const bought: string[] = [];
    for (let i = 0; i < SESSION_TICKS; i++) {
      const next = TECHS.find(
        (tech) =>
          !state.researchedTechs.includes(tech) &&
          (TECH_DEFINITIONS[tech]?.age ?? 99) <= state.age,
      );
      const price = next ? TECH_DEFINITIONS[next] : undefined;
      if (next && price && state.resources.wood >= price.woodCost) {
        research(state, next);
        bought.push(next);
      }
      stepTicks(state, 1);
    }

    expect(Object.keys(state.buildings).sort(), "a building was built").toEqual(day0);
    expect(bought.length, "no technology was affordable").toBeGreaterThan(0);
    // Step169 : la recherche ne nourrit personne. Sans ferme ni puits la jauge
    // tombe à 1 %, mais depuis Step215 le premier départ n'arrive qu'au tick
    // 140 : la colonie garde ses cinq bouches, et la porte reste fermée.
    expect(state.population).toBe(START_KIT.population);
    expect(canAdvanceAge(state), "research alone opened the gate").toBe(false);
  });
});
