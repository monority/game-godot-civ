import { describe, expect, it } from "vitest";
import { applyCommand } from "@/domain/simulation/commands.js";
import type { GameState } from "@/domain/simulation/state.js";
import { createInitialState } from "@/domain/simulation/state.js";
import { stepSimulation } from "@/domain/simulation/tick.js";
import {
  DISCONTENT_DEPARTURE_TICKS,
  DISCONTENT_THRESHOLD,
  satisfactionPalier,
  satisfactionPercent,
  ticksUntilDiscontentDeparture,
  updateSatisfaction,
  type SatisfactionPalier,
} from "@/domain/population/satisfaction.js";
import { satisfactionTarget, type NeedInputs } from "@/domain/population/needs.js";
import { parseSaveString, saveToString } from "@/application/persistence/save.js";
import { START_KIT } from "@/content/openings.js";
import { finishConstruction, freeCell, mustOk, stockedState, stripToAnchor } from "./helpers.js";

/**
 * The satisfaction law (Step167 P3), measured without a browser and without the
 * tick where the law itself is the subject: the percentage is a pure function,
 * the departure is a counter, and both are pinned at their boundaries.
 *
 * The owner's two sentences are the two halves of this file: "la maison fait
 * l'habitant" (the roof is a need from the first age — five colonists and no
 * house is 0 %) and "si la satisfaction est trop basse POUR UN MOMENT, il s'en
 * va" (sixty ticks under 50 %, never on the fifty-ninth).
 */

const CONFIG = { seed: "satisfaction-test", width: 16, height: 16 };

/** A colony with enough houses and nothing else: the roof is the only variable. */
function settlement(houses: number, parks = 0): GameState {
  const state = stockedState(CONFIG);
  stripToAnchor(state);
  state.age = 1;
  // The stocked fixture ships a full D2 colony; the population is set by each
  // case, so the two ticks that finish the houses cannot starve anyone.
  state.population = 0;
  // Le parc est un bâtiment de l'âge 2 (2026-12-11) : le fixture le pose à
  // l'âge qui l'autorise, avec ses planches, puis rend l'âge au cas mesuré.
  state.resources.planks = Math.max(state.resources.planks, parks * 4);
  for (let i = 0; i < houses + parks; i++) {
    const spot = freeCell(state);
    const type = i < houses ? "residence" : "park";
    state.age = type === "park" ? 2 : 1;
    mustOk(applyCommand(state, { kind: "placeBuilding", type, x: spot.x, y: spot.y }));
  }
  state.age = 1;
  // Step188 étape 5 : un chantier attend sans main libre ; ce fixture ne mesure
  // pas la construction, il termine donc les maisons par le helper.
  finishConstruction(state);
  return state;
}

function village(): GameState {
  return createInitialState(CONFIG, { opening: "village" });
}

function palierOf(percent: number): SatisfactionPalier {
  return satisfactionPalier(percent, DISCONTENT_THRESHOLD);
}

