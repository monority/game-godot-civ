/**
 * La loi des besoins (Step169) — PURE, sans état, sans import de domaine.
 *
 * Un seul endroit décide ce qu'un colon a obtenu ce tick, et ce que la jauge de
 * satisfaction doit viser. Deux lecteurs : `satisfaction.ts` (la jauge qui
 * glisse) et `population.ts` (l'admission). Aucun des deux ne recompte : une
 * seconde formule serait une seconde loi.
 *
 * Les besoins s'ouvrent avec l'âge, comme avant ce lot :
 * - âge 1 : mangé, bu, un lit ;
 * - âge 2 : + un air respirable (un seul seuil global, celui de l'admission) ;
 * - âge 3 : + le confort, un parc actif pour dix habitants.
 *
 * Ce module ne connaît ni `GameState` ni les bâtiments : il reçoit des nombres.
 * C'est ce qui le rend testable seul et impossible à faire diverger d'un
 * lecteur à l'autre.
 */

/** Sous ce pourcentage, le village est `precaire` : c'est la bande de départ. */
export const DISCONTENT_THRESHOLD = 50;

/**
 * Habitants qu'un parc actif rend confortables (âge 3). Valeur de référence de
 * la difficulté `standard` (Step170) : la loi lit `inputs.comfortPopulationPerPark`,
 * que l'appelant tire de `state.rules.needs`.
 */
export const COMFORT_POPULATION_PER_PARK = 10;

/** L'âge qui ajoute le besoin d'air, puis celui du confort. */
export const AIR_NEED_AGE = 2;
const COMFORT_NEED_AGE = 3;

/** Ce que le tick a réellement mesuré, et ce que le village possède. */
export interface NeedInputs {
  /** Bouches présentes ce tick (avant admission). */
  population: number;
  /** Colons que la récolte a réellement nourris ce tick. */
  fed: number;
  /** Colons que l'eau a réellement servis ce tick. */
  served: number;
  /** Couchages des maisons actives. */
  beds: number;
  /** Parcs actifs (comptés seulement à partir de l'âge du confort). */
  parks: number;
  /** L'air est-il respirable ? (seuil global, lu à partir de l'âge de l'air) */
  airOk: boolean;
  /** Âge courant : il ouvre les besoins, il ne les ferme jamais. */
  age: number;
  /**
   * Bouches qu'un parc rend confortables (Step170). Le module reste pur : il
   * reçoit la règle au lieu d'importer `state.rules`.
   */
  comfortPopulationPerPark: number;
  /**
   * Part des maisons chauffées (Step176), ou `null` quand la saison ne demande
   * pas de feu. Une maison chaude AJOUTE de la satisfaction ; une maison froide
   * n'en retire jamais.
   */
  warmth: number | null;
  /** Points que vaut une colonie entièrement chauffée (Step176, contenu). */
  warmthBonus: number;
}

/** Part d'un besoin couvert ce tick, bornée à 1 (un surplus ne compense rien). */
function share(provided: number, population: number): number {
  if (population === 0) return 1;
  return Math.min(1, provided / population);
}

/**
 * Les parts des besoins ouverts par l'âge, une par besoin.
 *
 * Step169 révisé (mesuré le 2026-12-09) : la cible était le MINIMUM des parts.
 * Un besoin manquant mettait donc la colonie à 0 % — mesuré à l'âge 3, avec le
 * grenier plein et la citerne pleine : dix parcs pour 97 bouches, la part de
 * confort tombait à zéro, la jauge visait 0 %, et un colon s'en allait tous les
 * 90 ticks, indéfiniment. Ce n'est pas « descendre lentement », c'est sauter.
 *
 * La cible est donc la MOYENNE des parts : un besoin non servi coûte sa part
 * (un tiers à l'âge 1, un quart à l'âge 2, un cinquième à l'âge 3) au lieu de
 * tout. La jauge descend, le joueur a le temps de voir et de corriger — c'est
 * le modèle city builder demandé, et c'est ce qui rend le départ à 0/0/0 franc.
 */
/**
 * Poids d'un besoin ordinaire (2026-12-12) : l'eau, le lit, l'air, le confort.
 *
 * Ils n'ont plus le même poids que la faim, et c'est tout l'objet du lot : la
 * cible était une MOYENNE non pondérée, donc rater un besoin coûtait « 1 divisé
 * par le nombre de besoins ». À l'âge 1, une colonie qui ne mange pas du tout
 * couvrait encore deux besoins sur trois, visait 66,7 % — et le seuil de
 * mécontentement étant à 50 %, elle restait `fragile`. Mesuré sur la bande de
 * l'âge 1 qui ne passe jamais d'âge : 132 habitants, nourriture à zéro dès le
 * tick 154, satisfaction bloquée à 67 %, **et pas un départ en 1 800 ticks**. La
 * faim était gratuite, donc la pression alimentaire n'existait pas.
 */
/** Les besoins qui font partir les gens : mangés, bus, logés. Toujours les
 * trois premiers de la table, à tous les âges. */
