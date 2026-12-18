/**
 * Foraging grounds (Step152, owner decision 2026-12-04).
 *
 * The Stone Age cannot hand the player five farms at tick 0: the farm IS the
 * Neolithic revolution (docs/roadmap/Step151-stone-age.md §12.2, agriculture
 * 12 000–10 000 BP), so granting it makes the age sell increments on an
 * acquisition. The opening therefore feeds itself from the LAND, with the law
 * the board already knows for wood: a finite cell-keyed deposit, a staffed post
 * next to it, a fixed yield per tick — and a countdown.
 *
 * The three measured properties of that law are the design:
 *  - a gathering hut feeds FEWER mouths per hand than a farm (2 against 3), so
 *    the farm is an upgrade, never a sidegrade (§14.2);
 *  - the ground runs out and only creeps back, so "how long can we stay here?"
 *    is the age's own clock instead of an arbitrary countdown (§14.2);
 *  - in winter the SOIL is less fertile and the bushes germinate more slowly,
 *    while the harvest itself deteriorates faster (owner 2026-12-04: « le sol
 *    devient moins fertile mais les fruits se détériorent plus vite à cause du
 *    temps. Les buissons restent mais leur germination est plus longue »). The
 *    bushes are therefore never destroyed: only the regrowth interval grows
 *    and the granary rate rises (`LEAN_SEASON_SPOILAGE_SURCHARGE`).
 */

/**
 * Food a full ground cell holds. Sized from TWO measured constraints, not from
 * taste:
 *
 *  - the session contract (docs/game/12-SESSION-CONTRACT.md) promises a player
 *    who issues no command loses nobody for 120 ticks. At 70 the shipped band
 *    emptied its five grounds at t37 and was dead by t60 — measured, and the
 *    first sizing of this step;
 *  - the opening draws 10/tick from the land against 2,5/tick of regrowth, so
 *    five cells of 250 last about 150 ticks: the larder outlives the contract
 *    and still ends, which is what makes gathering a stage and not a loop.
 *    (Measured at 200 per cell: the harvest held 11/tick to t110, the last
 *    ground went at t113 and the colony died at 120 — one tick inside the
 *    contract, hence the fifth of a cell more.)
 *
 * The pressure the band really feels is not starvation before the gate (it
 * settles at ~22 food, measured) but STAGNATION: 11/tick against 10 eaten is no
 * surplus, so nothing new can be built until a farm feeds three mouths per hand
 * instead of two.
 */
// Step167-bis (propriétaire, 2026-12-08) : la hutte passe de 2 à 5/tick, donc
// un terrain de 250 ne tient plus que 50 ticks au lieu de 125 — la colonie D2
// mourait de faim à t60 sur une carte pourtant plus riche. 1 000 par cellule
// tient 200 ticks à plein régime (et bien plus avec la repousse), ce qui place
// la fin de la cueillette après la porte de l'âge 1 au lieu d'avant elle.
//
// Step167-ter : la hutte passe à 8/tick, donc 1 000 par cellule tient 125 ticks
// à plein régime — encore au-delà de la porte et de la deuxième hutte.
export const FOOD_GROUND_AMOUNT_PER_CELL = 1000;

/** Grounds the day-0 colony is seeded with (one hut each). */
export const D2_FOOD_GROUNDS = 5;

/**
 * LA NATURE D'UN TERRAIN (Step183, propriétaire 2026-12-11 : « ok chasseurs »).
 *
 * La même table `foodDeposits` porte deux nourritures que le tick ne confond
 * pas : la terre qu'on cueille (`forage`) et le gibier qu'on chasse (`game`).
 * Une hutte ne mange pas le gibier, un chasseur ne cueille pas les baies —
 * c'était la seule façon de donner aux chasseurs un sol À EUX sans ouvrir une
 * deuxième table de gisements, une migration de sauvegarde et un second
 * dessin de carte. Absent = `forage` : une sauvegarde antérieure (et tout
 * terrain posé par un test ou par la composition d'ouverture) reste
 * exactement ce qu'il était.
 */
export type FoodGroundKind = "forage" | "game";

