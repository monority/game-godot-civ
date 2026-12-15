import { describe, expect, it } from "vitest";
import { cellKey, parseCellKey } from "@/domain/shared/cells.js";
import { createInitialState, type GameState } from "@/domain/simulation/state.js";
import { stepTicks } from "@/domain/simulation/tick.js";
import { herdRangeCells, moveGameHerds } from "@/domain/world/herds.js";
import {
  GAME_HERD_MOVE_CHANCE,
  GAME_HERD_MOVE_EVERY,
  GAME_HERD_RANGE,
} from "@/content/gathering.js";
import { serialize } from "@/application/persistence/save-format.js";
import { parseSave } from "@/application/persistence/save.js";
import {
  playGame,
  relocateEmptyHuntingCamp,
  SHIPPED_TUNING,
} from "./selfplay.governor.js";
import { campHome, liveGameHomes, unservedGameHomes } from "./selfplay.hunting.js";
import { SHIPPED_WORLD_CONFIG } from "@/content/world.js";
import { foodPostsBuilt } from "./selfplay.stoneage.js";

/**
 * Le gibier mobile (Step191, propriétaire 2026-12-15 : « le gibier bouge »).
 * Un troupeau reste dans un rayon de 2 cases autour de son aire d'origine, y
 * fait un pas d'une case tous les 10 ticks avec une chance sur deux, sur une
 * case libre. Le tirage est déterministe : graine, aire d'origine, tick.
 */

const CONFIG = { seed: "herds-bench", width: 12, height: 12 } as const;

/** Un troupeau seul sur un terrain libre, sans obstacle ni autre gisement. */
function herdState(): GameState {
  const state = createInitialState(CONFIG, { opening: "village" });
  state.population = 0;
  // Le tirage du terrain ne doit pas décider ce test.
  for (const key of Object.keys(state.world.blockedCells)) delete state.world.blockedCells[key];
  state.foodDeposits[cellKey(5, 5)] = {
    remaining: 800,
    capacity: 800,
    kind: "game",
    home: cellKey(5, 5),
  };
  return state;
}

/** Lecture du seul troupeau : sa clé et son dépôt. */
function readHerd(state: GameState): [string, { remaining: number; home?: string }] {
  const entries = Object.entries(state.foodDeposits);
  expect(entries).toHaveLength(1);
  return entries[0]!;
}

