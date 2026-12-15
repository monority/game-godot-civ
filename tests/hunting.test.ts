import { describe, expect, it } from "vitest";
import { cellKey } from "@/domain/shared/cells.js";
import { createInitialState, type GameState } from "@/domain/simulation/state.js";
import { applyCommand } from "@/domain/simulation/commands.js";
import { buildingActivity } from "@/domain/building/activity.js";
import type { Building } from "@/domain/building/building.js";
import type { BuildingType } from "@/content/buildings.js";
import {
  FOOD_PER_GATHERING_HUT_PER_TICK,
  gatheringYieldForTick,
  produceGatheredFood,
  regrowFoodGrounds,
} from "@/domain/production/gathering.js";
import { FOOD_PER_FARM_PER_TICK } from "@/domain/production/production.js";
import {
  FOOD_PER_HUNTING_CAMP_PER_TICK,
  GAME_GROUND_AMOUNT_PER_CELL,
  GAME_REPRODUCTION_MIN_SHARE,
  type FoodGroundKind,
} from "@/content/gathering.js";
import { serialize } from "@/application/persistence/save-format.js";
import { parseSave } from "@/application/persistence/save.js";
import { mustOk, neighborsOf } from "./helpers.js";

/**
 * Step183 (propriétaire, 2026-12-11 : « ok chasseurs »). Le camp de chasseurs
 * est le deuxième poste de nourriture de l'âge 1 : il ne mange que le GIBIER
 * et il en rapporte plus qu'une hutte. Step190 (propriétaire, 2026-12-15 :
 * « sur les animaux il faut en laisser pour qu'il se reproduise ») : le gibier
 * repousse comme la cueillette, mais seulement s'il en reste la part de
 * reproduction ; vidé, il ne revient pas.
 */

const CONFIG = { seed: "hunting-bench", width: 12, height: 12 } as const;

/** Un terrain de la nature demandée, posé à la main sur une cellule libre. */
function seedGround(
  state: GameState,
  x: number,
  y: number,
  kind: FoodGroundKind,
  amount: number,
): void {
  state.foodDeposits[cellKey(x, y)] = { remaining: amount, capacity: amount, kind };
}

/** Le banc décide de son sol : aucun terrain dans la portée du poste. */
function clearReach(state: GameState, x: number, y: number): void {
  for (const key of Object.keys(state.foodDeposits)) {
    const [xs, ys] = key.split(",");
    const distance = Math.abs(Number(xs) - x) + Math.abs(Number(ys) - y);
    if (distance > 0 && distance <= 2) delete state.foodDeposits[key];
  }
}

/** Et pour la repousse, la carte entière : un terrain oublié repousse aussi. */
function wipeGrounds(state: GameState): void {
  for (const key of Object.keys(state.foodDeposits)) delete state.foodDeposits[key];
}

/** Un poste posé, opérationnel et staffé : ce que la phase de récolte lira. */
function placePost(state: GameState, type: BuildingType, x: number, y: number): Building {
  mustOk(applyCommand(state, { kind: "placeBuilding", type, x, y }));
  const post = Object.values(state.buildings).find((b) => b.type === type);
  if (!post) throw new Error(`${type} was not placed`);
  post.status = "operational";
  post.constructionTicksLeft = 0;
  post.staffed = true;
  return post;
}

/** Une colonie vide, avec de quoi payer, et le sol qu'elle veut. */
function emptyColony(): GameState {
  const state = createInitialState(CONFIG, { opening: "empty" });
  state.population = 0;
  state.resources.food = 0;
  state.resources.wood = 60;
  state.resources.stone = 60;
  return state;
}

/** Un camp de chasseurs seul, sur un gibier de 40 et une baie de 40 à côté. */
function campBetweenGrounds(): { state: GameState; camp: Building } {
  const state = emptyColony();
  clearReach(state, 6, 3);
  seedGround(state, 6, 2, "game", 40);
  seedGround(state, 6, 4, "forage", 40);
  const camp = placePost(state, "huntingCamp", 6, 3);
  return { state, camp };
}

