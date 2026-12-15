/**
 * Building catalog — content, not rules (docs/CODE-STRUCTURE.md §6).
 * Costs are materials first (D3, 2026-11-20): housing and production buildings
 * are paid in materials, heavy buildings add stone, and money pays
 * infrastructure and civic buildings only. Material costs stay alongside the
 * contract: 2-tick construction (1 tick with a free manœuvre, Step188 étape 4),
 * capacity-1 workplaces, capacity-1 residences, Workshop placement costs 1 Water.
 *
 * AGE 1 IS THE STONE AGE (owner, 2026-12-04: « le fait d'avoir une usine n'a pas
 * de sens, l'âge 1 devrait être l'âge de pierre »). The primitive age builds
 * from WOOD and STONE, never from planks: a plank is sawn timber, and it needs
 * the workshop, which therefore cannot exist yet. `woodCost` is the Age-1
 * currency the catalog was missing — before it, every light building cost 1
 * plank, so the workshop was the colony's only way to grow and the day-0
 * colony had to be GIVEN two workshops and 12 planks to escape the loop. The
 * loop is gone: a house is felled, not sawn.
 *
 * Planks keep a consumer (the warehouse, and anything added later), so the
 * workshop still pays for itself on the day it unlocks.
 */

import type { BuildingDefinition, BuildingType } from "./buildingTypes.js";

/**
 * Le TYPE et la FORME des bâtiments vivent dans `buildingTypes.ts` (Step183) ;
 * ce fichier reste le CATALOGUE — ce que chaque bâtiment coûte, ouvre et
 * produit. Les deux noms sont ré-exportés ici pour que les lecteurs gardent
 * leur import.
 */
export type { BuildingDefinition, BuildingType } from "./buildingTypes.js";

/**
 * Les bâtiments qu'une technologie ouvre (Step179). Index inverse de
 * `requiresTech`, dans le fichier qui porte le champ : le panneau Technologie
 * affiche « Débloque : Entrepôt » depuis cette lecture, jamais depuis une
 * liste écrite à la main qui mentirait au premier ajout.
 */
export function buildingsRequiringTech(techId: string): BuildingType[] {
  return (Object.keys(BUILDING_DEFINITIONS) as BuildingType[]).filter(
    (type) => BUILDING_DEFINITIONS[type].requiresTech === techId,
  );
}