describe("satisfaction — the percentage", () => {
  it("is 100 % when nobody lives there: no mouth to dissatisfy", () => {
    const state = settlement(0);
    expect(state.population).toBe(0);
    expect(satisfactionPercent(state, 0, 0)).toBe(100);
  });

  it("counts a colonist who ate, drank and has a bed as satisfied", () => {
    const state = settlement(1);
    state.population = 1;
    expect(satisfactionPercent(state, 1, 1)).toBe(100);
  });

  // 2026-12-12 : la cible n'est plus la moyenne des parts, elle est PONDÉRÉE —
  // la faim pèse plus que tous les autres besoins réunis (`needs.ts`). Les
  // valeurs de ce bloc ont donc toutes bougé, sans qu'aucune règle de jeu ne
  // change ailleurs : une part d'eau ratée coûte 2/7 de la cible (et non un
  // tiers), une part de faim ratée en coûte 4/7. Le nom des tests dit
  // maintenant ce qu'ils mesurent.
  it("counts water as two parts of seven, the bed as one, hunger as four", () => {
    const state = settlement(2);
    state.population = 2;
    expect(satisfactionPercent(state, 2, 1)).toBe(71);
    // Sans une goutte : deux besoins essentiels sur trois servis, donc la
    // moyenne pondérée (71 %) est encore multipliée par 2/3.
    expect(satisfactionPercent(state, 2, 0)).toBe(48);
  });

  it("charges hunger four parts of seven when the granary only feeds half the mouths", () => {
    const state = settlement(2);
    state.population = 2;
    expect(satisfactionPercent(state, 1, 2)).toBe(60);
    // Moitié nourrie puis plus rien : la cible tombe sous le seuil, c'est le
    // fait qui rend la faim payante.
    expect(satisfactionPercent(state, 0, 2)).toBe(29);
  });

  it("makes the roof a need from the first age: five colonists, no house, 57 %", () => {
    const state = village();
    expect(state.population).toBe(5);
    expect(state.age).toBe(1);
    // Nourris et abreuvés par le kit, mais sans toit : le toit vaut une part
    // sur sept. C'est la règle du propriétaire ("il peut rester, mais…") — pas
    // une pénalité cachée, et pas non plus la barre entière.
    expect(satisfactionPercent(state, 5, 5)).toBe(57);
  });

  it("rises with the houses: one house sleeps four out of five mouths, 91 %", () => {
    // Step167 P2: a house gives FOUR beds, so one house covers four colonists
    // and the fifth is the one without a roof — a fifth of the roof's one part.
    const state = settlement(1);
    state.population = 5;
    expect(satisfactionPercent(state, 5, 5)).toBe(91);
  });

  it("reads the air from the second age only", () => {
    const state = settlement(2);
    state.population = 2;
    state.pollution = 80; // quality 20, under the admission gate (25)
    state.age = 1;
    expect(satisfactionPercent(state, 2, 2)).toBe(100);
    state.age = 2;
    // L'air est le quatrième besoin et pèse 2 parts sur 11 à cet âge.
    expect(satisfactionPercent(state, 2, 2)).toBe(82);
  });

  it("reads comfort from the third age: one active park per ten inhabitants", () => {
    const state = settlement(12, 1);
    state.population = 12;
    state.age = 2;
    expect(satisfactionPercent(state, 12, 12)).toBe(100);
    state.age = 3;
    // One park covers ten of the twelve: the two surplus mouths are not
    // comfortable, and the bar says so — the comfort weighs one part out of
    // thirteen at this age.
    expect(satisfactionPercent(state, 12, 12)).toBe(99);
  });
});

describe("satisfaction — the bands", () => {
  it("names the four bands at their boundaries", () => {
    const cases: Array<[number, SatisfactionPalier]> = [
      [0, "precaire"],
      [49, "precaire"],
      [50, "fragile"],
      [69, "fragile"],
      [70, "correct"],
      [84, "correct"],
      [85, "prospere"],
      [100, "prospere"],
    ];
    for (const [percent, palier] of cases) expect(palierOf(percent)).toBe(palier);
  });
});

