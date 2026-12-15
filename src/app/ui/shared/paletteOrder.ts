import type { BuildingType } from "@/content/buildings.js";

/**
 * L'ordre de la palette, en deux sections (propriétaire, 2026-12-11 : « il faut
 * les ranger un peu mieux »). Une seule source : la session lit `PALETTE_TYPES`
 * pour savoir ce que l'âge offre, la palette lit les sections pour le dessiner,
 * donc une carte ne peut pas exister dans l'une et pas dans l'autre.
 *
 * La première rangée couvre ce qui fait vivre la colonie, la seconde ce qui la
 * transforme ; la route y entre aussi, puisque c'est un geste de construction
 * comme un autre (elle était rangée avec Sauver/Charger).
 */
export interface PaletteGroup {
  id: "living" | "industry";
  types: BuildingType[];
}

export const PALETTE_GROUPS: PaletteGroup[] = [
  {
    id: "living",
    // Step183 : le camp de chasseurs suit la hutte — même rangée, même besoin
    // (manger), deux sols différents.
    types: [
      "colonyCenter",
      "residence",
      "gatheringHut",
      "huntingCamp",
      "farm",
      "well",
      "park",
    ],
  },
  {
    id: "industry",
    // Step188 : le dépôt est rangé avec l'industrie — c'est un meuble de stock,
    // pas un poste de survie, et il ne produit rien.
    // Step189 : le grand dépôt suit le petit, dans la même rangée.
    types: ["lumberCamp", "quarry", "depot", "largeDepot", "workshop", "warehouse"],
  },
];

export const PALETTE_TYPES: BuildingType[] = PALETTE_GROUPS.flatMap(
  (group) => group.types,
);