/**
 * Le gibier d'une cellule de la carte livrée (Step183).
 *
 * Plus petit qu'un terrain de cueillette (800 contre 2 000) : un chasseur
 * rapporte plus par main qu'une hutte (12 contre 8, le rendement d'une ferme),
 * il vide donc sa réserve en une centaine de ticks. Le gibier repousse COMME
 * la cueillette depuis Step190, mais seulement si l'on en laisse assez pour
 * qu'il se reproduise (`GAME_REPRODUCTION_MIN_SHARE`) : un troupeau chassé
 * jusqu'au seuil ne revient plus. C'est le coup de collier de l'âge 1, pas son
 * régime — l'âge 2 apporte la ferme, qui, elle, ne s'épuise jamais.
 */
export const GAME_GROUND_AMOUNT_PER_CELL = 800;

/**
 * La part d'un troupeau qu'il faut LAISSER pour qu'il se reproduise (Step190,
 * propriétaire 2026-12-15 : « sur les animaux il faut en laisser pour qu'il se
 * reproduise »).
 *
 * Un quart de la capacité de la cellule : sous ce seuil, le troupeau ne
 * repousse plus (il a été vidé) ; au seuil ou au-dessus, il reprend son rythme
 * de reproduction, le même que la cueillette — 1 unité par cellule tous les 2
 * ticks, 4 en hiver. Le seuil est une PART et non un nombre fixe, pour qu'une
 * cellule plus petite ou plus grande garde la même règle.
 */
export const GAME_REPRODUCTION_MIN_SHARE = 0.25;

/**
 * Le rendement d'un camp de chasseurs (Step183) : 12 nourriture/tick pour une
 * main, exactement ce qu'une ferme donne — la chasse est le seul poste de
 * l'âge 1 qui ne se paie pas en patience. Ce qu'elle coûte est ailleurs : il
 * faut laisser au troupeau de quoi se reproduire (Step190), et le camp se paie
 * en pierre (une pointe taillée).
 */
export const FOOD_PER_HUNTING_CAMP_PER_TICK = 12;

/**
 * LE GIBIER MOBILE (Step191, propriétaire 2026-12-15 : « le gibier bouge »).
 *
 * Un troupeau n'est plus fixé à sa cellule : il a une AIRE d'origine (sa
 * cellule de départ), et il s'en éloigne d'au plus `GAME_HERD_RANGE` cases
 * (Manhattan). Tous les `GAME_HERD_MOVE_EVERY` ticks, il a
 * `GAME_HERD_MOVE_CHANCE` de faire un pas d'une case orthogonale, vers une
 * case libre, sans jamais sortir de son aire. Le tirage est DÉTERMINISTE :
 * fonction pure de (graine du monde, tick, aire d'origine), jamais Math.random.
 *
 * Pourquoi ces valeurs : le rythme d'un troupeau est celui d'une saison qui
 * avance — un pas toutes les 10 ticks, une chance sur deux —, et le rayon de
 * 2 cases est celui qu'un camp de chasseurs atteint (`FOOD_HUT_REACH`) : le
 * troupeau peut donc sortir de portée puis y revenir, sans jamais s'éloigner
 * de son coin de carte.
 */
export const GAME_HERD_RANGE = 2;
export const GAME_HERD_MOVE_EVERY = 10;
export const GAME_HERD_MOVE_CHANCE = 0.5;

/**
 * Regrowth rhythm: every ground cell under its ceiling gains ONE unit every
 * `FOOD_GROUND_REGROWTH_TICKS` ticks. Slower than a hut drinks (2/tick), by
 * design: a band can subsist on a ground it barely works, never grow on one.
 * Measured on the day-0 band (five huts, ten mouths): 10 taken against 2,5
 * grown per tick, so 250 units last about 33 ticks — the age gate is at 37.
 */
export const FOOD_GROUND_REGROWTH_TICKS = 2;

/**
 * Regrowth interval in the lean season: the SAME bushes, twice as long to
 * germinate. The ground never loses stock to winter — the patch simply stops
 * keeping up with a full-time hut, and the harvest's own loss is carried by
 * `LEAN_SEASON_SPOILAGE_SURCHARGE`.
 */
export const FOOD_GROUND_WINTER_REGROWTH_TICKS = 4;