describe("mobile game herds (Step191)", () => {
  it("moves only on its beat, and the same seed, home and tick give the same step", () => {
    expect(GAME_HERD_MOVE_EVERY).toBe(10);
    expect(GAME_HERD_MOVE_CHANCE).toBe(0.5);
    const offBeat = herdState();
    offBeat.tick = 7;
    expect(moveGameHerds(offBeat)).toBe(0);
    expect(Object.keys(offBeat.foodDeposits)).toEqual([cellKey(5, 5)]);

    const first = herdState();
    const second = herdState();
    const pathFirst: string[] = [];
    const pathSecond: string[] = [];
    for (let tick = 10; tick <= 200; tick += GAME_HERD_MOVE_EVERY) {
      first.tick = tick;
      second.tick = tick;
      moveGameHerds(first);
      moveGameHerds(second);
      pathFirst.push(Object.keys(first.foodDeposits).join(";"));
      pathSecond.push(Object.keys(second.foodDeposits).join(";"));
    }
    expect(pathFirst).toEqual(pathSecond);
    expect(new Set(pathFirst).size).toBeGreaterThan(1);
  });

  it("stays in its home range, on free cells only, and carries its stock", () => {
    const state = herdState();
    state.world.blockedCells[cellKey(4, 5)] = true;
    state.woodDeposits[cellKey(5, 4)] = { remaining: 50, capacity: 50 };
    state.roads["road-1"] = { id: "road-1", cells: [cellKey(6, 5)] };
    state.foodDeposits[cellKey(5, 5)]!.remaining = 640;
    let moved = false;
    for (let tick = 10; tick <= 400; tick += GAME_HERD_MOVE_EVERY) {
      state.tick = tick;
      if (moveGameHerds(state) > 0) moved = true;
      const [key, deposit] = readHerd(state);
      const cell = parseCellKey(key);
      expect(Math.abs(cell.x - 5) + Math.abs(cell.y - 5)).toBeLessThanOrEqual(GAME_HERD_RANGE);
      expect(key).not.toBe(cellKey(4, 5)); // terrain bloqué
      expect(key).not.toBe(cellKey(5, 4)); // dépôt de bois
      expect(key).not.toBe(cellKey(6, 5)); // route
      expect(deposit.home).toBe(cellKey(5, 5));
      expect(deposit.remaining).toBe(640);
    }
    expect(moved).toBe(true);
  });

  it("leaves a wiped-out herd where it is, and never stacks two herds on one cell", () => {
    const dead = herdState();
    dead.foodDeposits[cellKey(5, 5)]!.remaining = 0;
    for (let tick = 10; tick <= 300; tick += GAME_HERD_MOVE_EVERY) {
      dead.tick = tick;
      expect(moveGameHerds(dead)).toBe(0);
    }
    expect(Object.keys(dead.foodDeposits)).toEqual([cellKey(5, 5)]);

    const two = herdState();
    two.foodDeposits[cellKey(6, 5)] = {
      remaining: 800,
      capacity: 800,
      kind: "game",
      home: cellKey(6, 5),
    };
    for (let tick = 10; tick <= 200; tick += GAME_HERD_MOVE_EVERY) {
      two.tick = tick;
      moveGameHerds(two);
      const keys = Object.keys(two.foodDeposits);
      expect(keys).toHaveLength(2);
      expect(new Set(keys).size).toBe(2);
    }
  });

  it("moves in the tick on its beat", () => {
    const state = herdState();
    stepTicks(state, 100);
    const [key] = readHerd(state);
    const cell = parseCellKey(key);
    expect(Math.abs(cell.x - 5) + Math.abs(cell.y - 5)).toBeLessThanOrEqual(GAME_HERD_RANGE);
  });

  it("shows the herd's whole range around its home, not around where it stands", () => {
    const state = herdState();
    state.foodDeposits = {
      [cellKey(8, 5)]: { remaining: 800, capacity: 800, kind: "game", home: cellKey(5, 5) },
      [cellKey(2, 2)]: { remaining: 2000, capacity: 2000 },
      [cellKey(9, 9)]: { remaining: 0, capacity: 800, kind: "game", home: cellKey(9, 9) },
    };
    const cells = herdRangeCells(state, cellKey(8, 5));
    if (!cells) throw new Error("no herd range");
    expect(cells).toHaveLength(12);
    for (const c of cells) {
      const d = Math.abs(c.x - 5) + Math.abs(c.y - 5);
      expect(d).toBeGreaterThanOrEqual(1);
      expect(d).toBeLessThanOrEqual(GAME_HERD_RANGE);
    }
    expect(cells).not.toContainEqual({ x: 5, y: 5 });
    expect(herdRangeCells(state, cellKey(2, 2))).toBeNull();
    expect(herdRangeCells(state, cellKey(9, 9))).toBeNull();
  });

  it("makes the village player build hunting camps next to herd homes, one per home", () => {
    const { state } = playGame({
      opening: "village",
      stopEarly: true,
      config: SHIPPED_WORLD_CONFIG,
      tickBudget: 60,
      housingCap: 32,
      tuning: SHIPPED_TUNING,
    });
    const camps = Object.values(state.buildings).filter((b) => b.type === "huntingCamp");
    expect(camps.length).toBeGreaterThan(0);
    const homes = new Set(
      Object.entries(state.foodDeposits)
        .filter(([, d]) => d.kind === "game")
        .map(([key, d]) => d.home ?? key),
    );
    const served = new Set<string>();
    for (const camp of camps) {
      const home = [...homes].find(
        (h) => {
          const [hx, hy] = h.split(",").map(Number) as [number, number];
          return Math.abs(camp.x - hx) + Math.abs(camp.y - hy) === 1;
        },
      );
      expect(home, "a hunting camp stands next to a herd home").toBeDefined();
      expect(served.has(home!)).toBe(false);
      served.add(home!);
    }
  });

  it("moves a hunting camp whose herd is gone to a live home, and retires it when none is left", () => {
    const state = herdState();
    state.foodDeposits = {
      [cellKey(5, 5)]: { remaining: 0, capacity: 800, kind: "game", home: cellKey(5, 5) },
      [cellKey(9, 9)]: { remaining: 800, capacity: 800, kind: "game", home: cellKey(9, 9) },
    };
    state.resources.wood = 20;
    state.resources.stone = 20;
    state.buildings["hunt-1"] = {
      id: "hunt-1",
      type: "huntingCamp",
      x: 4,
      y: 5,
      status: "operational",
      constructionTicksLeft: 0,
      staffed: true,
      active: true,
      level: 1,
      wood: 0,
    };
    expect(campHome(state, { x: 4, y: 5 })).toBe(cellKey(5, 5));
    expect(Object.keys(liveGameHomes(state))).toEqual([cellKey(9, 9)]);
    expect(Object.keys(unservedGameHomes(state))).toEqual([cellKey(9, 9)]);

    expect(relocateEmptyHuntingCamp(state, "first")).toBe(true);
    expect(state.buildings["hunt-1"]).toBeUndefined();
    const moved = Object.values(state.buildings).filter((b) => b.type === "huntingCamp");
    expect(moved).toHaveLength(1);
    expect(campHome(state, moved[0]!)).toBe(cellKey(9, 9));

    // Le nouveau camp sort de chantier, puis son aire meurt aussi : il
    // s'éteint au lieu de garder une main pour rien.
    moved[0]!.status = "operational";
    moved[0]!.active = true;
    state.foodDeposits[cellKey(9, 9)]!.remaining = 0;
    expect(relocateEmptyHuntingCamp(state, "first")).toBe(true);
    const all = Object.values(state.buildings).filter((b) => b.type === "huntingCamp");
    expect(all).toHaveLength(1);
    expect(all[0]!.active).toBe(false);
    expect(foodPostsBuilt(state)).toBe(0);
  });

  it("continues identically after a save and reload in the middle of a move", () => {
    const live = herdState();
    stepTicks(live, 35);
    const restored = parseSave(serialize(live));
    stepTicks(live, 100);
    stepTicks(restored, 100);
    expect(Object.keys(restored.foodDeposits)).toEqual(Object.keys(live.foodDeposits));
    expect(JSON.stringify(restored.foodDeposits)).toBe(JSON.stringify(live.foodDeposits));
  });

  it("keeps the home through a save, reads an old save without it, and rejects a bad home", () => {
    const state = herdState();
    for (let tick = 10; tick <= 200; tick += GAME_HERD_MOVE_EVERY) {
      state.tick = tick;
      moveGameHerds(state);
    }
    const [movedKey] = readHerd(state);
    const restored = parseSave(serialize(state));
    expect(restored.foodDeposits[movedKey]?.home).toBe(cellKey(5, 5));
    expect(restored.foodDeposits[movedKey]?.kind).toBe("game");

    // Une vieille sauvegarde sans `home` : le champ est absent, donc le
    // troupeau est chez lui (la cellule courante) et se déplace quand même.
    const doc = JSON.parse(JSON.stringify(serialize(state))) as {
      deposits: { food: Record<string, Record<string, unknown>> };
    };
    for (const deposit of Object.values(doc.deposits.food)) delete deposit.home;
    const old = parseSave(doc);
    expect(old.foodDeposits[movedKey]?.home).toBeUndefined();
    expect(old.foodDeposits[movedKey]?.kind).toBe("game");

    const bad = JSON.parse(JSON.stringify(serialize(state))) as {
      deposits: { food: Record<string, Record<string, unknown>> };
    };
    bad.deposits.food[movedKey]!.home = "99,99";
    expect(() => parseSave(bad)).toThrow();
  });
});
