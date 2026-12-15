import type { GameState } from "@/domain/simulation/state.js";
import {
  cellKey,
  diamondCells,
  orthogonalNeighbors,
  parseCellKey,
  sortedCellKeys,
} from "@/domain/shared/cells.js";
import { createRng, hashString } from "@/domain/shared/rng.js";
import { inBounds, isBlocked } from "@/domain/world/world.js";
import { allRoadCells } from "@/domain/road/road.js";
import {
  GAME_HERD_MOVE_CHANCE,
  GAME_HERD_MOVE_EVERY,
  GAME_HERD_RANGE,
} from "@/content/gathering.js";

/**
 * Le gibier mobile (Step191, propriétaire 2026-12-15 : « le gibier bouge »).
 *
 * Un troupeau garde sa cellule d'ORIGINE (`home`), et reste dans un rayon
 * `GAME_HERD_RANGE` autour d'elle. Tous les `GAME_HERD_MOVE_EVERY` ticks, un
 * tirage déterministe (graine du monde, tick, aire d'origine) décide s'il fait
 * un pas d'une case orthogonale vers une case LIBRE — jamais sur un obstacle,
 * un autre gisement, une route ou un bâtiment.
 *
 * Le déplacement ne change ni le stock ni sa capacité : le troupeau emporte ses
 * unités avec lui, et la reproduction (Step190) continue où il s'arrête. Un
 * troupeau vidé (`remaining` 0) ne bouge plus : il a disparu.
 *
 * Aucun état neuf à sauvegarder : la position du troupeau est sa clé dans
 * `foodDeposits`, et son aire d'origine est le champ optionnel `home` (absent =
 * la cellule courante) ; une sauvegarde antérieure se relit telle quelle.
 */

/** Sel distinct des autres tirages (terrain, événements). */
const HERD_SEED_SALT = 0x68e2d;

/** Déplace les troupeaux sur leur battement ; renvoie le nombre de pas. */
export function moveGameHerds(state: GameState): number {
  if (state.tick % GAME_HERD_MOVE_EVERY !== 0) return 0;
  const keys = sortedCellKeys(Object.keys(state.foodDeposits)).filter((key) => {
    const deposit = state.foodDeposits[key];
    return deposit?.kind === "game" && deposit.remaining > 0;
  });
  let moved = 0;
  for (const key of keys) {
    const deposit = state.foodDeposits[key];
    if (!deposit) continue;
    const home = deposit.home ?? key;
    const rng = createRng(herdSeed(state.worldConfig.seed, home, state.tick));
    if (rng() >= GAME_HERD_MOVE_CHANCE) continue;
    const targets = herdTargets(state, key, home);
    if (targets.length === 0) continue;
    const target = targets[Math.floor(rng() * targets.length)];
    if (!target) continue;
    delete state.foodDeposits[key];
    state.foodDeposits[target] = { ...deposit, home };
    moved += 1;
  }
  return moved;
}

/** Le tirage d'un troupeau : pur de (graine, aire d'origine, tick). */
function herdSeed(seed: string, home: string, tick: number): number {
  return hashString(`${seed}|herd|${home}|${String(tick)}`) ^ HERD_SEED_SALT;
}

/**
 * Les cases où le troupeau peut faire son pas : les quatre voisines
 * orthogonales, dans son aire, libres. Ordre fixe (`orthogonalNeighbors`) :
 * l'indice tiré désigne toujours la même case pour la même graine.
 */
function herdTargets(state: GameState, fromKey: string, home: string): string[] {
  const from = parseCellKey(fromKey);
  const origin = parseCellKey(home);
  const roads = allRoadCells(state.roads);
  const buildings = new Set(Object.values(state.buildings).map((b) => cellKey(b.x, b.y)));
  const targets: string[] = [];
  for (const cell of orthogonalNeighbors(from.x, from.y)) {
    const distance = Math.abs(cell.x - origin.x) + Math.abs(cell.y - origin.y);
    if (distance > GAME_HERD_RANGE) continue;
    if (!inBounds(cell.x, cell.y, state.world) || isBlocked(state.world, cell.x, cell.y)) continue;
    const key = cellKey(cell.x, cell.y);
    if (state.woodDeposits[key] || state.stoneDeposits[key] || state.foodDeposits[key]) continue;
    if (buildings.has(key) || roads.has(key)) continue;
    targets.push(key);
  }
  return targets;
}

/**
 * La zone où un troupeau peut se trouver (Step191 bis, lisibilité) : le
 * losange de rayon `GAME_HERD_RANGE` autour de son AIRE, sans l'aire
 * elle-même — le troupeau y revient, la case est le centre du losange.
 * `null` si la case n'est pas un terrain de gibier vivant.
 */
export function herdRangeCells(
  state: GameState,
  key: string,
): Array<{ x: number; y: number }> | null {
  const deposit = state.foodDeposits[key];
  if (!deposit || deposit.kind !== "game" || deposit.remaining <= 0) return null;
  const home = parseCellKey(deposit.home ?? key);
  return diamondCells(home.x, home.y, GAME_HERD_RANGE);
}
