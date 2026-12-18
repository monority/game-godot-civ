import { describe, expect, it } from "vitest";
import { cellKey } from "@/domain/shared/cells.js";
import { type GameState } from "@/domain/simulation/state.js";
import { applyCommand } from "@/domain/simulation/commands.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import { housingCapacity, updatePopulation } from "@/domain/population/population.js";
import { finishConstruction, stockedState, freeCell, mustOk, stripToAnchor } from "./helpers.js";

const CONFIG = { seed: "pop-test", width: 16, height: 16 };

function freshState(): GameState {
  return stockedState(CONFIG);
}

function buildingOf(state: GameState, type: string) {
  const id = Object.keys(state.buildings).find((k) => state.buildings[k]?.type === type);
  if (!id) throw new Error(`expected ${type}`);
  return state.buildings[id]!;
}

function twoHomes(state: GameState): void {
  stripToAnchor(state);
  state.population = 0;
  const home1 = freeCell(state);
  const home2 = freeCell(state, new Set([cellKey(home1.x, home1.y)]));
  applyCommand(state, { kind: "placeBuilding", type: "residence", x: home1.x, y: home1.y });
  applyCommand(state, { kind: "placeBuilding", type: "residence", x: home2.x, y: home2.y });
}

describe("staffing", () => {
  it("requires road access, fills jobs in canonical order, and idle farms yield nothing", () => {
    const noRoad = freshState();
    stripToAnchor(noRoad);
    noRoad.population = 0;
    const roadSpot = freeCell(noRoad);
    const far = freeCell(noRoad, new Set([
      cellKey(roadSpot.x, roadSpot.y),
      cellKey(roadSpot.x + 1, roadSpot.y),
      cellKey(roadSpot.x - 1, roadSpot.y),
      cellKey(roadSpot.x, roadSpot.y + 1),
      cellKey(roadSpot.x, roadSpot.y - 1),
    ]));
    mustOk(applyCommand(noRoad, { kind: "placeBuilding", type: "farm", x: far.x, y: far.y }));
    mustOk(applyCommand(noRoad, { kind: "placeRoads", cells: [cellKey(roadSpot.x, roadSpot.y)] }));
    stepTicks(noRoad, 1);
    finishConstruction(noRoad);
    stepTicks(noRoad, 1);
    noRoad.population = 1;
    stepTicks(noRoad, 1);
    expect(buildingOf(noRoad, "farm").staffed).toBe(false);

    const one = freshState();
    stripToAnchor(one);
    one.population = 0;
    mustOk(applyCommand(one, { kind: "placeRoads", cells: [cellKey(0, 0), cellKey(0, 1)] }));
    mustOk(applyCommand(one, { kind: "placeBuilding", type: "farm", x: 1, y: 0 }));
    mustOk(applyCommand(one, { kind: "placeBuilding", type: "well", x: 1, y: 1 }));
    stepTicks(one, 1);
    finishConstruction(one);
    stepTicks(one, 1);
    one.population = 1;
    stepTicks(one, 1);
    expect(buildingOf(one, "farm").staffed).toBe(true);
    expect(buildingOf(one, "well").staffed).toBe(false);

    const idle = freshState();
    stripToAnchor(idle);
    idle.population = 0;
    idle.resources.food = 10;
    mustOk(applyCommand(idle, { kind: "placeBuilding", type: "farm", x: 5, y: 5 })); // no road
    // Step067: an idle farm must add nothing, whatever conservation does to
    // the granary — so the claim is measured against the same colony without
    // the farm rather than against a hand-added trickle total.
    const idleTwin = freshState();
    stripToAnchor(idleTwin);
    idleTwin.population = 0;
    idleTwin.resources.food = 10;
    stepTicks(idle, 5);
    stepTicks(idleTwin, 5);
    expect(idle.resources.food).toBe(idleTwin.resources.food); // Center trickle only
  });
});


describe("population", () => {
  it("housing capacity counts operational residences only", () => {
    const state = freshState();
    stripToAnchor(state);
    // The stocked fixture is Age 2, where a house sleeps five; the question here
    // is the COUNT, so the age is pinned to the first rung.
    state.age = 1;
    applyCommand(state, { kind: "placeBuilding", type: "residence", x: 1, y: 1 });
    expect(housingCapacity(state)).toBe(0);
    stepTicks(state, 2);
    // Step167 P2: a house sleeps four from the first age.
    expect(housingCapacity(state)).toBe(4);
  });

  it("an unfed tick costs no colonist at once, but total hunger now drops the gauge under the threshold", () => {
    const state = freshState();
    twoHomes(state);
    stepTicks(state, 1);
    finishConstruction(state);
    stepTicks(state, 1); // the two residences finish building
    // Eight beds, eight colonists: admission cannot add anyone, so the only
    // thing this test measures is what an empty granary does to the village.
    state.population = housingCapacity(state);
    state.resources.water = 0;
    state.resources.food = 0;
    stepTicks(state, 1);
    expect(state.population).toBe(10); // Step169: nobody dies of hunger
    expect(state.satisfaction).toBe(99); // the gauge glides down by one point
    // Le grenier est vide et la citerne aussi : la cible est 18 % depuis le
    // 2026-12-12 — la faim pèse 4 parts sur 7, la soif 2, et un seul besoin
    // essentiel servi sur trois (le toit) multiplie le reste par 1/3. Depuis
    // Step215 la jauge descend d'un point par tick : il lui faut 60 ticks pour
    // passer sous le seuil, et elle s'arrête à 18 %.
    stepTicks(state, 60);
    expect(state.satisfaction).toBe(39);
    expect(state.satisfaction).toBeLessThan(50);
    // Deux cents ticks de grenier vide : la faim coûte enfin des bouches, par
    // la porte que la loi prévoit (90 ticks de bande `precaire`), et non par
    // une exécution immédiate. Le tick exact du départ est pinné dans
    // `satisfaction.test.ts` ; ici c'est la conséquence qui est jugée.
    stepTicks(state, 200);
    expect(state.population).toBeLessThan(10);
  });

  it("admits on the satisfaction gauge, not on the water served (Step169)", () => {
    const state = freshState();
    stripToAnchor(state);
    state.age = 1; // one house, four beds: the age would give it a fifth
    state.population = 0;
    const spot = freeCell(state);
    mustOk(applyCommand(state, { kind: "placeBuilding", type: "residence", x: spot.x, y: spot.y }));
    stepTicks(state, 1);
    finishConstruction(state);
    stepTicks(state, 1); // the residence finishes building
    expect(housingCapacity(state)).toBe(4);

    state.population = 2;
    state.satisfaction = 100; // a content village grows
    expect(updatePopulation(state)).toBe(true);
    expect(state.population).toBe(3);
    // An unhappy village does not, even with a bed free and a full granary.
    state.satisfaction = 49;
    state.resources.food = 500;
    state.resources.water = 500;
    expect(updatePopulation(state)).toBe(false);
    expect(state.population).toBe(3);
  });

  it("a full granary does not admit into unhappiness (Step169)", () => {
    const state = freshState();
    twoHomes(state);
    stepTicks(state, 1);
    finishConstruction(state);
    stepTicks(state, 1); // the two residences finish building
    state.population = 1;
    state.resources.food = 500;
    state.resources.water = 500;
    state.satisfaction = 30;
    expect(updatePopulation(state)).toBe(false);
    expect(state.population).toBe(1);
    state.satisfaction = 70; // the gauge is the gate, and nothing else
    expect(updatePopulation(state)).toBe(true);
    expect(state.population).toBe(2);
  });

});

