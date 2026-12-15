/**
 * Le chauffage des maisons — contenu, pas règle (Step176).
 *
 * Trois nombres, trois questions : combien une maison peut garder de bois, ce
 * qu'un porteur déplace, et combien de maisons / d'habitants financent un
 * porteur. La loi qui les lit vit dans `domain/building/heating.ts` ; elle ne
 * recopie aucun d'eux.
 *
 * Step176 (propriétaire, 2026-12-10) : « un inventaire, une sorte de coffre par
 * maison qui stocke un peu les éléments pour le foyer… une maison bien chauffée
 * apporte de la satisfaction. » Le coffre est donc un stock PHYSIQUE, par
 * maison, et non une part de la pile globale : le bois qui n'est pas dans la
 * maison ne la chauffe pas.
 */

/**
 * Bûches qu'un habitant garde chez lui, et donc qu'une maison garde selon ses
 * lits (Step176, rouvert Step186).
 *
 * La référence est la SAISON, comme la réserve de nourriture de Step169 : un
 * hiver demande `SEASON_LENGTH_TICKS × 0.25 = 7,5` bûches par HABITANT. Huit
 * bûches par habitant, c'est donc un hiver sans un seul voyage — un coffre
 * plein tient la mauvaise saison, et c'est ce qui rend l'automne lisible : ce
 * qui n'est pas rentré avant le froid ne sera pas brûlé.
 *
 * Step186 : le coffre est compté par LIT, plus par toit. La table reste indexée
 * par âge parce que les lits suivent l'âge (4 / 5 / 6) : 32 = 4 × 8, 40 = 5 × 8,
 * 48 = 6 × 8. Une maison qui évolue loge plus de monde, donc elle garde plus —
 * elle ne devient pas plus gourmande par tête.
 */
const HOUSE_CHEST_WOOD_PER_BED = 8;
export const HOUSE_CHEST_WOOD_BY_AGE: readonly number[] = [
  4 * HOUSE_CHEST_WOOD_PER_BED,
  5 * HOUSE_CHEST_WOOD_PER_BED,
  6 * HOUSE_CHEST_WOOD_PER_BED,
];

/**
 * Bûches qu'un porteur rentre dans les coffres en un tick.
 *
 * Mesuré sur la ligne d'âge 1 (14 maisons, 112 bûches pour remplir tous les
 * coffres) : à 4 par tick, un porteur met 28 ticks — un automne — et c'est
 * exactement la pression qu'on veut. Deux porteurs font le même travail en un
 * demi-automne.
 */
export const WOOD_PER_CARRIER_PER_TICK = 4;

/**
 * Maisons qu'un porteur dessert. C'est le besoin : les porteurs sont alloués
 * d'après le bâti, pas placés par le joueur (modèle city builder : le jeu
 * affecte, le joueur décide de construire).
 */
export const HOUSES_PER_CARRIER = 4;

/**
 * Habitants par porteur : la BORNE. Un porteur prend un bras, donc une colonie
 * de dix bouches n'en détache pas quatre — elle n'a pas les mains. La borne
 * garantit que la livraison ne mange jamais plus d'un sixième de la population
 * (mesuré : sur la ligne d'âge 1, 4 porteurs pour 70 bouches).
 */
export const POPULATION_PER_CARRIER = 6;

/**
 * Points de satisfaction que vaut une colonie dont TOUTES les maisons sont
 * chauffées (Step176, décision du propriétaire).
 *
 * C'est un BONUS, jamais un malus : une maison froide ne retire rien, elle ne
 * donne simplement pas sa part. Step173 avait mesuré qu'une punition branchée
 * sur la jauge cassait cinq gardes de posture et retardait l'âge 3 ; le bonus
 * ne peut que relever la cible, et seulement en hiver.
 */
export const HEATING_SATISFACTION_BONUS = 10;
