import type { BuildingDefinition } from "./buildingTypes.js";

/**
 * Les dépôts de MATÉRIAUX (Step188, Step189) — sortis de `buildings.ts` quand
 * le catalogue a atteint son plafond de 300 lignes en accueillant le grand
 * dépôt. Ils partagent une seule loi, `materialCapacity` (`storage.ts`) : ce
 * qu'un dépôt opérationnel ajoute au plafond du bois, de la pierre et des
 * planches, et le plafond de base auquel il s'ajoute.
 *
 * Aucun des deux ne produit rien et aucun n'emploie quelqu'un : ce sont des
 * meubles de stockage, pas des postes.
 */
export const DEPOT_DEFINITIONS: Record<"depot" | "largeDepot", BuildingDefinition> = {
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
  largeDepot: {
    type: "largeDepot",
    displayName: "Grand dépôt",
    displayNamePlural: "Grands dépôts",
    constructionTicks: 2,
    // Step189 (propriétaire, 2026-12-14 : « Des dépôts plus avancés pourront se
    // débloquer plus tard », puis choix « Dépôts avancés » du 2026-12-15) :
    // le dépôt de l'âge 2. Un seul bâtiment porte TROIS dépôts (+450 au lieu de
    // +150), et il se paie en matériaux travaillés : des planches (bois scié)
    // et de la pierre taillée, donc Maçonnerie comme l'entrepôt. Il ne remplace
    // pas le petit dépôt, il le suit : l'âge 1 garde sa caisse de 5 bois.
    requiredAge: 2,
    requiresTech: "masonry",
    moneyCost: 0,
    woodCost: 0,
    plankCost: 4,
    stoneCost: 8,
    waterCost: 0,
    jobCapacity: 0,
    housingCapacity: 0,
  },
};