describe("satisfaction — the departure", () => {
  it("leaves on the ninetieth tick under the threshold, never the eighty-ninth", () => {
    const state = village();
    // 2026-12-14 : une colonie sans Centre ne juge personne ; le départ ne
    // s'arme qu'une fois le village installé.
    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "colonyCenter", x: spot.x, y: spot.y }));
    // Step169: the gauge glides, so the band is stated before the counter runs.
    state.satisfaction = 0;
    // Rien n'est servi (ni repas, ni eau, ni lit) : la cible reste à zéro et la
    // jauge ne remonte pas pendant que le compteur tourne.
    for (let tick = 1; tick < DISCONTENT_DEPARTURE_TICKS; tick++) {
      expect(updateSatisfaction(state, 0, 0)).toBe(0);
      expect(state.population).toBe(5);
      expect(ticksUntilDiscontentDeparture(state)).toBe(DISCONTENT_DEPARTURE_TICKS - tick);
    }
    expect(updateSatisfaction(state, 0, 0)).toBe(1);
    expect(state.population).toBe(4);
    // The counter restarts: the colonist who left answered this crisis.
    expect(state.mecontentementTicks).toBe(0);
  });

  it("forgets an interrupted crisis: the gauge climbing back resets the count", () => {
    const state = settlement(2);
    state.population = 2; // two beds, two mouths: a served village targets 100 %
    state.satisfaction = 0;
    // Un toit et rien d'autre : la cible est le tiers du toit (33 %), la jauge
    // monte d'un point par tick sans sortir de `precaire`.
    for (let tick = 0; tick < 30; tick++) updateSatisfaction(state, 0, 0);
    // 2026-12-12 : la seule part du toit vaut 1/7 de la cible, puis elle est
    // encore abaissée par le facteur essentiel (1 besoin servi sur 3) — une
    // colonie qui ne mange ni ne boit vise 5 %.
    expect(state.satisfaction).toBe(5);
    expect(state.mecontentementTicks).toBe(30);
    // Le village se met à servir les deux bouches : la cible passe à 100 %, et
    // la crise se termine quand la jauge franchit le seuil, pas d'un coup. Il
    // lui faut 45 ticks pour aller de 5 à 50, d'où la fenêtre de 50.
    for (let tick = 0; tick < 50; tick++) updateSatisfaction(state, 2, 2);
    expect(state.satisfaction).toBe(55);
    expect(state.mecontentementTicks).toBe(0);
    expect(ticksUntilDiscontentDeparture(state)).toBeNull();
  });

  it("holds the band's own clock: satisfactionPalierTicks counts, and restarts when the band changes", () => {
    const state = settlement(2);
    state.population = 2; // one satisfied mouth out of two: 50 %, fragile
    state.satisfaction = 70; // `correct`; the target is 50, so the band changes
    for (let tick = 0; tick < 3; tick++) updateSatisfaction(state, 1, 1);
    // 2026-12-12 : la cible est 57 % (une demi-part de faim, une demi-part
    // d'eau, un toit plein : 4 parts sur 7), donc la jauge descend de 70 à 67 en
    // trois ticks d'un point (Step215) et continue vers sa cible.
    expect(state.satisfaction).toBe(67);
    expect(state.satisfactionPalierTicks).toBe(3);
    state.satisfaction = 69; // one point under `correct`
    updateSatisfaction(state, 2, 2); // 70 %, correct: a new band
    expect(state.satisfactionPalierTicks).toBe(1);
    updateSatisfaction(state, 2, 2);
    expect(state.satisfactionPalierTicks).toBe(2);
  });
});

describe("satisfaction — the tick and the save", () => {
  it("does not move while nobody lives there: the gauge starts with an inhabitant", () => {
    // Décision du propriétaire (2026-12-14) : « la satisfaction commence à
    // partir du moment où il y a des habitants ». Une colonie vide n'a pas de
    // besoins, donc la jauge, l'ancienneté de bande et le compte de départ ne
    // bougent pas tant que la première bouche n'existe pas.
    const state = settlement(2);
    state.population = 0;
    state.satisfaction = 100;
    for (let tick = 0; tick < 5; tick++) updateSatisfaction(state, 0, 0);
    expect(state.satisfaction).toBe(100);
    expect(state.satisfactionPalierTicks).toBe(0);
    expect(state.mecontentementTicks).toBe(0);
    // The first inhabitant revives the law, on the same state.
    state.population = 1;
    updateSatisfaction(state, 0, 0);
    expect(state.satisfaction).toBe(99);
  });

  it("holds the gauge until the Center stands, then lets it fall (owner, 2026-12-14)", () => {
    // Le joueur n'a pas encore choisi où il s'installe : la jauge ne peut pas
    // lui reprocher de ne rien avoir construit. Mesuré avant la règle sur le
    // départ livré : 100 → 99 → 98 pendant la pose du Centre (Step215).
    const state = village();
    expect(state.population).toBe(START_KIT.population);

    state.satisfaction = 100;
    state.satisfactionPalierTicks = 4;
    for (let tick = 0; tick < 3; tick++) updateSatisfaction(state, 0, 0);
    expect(state.satisfaction).toBe(100);
    expect(state.satisfactionPalierTicks).toBe(0);

    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "colonyCenter", x: spot.x, y: spot.y }));
    updateSatisfaction(state, 0, 0);
    expect(state.satisfaction).toBe(99);
  });

  it("the bar glides toward the house's target, one point down and one up (Step169)", () => {
    const state = village();
    // Step169: the village start ships no material at all, so the fixture funds
    // the house it is about to place.
    state.resources.wood = 10;
    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "colonyCenter", x: spot.x, y: spot.y }));
    state.satisfaction = 100; // the reading before the first tick
    stepSimulation(state);
    // Five colonists, no bed, no food: the target is 0 and the bar loses one
    // point a tick instead of falling to zero in one.
    expect(state.satisfaction).toBe(99);

    const homes = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "residence", x: homes.x, y: homes.y }));
    stepSimulation(state);
    stepSimulation(state);
    // Four beds for five colonists: the target is still low, and the bar keeps
    // falling one point per tick — it does not jump there.
    expect(state.satisfaction).toBe(97);
    expect(state.mecontentementTicks).toBe(0);
    expect(ticksUntilDiscontentDeparture(state)).toBeNull();
  });

  it("round-trips the three fields exactly", () => {
    const state = settlement(2);
    state.population = 2;
    state.satisfaction = 42;
    state.satisfactionPalierTicks = 7;
    state.mecontentementTicks = 12;
    const loaded = parseSaveString(saveToString(state));
    expect(loaded.satisfaction).toBe(42);
    expect(loaded.satisfactionPalierTicks).toBe(7);
    expect(loaded.mecontentementTicks).toBe(12);
  });

  it("reads a save written before the bar as content, never as a pending departure", () => {
    const state = settlement(2);
    state.population = 2;
    const document = JSON.parse(saveToString(state)) as Record<string, unknown>;
    delete document.satisfaction;
    delete document.satisfactionPalierTicks;
    delete document.mecontentementTicks;
    const loaded = parseSaveString(JSON.stringify(document));
    expect(loaded.satisfaction).toBe(100);
    expect(loaded.satisfactionPalierTicks).toBe(0);
    expect(loaded.mecontentementTicks).toBe(0);
  });
});

