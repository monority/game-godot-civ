/**
 * Le gibier mobile dans le joueur de référence (Step191 suite).
 *
 * Un camp de chasseurs ne travaille que le gibier, et le gibier se déplace
 * autour de son AIRE (`home`). Le joueur pose donc le camp à côté de l'AIRE,
 * pas à côté de la case du moment : c'est le point fixe du troupeau, celui
 * autour duquel il reste dans son rayon. Un camp par aire : une aire déjà
 * bordée par un camp n'en reçoit pas un second.
 */
import type { GameState } from "@/domain/simulation/state.js";
import type { Deposits } from "@/domain/world/deposits.js";
import { parseCellKey } from "@/domain/shared/cells.js";

/** Les aires où un troupeau vit encore (`remaining > 0`), par clé d'aire. */
export function liveGameHomes(state: GameState): Deposits {
  const homes: Deposits = {};
  for (const [key, deposit] of Object.entries(state.foodDeposits)) {
    if (deposit.kind !== "game" || deposit.remaining <= 0) continue;
    homes[deposit.home ?? key] = deposit;
  }
  return homes;
}

/** L'aire d'un camp : l'aire d'un troupeau voisine du camp, ou `null`. */
export function campHome(
  state: GameState,
  camp: { x: number; y: number },
): string | null {
  for (const [key, deposit] of Object.entries(state.foodDeposits)) {
    if (deposit.kind !== "game") continue;
    const home = deposit.home ?? key;
    const { x, y } = parseCellKey(home);
    if (Math.abs(camp.x - x) + Math.abs(camp.y - y) === 1) return home;
  }
  return null;
}

/** Les aires encore sans camp voisin : le placement d'un camp y est neuf. */
export function unservedGameHomes(state: GameState): Deposits {
  const camps = Object.values(state.buildings).filter((b) => b.type === "huntingCamp");
  const homes: Deposits = {};
  for (const [home, deposit] of Object.entries(liveGameHomes(state))) {
    const { x, y } = parseCellKey(home);
    const served = camps.some((b) => Math.abs(b.x - x) + Math.abs(b.y - y) === 1);
    if (!served) homes[home] = deposit;
  }
  return homes;
}