const ESSENTIAL_NEED_COUNT = 3;

const WATER_WEIGHT = 2;
const BED_WEIGHT = 1;
const AIR_WEIGHT = 2;
const COMFORT_WEIGHT = 1;

/**
 * Les parts des besoins, avec leur POIDS.
 *
 * La règle du poids de la faim est volontairement une RÈGLE et pas une table :
 * **la faim pèse plus que tous les autres besoins réunis**. Elle s'ajuste donc
 * seule quand un âge ouvre un besoin de plus, et elle garantit ce qu'on veut
 * garantir à tous les âges : un village qui ne mange pas ne peut pas être
 * au-dessus du seuil de mécontentement.
 *
 * En clair, un besoin non servi coûte sa part — l'âge 1 pèse 4 parts de faim
 * contre 3 parts de reste (eau 2, lit 1) : sans un seul repas la cible est à
 * 42,9 %. À l'âge 2 : 6 contre 5, soit 45,5 %. À l'âge 3 : 7 contre 6, soit
 * 46,2 %. Toujours sous les 50 % du seuil, et jamais à zéro : la jauge descend,
 * le joueur voit venir, les colons partent après 90 ticks de bande `precaire` —
 * c'est la loi de Step169, la faim redevient seulement PAYANTE.
 */
function needShares(inputs: NeedInputs): { share: number; weight: number }[] {
  const { population, fed, served, beds, parks, airOk, age, comfortPopulationPerPark } = inputs;
  const shares = [
    // La faim d'abord : son poids est calculé juste après, il dépend des autres.
    { share: share(fed, population), weight: 0 },
    { share: share(served, population), weight: WATER_WEIGHT },
    { share: share(beds, population), weight: BED_WEIGHT },
  ];
  if (age >= AIR_NEED_AGE) shares.push({ share: airOk ? 1 : 0, weight: AIR_WEIGHT });
  if (age >= COMFORT_NEED_AGE) {
    shares.push({
      share: share(comfortPopulationPerPark * parks, population),
      weight: COMFORT_WEIGHT,
    });
  }
  const others = shares.slice(1).reduce((sum, need) => sum + need.weight, 0);
  shares[0]!.weight = others + 1;
  return shares;
}

/**
 * La cible de la jauge : la moyenne des parts servies, en pourcentage.
 *
 * Un village vide vise 100 % : il n'y a personne à mécontenter, et c'est la
 * porte de population — pas cette barre — qui empêche un village vide de
 * paraître prospère.
 */
/**
 * Le facteur des besoins ESSENTIELS : mangé, bu, logé.
 *
 * Une moyenne pondérée ne peut pas répondre à la fois à « ne pas manger doit
 * coûter cher » et « manquer d'eau ET de toit doit être pire que manquer d'un
 * seul » : dans une somme, deux besoins manquants pèsent exactement la somme de
 * leurs parts, jamais plus. Or la fiction — et la mesure — disent le contraire :
 * un village qui ne mange pas s'en va, un village sans eau ni toit s'en va
 * AUSSI, même s'il a du grain.
 *
 * D'où ce second facteur, multiplicatif : la part moyenne des trois besoins
 * essentiels. Manquer un besoin coûte sa part (dans la moyenne pondérée) ET
 * abaisse tout le reste (ici). C'est le modèle d'un camp qui se délite : les
 * manques se cumulent, ils ne s'additionnent pas.
 *
 * Effet mesuré sur les deux cas que la loi doit trancher : nourri mais sans eau
 * ni toit → **19 %** (au lieu de 57 % avec la seule moyenne pondérée), et sans
 * nourriture mais avec eau et toit → **29 %**. Les deux sont `precaire`, donc
 * les deux coûtent des colons après 90 ticks — la faim n'est plus gratuite et
 * le dénuement non plus.
 */
function essentialFactor(shares: { share: number }[]): number {
  const essentials = shares.slice(0, ESSENTIAL_NEED_COUNT);
  return essentials.reduce((sum, need) => sum + need.share, 0) / essentials.length;
}

export function satisfactionTarget(inputs: NeedInputs): number {
  if (inputs.population === 0) return 100;
  const shares = needShares(inputs);
  const weight = shares.reduce((sum, need) => sum + need.weight, 0);
  const served = shares.reduce((sum, need) => sum + need.share * need.weight, 0);
  const base = ((100 * served) / weight) * essentialFactor(shares);
  // Step176 : la chaleur est un BONUS additif et borné, pas un cinquième
  // besoin. Un besoin de plus aurait DILUÉ la moyenne (une maison froide
  // aurait fait baisser la cible de 20 points), c'est-à-dire une punition
  // déguisée — exactement ce que Step173 avait mesuré et refusé. Ici, hors
  // hiver (`warmth` null) la cible ne bouge pas d'un point.
  const warmth = inputs.warmth === null ? 0 : Math.min(1, Math.max(0, inputs.warmth));
  const bonus = Math.max(0, inputs.warmthBonus) * warmth;
  return Math.min(100, Math.round(base + bonus));
}