describe("hunting camp (step 183)", () => {
  it("reports 12 food per hand — as much as a farm, and more than a hut", () => {
    expect(FOOD_PER_HUNTING_CAMP_PER_TICK).toBe(12);
    expect(FOOD_PER_HUNTING_CAMP_PER_TICK).toBe(FOOD_PER_FARM_PER_TICK);
    expect(FOOD_PER_HUNTING_CAMP_PER_TICK).toBeGreaterThan(FOOD_PER_GATHERING_HUT_PER_TICK);
  });

  it("takes 12 food from the herds and leaves the berries alone", () => {
    const { state } = campBetweenGrounds();
    expect(gatheringYieldForTick(state)).toBe(FOOD_PER_HUNTING_CAMP_PER_TICK);
    expect(produceGatheredFood(state)).toBe(FOOD_PER_HUNTING_CAMP_PER_TICK);
    expect(state.resources.food).toBe(FOOD_PER_HUNTING_CAMP_PER_TICK);
    expect(state.foodDeposits[cellKey(6, 2)]?.remaining).toBe(40 - 12);
    // The berry patch is food the hunter cannot eat: a camp beside a patch must
    // not feed the colony from it.
    expect(state.foodDeposits[cellKey(6, 4)]?.remaining).toBe(40);
  });

  it("never eats a herd it did not hunt — a hut is blind to the game", () => {
    const state = emptyColony();
    // Beside the Center, so the only cause left is the ground: a post off the
    // access network is refused for "disconnected" before its input is read.
    const center = Object.values(state.buildings).find((b) => b.type === "colonyCenter");
    if (!center) throw new Error("the empty opening owns no anchor");
    const inBounds = (cell: { x: number; y: number }): boolean =>
      cell.x >= 0 &&
      cell.y >= 0 &&
      cell.x < state.world.width &&
      cell.y < state.world.height;
    const spot = neighborsOf(center.x, center.y).find(
      (cell) =>
        inBounds(cell) &&
        !state.foodDeposits[cellKey(cell.x, cell.y)] &&
        !Object.values(state.buildings).some((b) => b.x === cell.x && b.y === cell.y),
    );
    if (!spot) throw new Error("no free cell beside the anchor");
    clearReach(state, spot.x, spot.y);
    const herd = neighborsOf(spot.x, spot.y).find(
      (cell) => inBounds(cell) && !state.foodDeposits[cellKey(cell.x, cell.y)],
    );
    if (!herd) throw new Error("no cell for the herd");
    seedGround(state, herd.x, herd.y, "game", 40);
    const hut = placePost(state, "gatheringHut", spot.x, spot.y);
    // One hand, so the assignment owns the only other possible refusal.
    state.population = 1;
    expect(gatheringYieldForTick(state)).toBe(0);
    expect(produceGatheredFood(state)).toBe(0);
    // ...and the inspector's reason is the ground, not the worker (Step183).
    expect(buildingActivity(state, hut)).toBe("insufficient_input");
  });

  it("grows the herd back only when enough is left to breed (Step190)", () => {
    const state = emptyColony();
    wipeGrounds(state);
    state.tick = 0;
    seedGround(state, 6, 2, "game", 0);
    state.foodDeposits[cellKey(6, 2)]!.capacity = GAME_GROUND_AMOUNT_PER_CELL;
    seedGround(state, 6, 4, "forage", 0);
    state.foodDeposits[cellKey(6, 4)]!.capacity = 10;
    const herd = state.foodDeposits[cellKey(6, 2)]!;
    // Un troupeau vidé ne revient pas, quel que soit le nombre de battements.
    expect(regrowFoodGrounds(state)).toBe(1);
    expect(state.foodDeposits[cellKey(6, 4)]?.remaining).toBe(1);
    expect(herd.remaining).toBe(0);
    for (const tick of [2, 4, 6, 8, 10]) {
      state.tick = tick;
      regrowFoodGrounds(state);
    }
    expect(herd.remaining).toBe(0);
    expect(state.foodDeposits[cellKey(6, 4)]?.remaining).toBe(6);

    // Le seuil : la part laissée pour la reproduction (un quart de 800 = 200).
    const threshold = Math.ceil(GAME_GROUND_AMOUNT_PER_CELL * GAME_REPRODUCTION_MIN_SHARE);
    expect(threshold).toBe(200);
    herd.remaining = threshold - 1;
    state.tick = 12;
    expect(regrowFoodGrounds(state)).toBe(1); // la cueillette seule repousse
    expect(herd.remaining).toBe(threshold - 1);
    // Au seuil, le troupeau reprend le rythme de la cueillette.
    herd.remaining = threshold;
    state.tick = 14;
    expect(regrowFoodGrounds(state)).toBe(2);
    expect(herd.remaining).toBe(threshold + 1);
    // Et il s'arrête à la capacité de sa cellule (la cueillette repousse aussi : 2).
    herd.remaining = herd.capacity - 1;
    state.tick = 16;
    expect(regrowFoodGrounds(state)).toBe(2);
    expect(herd.remaining).toBe(herd.capacity);
    state.tick = 18;
    expect(regrowFoodGrounds(state)).toBe(1); // le troupeau est plein, la cueillette seule
  });

  it("survives a save round-trip with its ground still marked as game", () => {
    const { state } = campBetweenGrounds();
    state.tick = 5;
    const restored = parseSave(serialize(state));
    expect(restored.foodDeposits[cellKey(6, 2)]?.kind).toBe("game");
    expect(restored.foodDeposits[cellKey(6, 4)]?.kind).toBe("forage");
    // The loaded camp still hunts, and still only the herd.
    const camp = Object.values(restored.buildings).find((b) => b.type === "huntingCamp");
    if (!camp) throw new Error("the camp did not survive the save");
    camp.status = "operational";
    camp.staffed = true;
    expect(gatheringYieldForTick(restored)).toBe(FOOD_PER_HUNTING_CAMP_PER_TICK);
  });
});
