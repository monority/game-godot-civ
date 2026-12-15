import type { GameState } from "@/domain/simulation/state.js";
import type { Building } from "@/domain/building/building.js";
import { carrierCount } from "@/domain/building/heating.js";
import { BUILDING_DEFINITIONS } from "@/content/buildings.js";

/**
 * Le manœuvre (Step188 étape 4, propriétaire 2026-12-14 : « constructeur,
 * transporteur, c'est un peu la même chose »).
 *
 * Les mains que l'affectation ne donne à aucun poste et que les porteurs ne
 * prennent pas forment un pool de manœuvres. Le pool est LU une seule fois, à
 * partir des drapeaux `staffed` que `assignJobs` (donc `staffingDecision`) a
 * écrits au tick précédent : aucune seconde loi de staffage, aucun nouvel état.
 *
 * Le pool est BORNÉ (règle du lot) : la mesure de l'étape 1 montre 143 mains
 * libres sur 192 à l'âge 3 ; sans borne, le pool absorberait la moitié de la
 * colonie. Un chantier ne prend qu'un manœuvre, et le pool entier s'arrête à
 * `MANOEUVRE_POOL_MAX`.
 *
 * Effet : un manœuvre double la cadence de son chantier (1 → 2 ticks par tick).
 * Un chantier de 2 ticks tenu par un manœuvre finit donc en 1 tick. Sans
 * manœuvre, rien ne change : le chantier avance de 1 tick par tick, comme avant.
 *
 * Étape 5 (transport des matériaux vers le chantier) attend une décision du
 * propriétaire sur la règle D3 : rien de ce transport n'est ici.
 */
export const MANOEUVRE_POOL_MAX = 4;

/** Les chantiers en cours, dans l'ordre canonique des identifiants. */
export function constructionSites(state: GameState): Building[] {
  return Object.values(state.buildings)
    .filter((building) => building.status === "underConstruction")
    .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
}

/**
 * Mains libres : population − postes dotés − porteurs. Les postes dotés se
 * lisent sur les drapeaux écrits par la phase d'affectation (même lecture que
 * `spareWorkers` du HUD), jamais sur une re-dérivation de l'ordre.
 */
export function freeHands(state: GameState): number {
  let staffed = 0;
  for (const building of Object.values(state.buildings)) {
    if (building.staffed) staffed += BUILDING_DEFINITIONS[building.type].jobCapacity;
  }
  return Math.max(0, state.population - staffed - carrierCount(state));
}

/** Le pool de manœuvres du tick : mains libres, borné par les chantiers et par le plafond. */
export function manoeuvreCount(state: GameState): number {
  const sites = constructionSites(state).length;
  if (sites === 0) return 0;
  return Math.min(freeHands(state), sites, MANOEUVRE_POOL_MAX);
}

/**
 * Les chantiers tenus par un manœuvre ce tick : les `manoeuvreCount(state)`
 * premiers dans l'ordre canonique. Le tick et le rendu lisent la même liste
 * (lot 2 « chantier visible ») : un ouvrier n'est dessiné que là où la loi
 * donne vraiment un bras.
 */
export function mannedSiteIds(state: GameState): Set<string> {
  const count = manoeuvreCount(state);
  return new Set(constructionSites(state).slice(0, count).map((site) => site.id));
}