export const BUILDING_DEFINITIONS: Record<BuildingType, BuildingDefinition> = {
  residence: {
    type: "residence",
    displayName: "Maison",
    displayNamePlural: "Maisons",
    constructionTicks: 2,
    // Housing is built from timber, never from money (D3).
    moneyCost: 0,
    woodCost: 3,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    jobCapacity: 0,
    housingCapacity: 1,
  },
  farm: {
    type: "farm",
    displayName: "Ferme",
    displayNamePlural: "Fermes",
    constructionTicks: 2,
    // Âge 2 (propriétaire, 2026-12-11 : « les fermes arrivent tard. Dans l'âge
    // 1, on est littéralement des hommes des grottes… ils découvrent le feu »).
    // L'agriculture est une DÉCOUVERTE de l'âge 2, pas un achat de début de
    // partie : à l'âge de pierre on mange ce que la terre donne (la hutte de
    // cueillette, 8/tick), on ne laboure pas. La ferme reste le gain par main
    // (12/tick et un sol qui ne s'épuise pas), donc elle est la première chose
    // que l'âge 2 rend possible.
    requiredAge: 2,
    moneyCost: 0,
    woodCost: 3,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  /**
   * The Stone Age's first food post (Step152, owner 2026-12-04): a hut on a
   * foraging ground. Same law as the lumber camp — one hand, a finite adjacent
   * deposit, 2/tick — but it feeds people instead of building them.
   *
   * Deliberately WORSE than a farm per hand (2 against 3) and not renewable by
   * itself: gathering is what a band does before it has agriculture, so the hut
   * must be cheap (2 wood) and temporary, and the farm must be the answer.
   */
  gatheringHut: {
    type: "gatheringHut",
    displayName: "Hutte de cueillette",
    displayNamePlural: "Huttes de cueillette",
    constructionTicks: 2,
    moneyCost: 0,
    woodCost: 2,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  /**
   * Le gibier de l'âge 1 (Step183, propriétaire 2026-12-11 : « ok chasseurs »).
   *
   * Un deuxième poste de nourriture, et pas un meilleur : il rend 12 par main
   * (le rendement d'une ferme) mais son sol ne revient jamais — le troupeau est
   * fini, comme la pile d'un camp. C'est donc le coup de collier qui fait
   * passer d'une hutte à la porte des 20 bouches, pas le régime de croisière :
   * la ferme (âge 2) reste le seul poste qui ne s'épuise pas.
   *
   * Il se paie en bois ET en pierre (2 + 1) : une pointe taillée est de la
   * pierre, comme la hache du bûcheron (Step182). La carrière donne ainsi un
   * deuxième client à l'âge 1, et le camp de chasseurs n'est pas gratuit à côté
   * d'une hutte qui coûte 2 bois.
   */
  huntingCamp: {
    type: "huntingCamp",
    displayName: "Camp de chasseurs",
    displayNamePlural: "Camps de chasseurs",
    constructionTicks: 2,
    moneyCost: 0,
    woodCost: 2,
    plankCost: 0,
    stoneCost: 1,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  well: {
    type: "well",
    displayName: "Puits",
    displayNamePlural: "Puits",
    constructionTicks: 2,
    // Infrastructure, paid in TIMBER since 2026-12-04: money does not exist in
    // Age 1, and a well is the colony's first growth purchase. It was paid in
    // money beforehand for a different reason (D3): a plank-priced well made
    // water depend on planks while planks depend on water — measured deadlock
    // at t=450. Timber has no such loop: the camp is on the board from tick 0.
    moneyCost: 0,
    woodCost: 5,
    plankCost: 0,
    // LA PIERRE DU PUITS (propriétaire, 2026-12-10 : « la pierre devrait servir
    // par exemple à la construction du puits, c'est plus logique »). Un puits est
    // un trou qu'il faut HABILLER : sans paroi, la terre s'effondre et l'eau se
    // trouble. C'est le seul client DURABLE de la pierre — un puits par dix
    // bouches — là où l'entrepôt s'achète une fois. 2 pierre = un tick de
    // carrière ; aucune boucle : la carrière se paie en bois, jamais en eau.
    // Maçonnerie de l'âge 2 : voir `STONE_FROM_AGE_2` (mesure du même jour).
    stoneCost: 1,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  workshop: {
    type: "workshop",
    displayName: "Atelier",
    displayNamePlural: "Ateliers",
    constructionTicks: 2,
    // Age 2: sawing is not a stone-age act. It is built from timber and
    // masonry, NEVER from planks — it is the only plank source, so a plank
    // price would be a closed loop at the door.
    requiredAge: 2,
    moneyCost: 0,
    woodCost: 6,
    // Transformation costs more than extraction: stone for the frame and
    // 1 Water for the work.
    plankCost: 0,
    stoneCost: 2,
    waterCost: 1,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  lumberCamp: {
    type: "lumberCamp",
    displayName: "Camp de bûcherons",
    displayNamePlural: "Camps de bûcherons",
    constructionTicks: 2,
    moneyCost: 0,
    // Step169 (propriétaire, 2026-12-09) : le camp était GRATUIT, parce que
    // couper est le premier geste de l'âge de pierre. Step182 (propriétaire,
    // 2026-12-11) le paie en PIERRE : « le camp de bûcherons, il coûte, on va
    // dire, 2 de pierre. La carrière de pierre coûte du bois. » Une hache est
    // une pierre taillée — on ne coupe pas un arbre à mains nues. Le premier
    // geste de l'âge devient donc la CARRIÈRE (8 bois), puis la pierre paie le
    // camp, et le camp paie le reste : le Centre ramasse 1 bois/tick sans
    // route, donc la carrière reste toujours atteignable et l'âge ne se bloque
    // pas. La carrière ne se paie jamais en pierre (ce serait le verrou de son
    // seul producteur).
    woodCost: 0,
    plankCost: 0,
    stoneCost: 2,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  quarry: {
    type: "quarry",
    displayName: "Carrière",
    displayNamePlural: "Carrières",
    constructionTicks: 2,
    moneyCost: 0,
    // The bootstrap building: felled timber only, never stone (it is the only
    // stone producer) and never planks (it comes before the workshop).
    woodCost: 8,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    jobCapacity: 1,
    housingCapacity: 0,
  },
  colonyCenter: {
    type: "colonyCenter",
    displayName: "Centre de colonie",
    displayNamePlural: "Centres de colonie",
    constructionTicks: 2,
    // Day-0 anchor, never player-placed.
    moneyCost: 0,
    woodCost: 0,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    // NOT a workplace by contract: primitive collection is unstaffed.
    jobCapacity: 0,
    housingCapacity: 0,
  },
  park: {
    type: "park",
    displayName: "Parc",
    displayNamePlural: "Parcs",
    constructionTicks: 2,
    // Âge 2 (propriétaire, 2026-12-11 : « le parc ne devrait pas être
    // disponible dès le début, ça n'a pas de sens »). L'air et le confort
    // n'existent qu'aux âges 2 et 3 (`needs.ts`), et la seule chose que le parc
    // fait à l'âge 1 est de repousser une pile de bois qu'aucun besoin ne
    // réclame encore. Mesuré : l'âge 1 n'en posait aucun (porte à t41, mêmes
    // chiffres), et les gardes de la ligne de référence passent 32/32.
    requiredAge: 2,
    // Civic, and moneyless like the rest of Age 1: a tended grove of stakes.
    moneyCost: 0,
    woodCost: 4,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    // absorbs pollution (environment system, Step014)
    jobCapacity: 0,
    housingCapacity: 0,
  },
  depot: {
    type: "depot",
    displayName: "Dépôt",
    displayNamePlural: "Dépôts",
    constructionTicks: 2,
    // Step188 : « un dépôt pour les ressources (toutes les ressources) ». Âge 1
    // (un tas de bois ne demande aucune technique), ne produit rien, n'emploie
    // personne, ÉLÈVE le plafond des matériaux (`materialCapacity`). 5 bois,
    // sans pierre : jamais devant la carrière (8) ni le camp (2 pierre).
    requiredAge: 1,
    moneyCost: 0,
    woodCost: 5,
    plankCost: 0,
    stoneCost: 0,
    waterCost: 0,
    jobCapacity: 0,
    housingCapacity: 0,
  },
  warehouse: {
    type: "warehouse",
    displayName: "Entrepôt",
    displayNamePlural: "Entrepôts",
    constructionTicks: 2,
    // Âge 2 (propriétaire, 2026-12-10 : « l'entrepôt par exemple n'est qu'un
    // tas à l'âge de pierre »). À l'âge de pierre on empile au sol, on ne tient
    // pas un stock. Ce qui élargit un grenier, c'est du bois scié et de la
    // pierre taillée, et les deux n'existent qu'à l'âge 2 : cette porte ne fait
    // donc que dire tout haut ce que le prix disait déjà tout bas — un joueur
    // de l'âge 1 voyait un bouton qu'il ne pouvait jamais payer.
    requiredAge: 2,
    // Step179 : la première carte qu'une technologie OUVRE. Le verrou de la
    // carrière avait été mesuré d'abord, et il abîmait les trois lignes de
    // référence (deux gardes d'ordre de construction à égalité exacte ne
    // l'étaient plus) : l'entrepôt est le bon client. Il est le premier
    // bâtiment lourd, payé en PIERRE taillée, et Maçonnerie est déjà la 2e
    // techno de l'âge 1 — un joueur qui l'a achetée ne voit aucune différence ;
    // un joueur qui l'a sautée lit « Maçonnerie » sur la carte au lieu d'un
    // bouton qui refuse sans dire pourquoi.
    requiresTech: "masonry",
    moneyCost: 0,
    // industry-gated storage (Step031): expanding past the colony base
    // requires sawn planks, so storage competes with construction — and, since
    // the workshop is Age 2, it is the Age-1 colony's first reason to want one.
    woodCost: 0,
    plankCost: 2,
    // The first heavy building: it is where stone starts being spent (D3).
    stoneCost: 8,
    waterCost: 0,
    // passive capacity, no jobs.
    jobCapacity: 0,
    housingCapacity: 0,
  },
};
