/**
 * La FORME d'un bâtiment : son identifiant et les champs que le jeu lit
 * (Step183, sorti de `buildings.ts` — le catalogue avait dépassé son plafond
 * de 300 lignes en accueillant le camp de chasseurs, et un type n'est pas une
 * entrée de catalogue : les deux questions méritaient deux fichiers).
 *
 * `buildings.ts` ré-exporte ces deux noms, donc aucun lecteur n'a eu à changer
 * d'import.
 */

export type BuildingType =
  | "residence"
  | "gatheringHut"
  | "huntingCamp"
  | "farm"
  | "well"
  | "workshop"
  | "lumberCamp"
  | "quarry"
  | "park"
  | "depot"
  | "largeDepot"
  | "warehouse"
  | "colonyCenter";

export interface BuildingDefinition {
  type: BuildingType;
  displayName: string;
  /**
   * The name when a count says it is more than one (Step157). Prose that puts
   * a number in front of a name cannot use the singular: "2 Workshop" reads
   * as a typo, and an English plural is not always `+s` (Quarry, Colony
   * Center). The catalog owns both forms so a new building cannot ship with a
   * name that only works at count 1.
   */
  displayNamePlural: string;
  constructionTicks: number;
  moneyCost: number;
  /**
   * One-off WOOD cost (Age 1, 2026-12-04). The primitive age pays in felled
   * timber: a staffed camp yields 2/tick, so a house is two ticks of one camp.
   */
  woodCost: number;
  /** One-off plank cost (physical materials, Step006; Age 2 and up). */
  plankCost: number;
  /**
   * One-off stone cost (heavy buildings, D3 2026-11-20). The quarry is never
   * charged stone: it is the only producer, so charging it would be a loop.
   */
  stoneCost: number;
  /** One-off water consumed on placement. */
  waterCost: number;
  /** Workplace job slots (staffing requires a road connection). */
  jobCapacity: number;
  /** Housing slots (admission gating lives in the population slice). */
  housingCapacity: number;
  /** Minimum age required to place this building (default 1). */
  requiredAge?: number;
  /**
   * Technology that must be researched before this building can be placed
   * (Step179). A plain id, never an import: the catalog has no business
   * knowing the tech file, and the placement law reads both. The palette keeps
   * the card visible and prints the technology's name as the lock, because a
   * card that disappears teaches nothing.
   */
  requiresTech?: string;
}