/**
 * Le poids de la faim (2026-12-12).
 *
 * Ce que ce bloc protège n'est pas un nombre, c'est une INVARIANTE : à chaque
 * âge, un village qui ne mange pas doit tomber sous le seuil de mécontentement,
 * sinon la faim est gratuite. C'était le cas jusqu'ici — la cible était la
 * moyenne non pondérée des besoins, donc 66,7 % à l'âge 1 pour une colonie qui
 * ne mange rien — et c'est ce que la mesure de la bande a montré : 132
 * habitants, nourriture à zéro dès le tick 154, 67 % de satisfaction, **aucun
 * départ en 1 800 ticks**.
 *
 * La règle est unique et se lit ici : la faim pèse plus que tous les autres
 * besoins réunis. Les trois valeurs (43, 45, 46) sont la conséquence
 * arithmétique de cette règle, pas un réglage : elles disent qu'un besoin non
 * servi coûte sa part, et que cette part suffit toujours à passer sous 50.
 */
describe("satisfaction — le poids de la faim", () => {
  const hungry = (age: number, parks = 0): NeedInputs => ({
    population: 10,
    fed: 0, // personne n'a mangé
    served: 10, // l'eau est servie
    beds: 10, // tout le monde est logé
    parks,
    airOk: true,
    age,
    comfortPopulationPerPark: 10,
    warmth: null,
    warmthBonus: 10,
  });

  it("fait tomber la cible sous le seuil à chaque âge, même avec tout le reste servi", () => {
    const ages = [
      { age: 1, target: 29 },
      { age: 2, target: 30 },
      { age: 3, target: 31 },
    ];
    for (const { age, target } of ages) {
      const inputs = hungry(age, 1);
      expect(satisfactionTarget(inputs), `âge ${age}`).toBe(target);
      expect(satisfactionTarget(inputs)).toBeLessThan(DISCONTENT_THRESHOLD);
      expect(satisfactionPalier(satisfactionTarget(inputs), DISCONTENT_THRESHOLD)).toBe("precaire");
    }
  });

  it("ne retire rien à un village qui mange : tout servi vaut 100 à chaque âge", () => {
    for (const age of [1, 2, 3]) {
      expect(satisfactionTarget({ ...hungry(age, 1), fed: 10 })).toBe(100);
    }
  });
});
