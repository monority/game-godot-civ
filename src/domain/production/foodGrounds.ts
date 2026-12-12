import type { GameState } from "@/domain/simulation/state.js";
import type { Building } from "@/domain/building/building.js";
import type { BuildingType } from "@/content/buildings.js";
import type { Deposits } from "@/domain/world/deposits.js";
import { cellKey, compareCellCoords } from "@/domain/shared/cells.js";
import {
  FOOD_PER_HUNTING_CAMP_PER_TICK,
  type FoodGroundKind,
} from "@/content/gathering.js";

/**
 * Step167-ter (propriétaire, 2026-12-08) : « une hutte de cueillette en premier
 * âge devrait être assez pour contenter un village au tout début ». Une hutte
 * nourrit donc DEUX maisons (8 bouches), et son rendement passe la porte
 * d'admission (population + 1). La ferme reste l'amélioration (12/tick pour une
 * main, et un sol qui ne s'épuise pas).
 */
export const FOOD_PER_GATHERING_HUT_PER_TICK = 8;

/**
 * Walking reach of a food post (Step167-quater, propriétaire : « byzarrement »).
 * It used to be the four ORTHOGONAL neighbours — the wood camp's law — and on a
 * board whose berry patches are isolated cells that read as one rule with a
 * hidden cost: a hut one cell or one diagonal away produced nothing. A post now
 * sends its people: every ground within two cells (Manhattan, 12 cells) is
 * hers, and the ones she can simply reach out to (distance 1) still feed her
 * best. Step183: the hunting camp works the same geometry on its own ground.
 */
export const FOOD_HUT_REACH = 2;

/** Share of the yield a ground at distance 2 pays, versus an adjacent one. */
export const FOOD_HUT_FAR_EFFICIENCY = 0.75;

/**
 * La TERRE que chaque poste de nourriture travaille (Step183).
 *
 * Deux postes, deux sols : la hutte cueille la terre (`forage`), le camp de
 * chasseurs chasse le gibier (`game`). Tout le reste est commun — même portée
 * de deux cases, même partage par poids, même phase de récolte — parce qu'un
 * chasseur qui suivrait une autre géométrie rendrait le placement illisible
 * sans rien apprendre au joueur.
 *
 * Ce module ne produit rien : il répond à « quel sol ce poste peut-il
 * atteindre, et combien y reste-t-il ? ». La récolte et la prévision
 * (`gathering.ts`) lisent cette réponse, comme l'inspecteur, l'aperçu au
 * curseur et l'activité du bâtiment — une seule lecture, donc aucun écran ne
 * peut nommer une portée que le tick n'applique pas.
 */

/** Ce qu'un poste de nourriture travaille, et à quel rythme. */
export interface FoodPostProfile {
  kind: FoodGroundKind;
  yieldPerTick: number;
  reach: number;
  farEfficiency: number;
}

/**
 * Le profil d'un poste, ou `null` si ce bâtiment ne mange pas la terre (une
 * ferme laboure, elle ne cueille pas). Un seul endroit décide qui travaille
 * quel sol : ajouter un troisième poste est une ligne ici.
 */
export function foodPostProfile(type: BuildingType): FoodPostProfile | null {
  if (type === "gatheringHut") {
    return {
      kind: "forage",
      yieldPerTick: FOOD_PER_GATHERING_HUT_PER_TICK,
      reach: FOOD_HUT_REACH,
      farEfficiency: FOOD_HUT_FAR_EFFICIENCY,
    };
  }
  if (type === "huntingCamp") {
    return {
      kind: "game",
      yieldPerTick: FOOD_PER_HUNTING_CAMP_PER_TICK,
      reach: FOOD_HUT_REACH,
      farEfficiency: FOOD_HUT_FAR_EFFICIENCY,
    };
  }
  return null;
}

/**
 * Les cellules de terrain d'une seule NATURE : ce que le poste travaille. Une
 * hutte compte les terrains de cueillette, un chasseur le gibier, et ni l'un ni
 * l'autre ne voit le sol de l'autre — c'est ce qui empêche l'aperçu d'annoncer
 * 1 000 unités qu'un poste ne peut pas prendre.
 */
export function foodGroundsOfKind(deposits: Deposits, kind: FoodGroundKind): Deposits {
  const grounds: Deposits = {};
  for (const [key, deposit] of Object.entries(deposits)) {
    if (groundKind(deposit) === kind) grounds[key] = deposit;
  }
  return grounds;
}

/** La nature d'un terrain ; l'absence vaut cueillette (sauvegardes d'avant). */
export function groundKind(deposit: { kind?: FoodGroundKind }): FoodGroundKind {
  return deposit.kind ?? "forage";
}

interface ReachCell {
  x: number;
  y: number;
  distance: number;
}

/**
 * Every cell a post can walk to, nearest first, canonical order inside a ring.
 * Same shape as the lumber camp's reach: the board shows the cells, the preview
 * counts them, the phase drains them.
 */
export function foodPostReachCells(x: number, y: number, reach: number): ReachCell[] {
  const cells: ReachCell[] = [];
  for (let dy = -reach; dy <= reach; dy += 1) {
    for (let dx = -reach; dx <= reach; dx += 1) {
      const distance = Math.abs(dx) + Math.abs(dy);
      if (distance === 0 || distance > reach) continue;
      cells.push({ x: x + dx, y: y + dy, distance });
    }
  }
  return cells.sort((a, b) => a.distance - b.distance || compareCellCoords(a, b));
}

/** The hut's own reach (Step167-quater), kept as the name every surface uses. */
export function foodHutReachCells(x: number, y: number): ReachCell[] {
  return foodPostReachCells(x, y, FOOD_HUT_REACH);
}

/** Units still lying on the ground this post works, reach included. */
export function groundInReach(state: GameState, building: Building): number {
  const profile = foodPostProfile(building.type);
  if (!profile) return 0;
  let total = 0;
  for (const cell of foodPostReachCells(building.x, building.y, profile.reach)) {
    const deposit = state.foodDeposits[cellKey(cell.x, cell.y)];
    if (!deposit || groundKind(deposit) !== profile.kind) continue;
    total += deposit.remaining;
  }
  return total;
}
