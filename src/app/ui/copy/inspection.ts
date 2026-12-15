import { BUILDING_DEFINITIONS, type BuildingType } from "@/content/buildings.js";
import { GAME_REPRODUCTION_MIN_SHARE, type FoodGroundKind } from "@/content/gathering.js";

/**
 * What a cell says when pointed at or inspected (Step163, out of
 * `app/inspection.ts`): hover text, logistics and pollution lines, the
 * building label and the status sentence. States only — never instructions.
 */

export function hoverBuildingLine(type: string, flags: string[]): string {
  return `${type} · ${flags.join(" · ")}`;
}

export function stoneDepositLine(remaining: number): string {
  return `Gisement de pierre · ${remaining}`;
}

/**
 * Un terrain de nourriture, et ce qu'il a de particulier (Step183, Step190).
 * Le gibier et la cueillette se ressemblent sur la carte mais ne se valent
 * pas : la cueillette repousse toujours, le gibier seulement s'il en reste
 * assez pour se reproduire, et un chasseur ne mange pas les baies. Le survol
 * le dit, au lieu de laisser le joueur placer un camp sur un coin de
 * cueillette ou vider un troupeau sans le savoir.
 */
export function foodGroundHoverLine(
  remaining: number,
  capacity: number,
  kind: FoodGroundKind,
): string {
  const name = kind === "game" ? "Gibier" : "Terrain de cueillette";
  const fate = foodGroundFate(remaining, capacity, kind);
  return `${name} · ${remaining}/${capacity} · ${fate}`;
}

/** Le sort du terrain : le seuil du gibier est lu sur la constante (Step190). */
function foodGroundFate(remaining: number, capacity: number, kind: FoodGroundKind): string {
  if (kind !== "game") return "repousse";
  const threshold = Math.ceil(capacity * GAME_REPRODUCTION_MIN_SHARE);
  if (remaining <= 0) return "disparu";
  return remaining < threshold
    ? `ne repousse plus (seuil ${String(threshold)})`
    : `repousse (seuil ${String(threshold)})`;
}

export function roadHoverLine(): string {
  return "Route";
}

export const INSPECTION_ACTION = {
  mothball: "Mettre au repos",
  reactivate: "Réactiver",
  remove: "Retirer",
  removeRoad: "Retirer la case de route",
} as const;

/**
 * The stock a drill-down is about, in the player's words. The query names the
 * resource by its id (`food`, `water`, …) — machine vocabulary — and printing
 * it capitalized read as English on a French screen.
 */
const RESOURCE_LABEL: Record<string, string> = {
  food: "Nourriture",
  water: "Eau",
  wood: "Bois",
  stone: "Pierre",
  planks: "Planches",
  tools: "Outils",
  money: "Argent",
};

export function drillDownHeader(resource: string): string {
  return `${RESOURCE_LABEL[resource] ?? resource} — contributeurs`;
}

export function consumptionLine(perTick: number): string {
  return `Consommation : ${perTick}/tick (population)`;
}

export function noProducersLine(): string {
  return "Aucun bâtiment producteur.";
}

export function colonyCenterNote(): string {
  return "L'ancre du Centre de colonie ne peut être retirée ni mise au repos.";
}

export function producerLine(input: { type: string; id: string; x: number; y: number }): string {
  // The building's own name, when the catalog knows it: a contributor line
  // said "farm · farm-3" next to a palette that says "Ferme".
  const known = Object.hasOwn(BUILDING_DEFINITIONS, input.type)
    ? BUILDING_DEFINITIONS[input.type as BuildingType]
    : undefined;
  const type = known?.displayName ?? input.type;
  return `${type} · ${input.id} @ ${input.x},${input.y}`;
}

export function producerStateLine(active: boolean, staffed: boolean): string {
  return !active ? "au repos" : staffed ? "avec ouvrier" : "sans ouvrier";
}

export function logisticsLineLine(percent: number, where: string): string {
  return `logistique · ${percent}% · ${where} de l'entrepôt`;
}

export function pollutionMothballedLine(): string {
  return "pollution · aucune (au repos)";
}

export function pollutionBuildingLine(): string {
  return "pollution · aucune pendant la construction";
}

export function pollutionEmittedLine(amount: number): string {
  return `pollution · +${amount}/tick émise`;
}

export function pollutionAbsorbedLine(amount: number, loadBearing: string): string {
  return `pollution · -${amount}/tick absorbée${loadBearing}`;
}

/** The consequence a mothballed absorber has, appended to its own line. */
export function loadBearingClause(ticks: number): string {
  return ` · porteur : le mettre au repos ferme l'admission dans ${ticks} ticks`;
}

/**
 * L'état d'un bâtiment dans les mots de l'écran (Step191 bis, lisibilité) :
 * l'inspecteur affichait `building-1 — huntingCamp · underConstruction`, les
 * mots du modèle au lieu des mots du joueur.
 */
export function buildingStatusLabel(status: "underConstruction" | "operational"): string {
  return status === "operational" ? "opérationnel" : "en construction";
}

export function buildingLabel(input: {
  displayName: string;
  status: "underConstruction" | "operational";
  active: boolean;
  levelLine: string;
}): string {
  const status = buildingStatusLabel(input.status);
  return `${input.displayName} · ${status}${input.active ? "" : " · au repos"}${
    input.levelLine === "" ? "" : ` · ${input.levelLine}`
  }`;
}

export function buildingStatusLine(
  displayName: string,
  status: "underConstruction" | "operational",
): string {
  return `${displayName} : ${buildingStatusLabel(status)}`;
}

export function roadLabelLine(key: string): string {
  return `Route @ ${key}`;
}

export function roadStatusLine(key: string): string {
  return `Route en ${key}`;
}

/**
 * Le coffre d'une maison (Step176) : ce qu'elle garde, sur quoi, et si elle a
 * de quoi brûler ce soir. Un état, jamais un conseil.
 */
export function houseChestLine(wood: number, capacity: number): string {
  const heat = wood >= 1 ? "chauffée" : "froide";
  return `Coffre à bois : ${wood}/${capacity} · ${heat}`;
}
