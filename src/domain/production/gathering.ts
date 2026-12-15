import type { GameState } from "@/domain/simulation/state.js";
import type { Building } from "@/domain/building/building.js";
import { isActive } from "@/domain/building/building.js";
import { isRestingForTools } from "@/domain/building/tools.js";
import { cellKey, compareCellCoords } from "@/domain/shared/cells.js";
import { addFood } from "@/domain/resource/resource.js";
import { isLeanSeason } from "@/domain/season/season.js";
import {
  FOOD_GROUND_REGROWTH_TICKS,
  FOOD_GROUND_WINTER_REGROWTH_TICKS,
  GAME_REPRODUCTION_MIN_SHARE,
} from "@/content/gathering.js";
import {
  foodPostProfile,
  foodPostReachCells,
  groundKind,
  type FoodPostProfile,
} from "./foodGrounds.js";

/**
 * Gathering (Step152, owner 2026-12-04). The Stone Age's food, on the law the
 * board already used for wood: a staffed post next to a FINITE deposit, a fixed
 * yield per tick, and a countdown.
 *
 * One colonist gathers 2 food/tick against a farm's 3 — the owner's call, and
 * the whole point of the age: a farm is strictly better per hand and never runs
 * out, so it is the thing the band wants, and gathering is what it does until it
 * can want it. No logistics scaling here (farms and wells are exempt for the
 * same reason): a subsistence post is judged by its ground, not by its road.
 */
/** Step167-ter (propriétaire, 2026-12-08) : « une hutte de cueillette en
 *  premier âge devrait être assez pour contenter un village au tout début ».
 *  Une hutte nourrit donc DEUX maisons (8 bouches) : à cinq bouches elle laisse
 *  +3/tick avant gâchis, et son rendement (8) passe la porte d'admission
 *  (population + 1), donc le sixième colon arrive sans deuxième poste.
 *
 *  La ferme reste l'amélioration (12/tick pour une main, contre 8, et un sol
 *  qui ne s'épuise pas), et la cueillette reste bornée par son terrain. */
/**
 * Les lectures de portée et de rendement ont une maison depuis Step183
 * (`foodGrounds.ts`) : le chasseur partage la géométrie de la hutte sans en
 * partager le sol. On les ré-exporte ici parce que c'est ce module que lisent
 * les écrans et les bancs — aucune surface n'a besoin de savoir qu'il y a deux
 * fichiers.
 */
export {
  FOOD_HUT_FAR_EFFICIENCY,
  FOOD_HUT_REACH,
  FOOD_PER_GATHERING_HUT_PER_TICK,
  foodHutReachCells,
  foodPostReachCells,
  groundInReach,
  foodGroundsOfKind,
} from "./foodGrounds.js";

/**
 * The posts that really bring something back this tick: operational, awake,
 * staffed, and not resting for a tool. One predicate for the phase, the
 * forecast and the panel, so no surface can name a different set of workers.
 * Posts never rest in the lean season (only the fields do) — the ground is what
 * gives out, and that is the depletion countdown, not a calendar.
 *
 * Step183: a post is "the hut" or "the hunting camp", and the difference lives
 * in its PROFILE (`foodPostProfile`), never in a type test here — a third post
 * would otherwise have to be added to four phases and forgotten in the fifth.
 */
function workingPosts(state: GameState): Array<{ post: Building; profile: FoodPostProfile }> {
  const posts: Array<{ post: Building; profile: FoodPostProfile }> = [];
  for (const building of Object.values(state.buildings)) {
    const profile = foodPostProfile(building.type);
    if (!profile || !isActive(building) || !building.staffed) continue;
    if (isRestingForTools(state, building)) continue;
    posts.push({ post: building, profile });
  }
  return posts;
}

/** How many gathering huts are feeding the colony (the stats panel's reading). */
export function workingGatheringHuts(state: GameState): number {
  return workingPosts(state).filter(({ profile }) => profile.kind === "forage").length;
}

/** How many hunting camps are feeding the colony this tick (Step183). */
export function workingHuntingCamps(state: GameState): number {
  return workingPosts(state).filter(({ profile }) => profile.kind === "game").length;
}

/**
 * How one post's yield is spread over the grounds it can walk to this tick
 * (PURE): the yield is shared by weight — adjacent grounds weigh 1, grounds two
 * cells away weigh 0.75 — with the remainder going to the nearest, then to the
 * canonical order. A saturated ground is skipped on the next pass, so a post
 * standing between a rich patch and an empty one still fills its basket.
 *
 * `reserved` is what the posts applied before this one already take from the
 * same grounds: a ground is only as deep as what nobody has claimed yet, which
 * is what keeps the forecast from promising one patch to two posts (Step167-
 * quinquies, measured: ground 5, two huts, forecast 10, harvest 5).
 *
 * Sharing matters: before, a hut drank one neighbour dry while four others
 * stood untouched, which is what made a patch last about a minute of real time.
 *
 * Step183: the ground must be of the post's NATURE — a hunter never plans a
 * berry patch, and a hut never plans a herd.
 */
/**
 * Le partage d'un budget sur des poids (PURE) : le plancher partout, puis le
 * reste aux plus fortes fractions, à égalité par ordre canonique. Extrait du
 * plan de récolte en Step183 pour garder la fonction sous ses 60 lignes — le
 * calcul n'a pas bougé d'un chiffre.
 */
function weightedGrants(budget: number, weights: readonly number[]): number[] {
  const weightSum = weights.reduce((sum, weight) => sum + weight, 0);
  const quotas = weights.map((weight) => (budget * weight) / weightSum);
  const grants = quotas.map((quota) => Math.floor(quota));
  let left = budget - grants.reduce((sum, grant) => sum + grant, 0);
  const byRemainder = quotas
    .map((quota, index) => ({ index, fraction: quota - Math.floor(quota) }))
    .sort((a, b) => b.fraction - a.fraction || a.index - b.index);
  for (const { index } of byRemainder) {
    if (left <= 0) break;
    grants[index] = (grants[index] ?? 0) + 1;
    left -= 1;
  }
  return grants;
}

function postTakePlan(
  state: GameState,
  post: Building,
  profile: FoodPostProfile,
  reserved: ReadonlyMap<string, number>,
): Array<{ x: number; y: number; amount: number }> {
  const cells = foodPostReachCells(post.x, post.y, profile.reach)
    .map((cell) => {
      const deposit = state.foodDeposits[cellKey(cell.x, cell.y)];
      const remaining =
        deposit && groundKind(deposit) === profile.kind ? deposit.remaining : 0;
      return {
        ...cell,
        remaining: remaining - (reserved.get(cellKey(cell.x, cell.y)) ?? 0),
      };
    })
    .filter((cell) => cell.remaining > 0);
  const taken = new Map<string, number>();
  let budget = profile.yieldPerTick;

  while (budget > 0) {
    const open = cells.filter(
      (cell) => cell.remaining > (taken.get(cellKey(cell.x, cell.y)) ?? 0),
    );
    if (open.length === 0) break;

    const weights = open.map((cell) => (cell.distance === 1 ? 1 : profile.farEfficiency));
    const grants = weightedGrants(budget, weights);

    let progressed = false;
    for (const [index, cell] of open.entries()) {
      const key = cellKey(cell.x, cell.y);
      const already = taken.get(key) ?? 0;
      const room = cell.remaining - already;
      const grant = Math.min(grants[index] ?? 0, room);
      if (grant <= 0) continue;
      taken.set(key, already + grant);
      budget -= grant;
      progressed = true;
    }
    if (!progressed) break;
  }

  return cells
    .map((cell) => ({
      x: cell.x,
      y: cell.y,
      amount: taken.get(cellKey(cell.x, cell.y)) ?? 0,
    }))
    .filter((cell) => cell.amount > 0);
}

/**
 * The tick's full plan (PURE): every working post, in the order the phase
 * applies them — canonical cell order, so two posts sharing a ground always
 * resolve the same way whatever the insertion order of the buildings map — and
 * with each post's quote already net of what the preceding ones take.
 *
 * ONE function for the forecast and the harvest (Step167-quinquies). They used
 * to plan each post alone, and the sum of the parts could exceed the whole: two
 * huts over a ground of 5 announced 10 and delivered 5.
 */
function postTakePlans(
  state: GameState,
): Array<{ hut: Building; cells: Array<{ x: number; y: number; amount: number }> }> {
  const posts = workingPosts(state).sort((a, b) => compareCellCoords(a.post, b.post));
  const reserved = new Map<string, number>();
  return posts.map(({ post, profile }) => {
    const cells = postTakePlan(state, post, profile, reserved);
    for (const cell of cells) {
      const key = cellKey(cell.x, cell.y);
      reserved.set(key, (reserved.get(key) ?? 0) + cell.amount);
    }
    return { hut: post, cells };
  });
}

/**
 * What the posts will bring in on the coming tick (PURE): the nominal yield,
 * capped by the ground each one reaches and by what the posts before it took.
 * This is the number every forecast reads — the food panel, the granary
 * countdown, the reserve doctrine — so a projection can never promise food the
 * ground no longer holds, nor the same unit to two posts.
 */
export function gatheringYieldForTick(state: GameState): number {
  let produced = 0;
  for (const { cells } of postTakePlans(state)) {
    produced += cells.reduce((sum, cell) => sum + cell.amount, 0);
  }
  return produced;
}

/**
 * Tick phase: the staffed posts take from their grounds and the food lands in
 * the granary. Returns what was actually gathered (never more than the grounds
 * hold) — the same "no ex-nihilo" contract as wood extraction.
 */
export function produceGatheredFood(state: GameState): number {
  let taken = 0;
  for (const plan of postTakePlans(state)) {
    for (const cell of plan.cells) {
      const deposit = state.foodDeposits[cellKey(cell.x, cell.y)];
      if (!deposit) continue;
      const amount = Math.min(cell.amount, deposit.remaining);
      if (amount <= 0) continue;
      deposit.remaining -= amount;
      taken += amount;
    }
  }
  addFood(state.resources, taken);
  return taken;
}

/**
 * The land's own clock. Every FORAGE ground below its ceiling gains one unit on
 * the regrowth beat — slow enough that no band can grow on it, fast enough that
 * an abandoned ground feeds a smaller band later instead of staying sterile
 * forever (owner: « les coins épuisés se renouvellent au fil du temps »).
 *
 * The lean season changes the BEAT, not the ground (owner 2026-12-04): the same
 * bushes stay, they simply germinate twice as slowly
 * (`FOOD_GROUND_WINTER_REGROWTH_TICKS`), which is what "le sol devient moins
 * fertile" costs in the model. Nothing is ever removed from a patch by the
 * weather — the harvest's winter loss is the granary surcharge, not the bush.
 *
 * Step190 (propriétaire 2026-12-15 : « sur les animaux il faut en laisser pour
 * qu'il se reproduise ») : le GIBIER repousse comme la cueillette, au même
 * rythme, MAIS seulement s'il en reste au moins la part de reproduction
 * (`GAME_REPRODUCTION_MIN_SHARE` de la capacité). Sous ce seuil le troupeau a
 * été vidé : il ne revient pas. C'est la différence avec la cueillette, dont
 * les buissons repoussent quel que soit ce qu'il en reste.
 */
export function regrowFoodGrounds(state: GameState): number {
  const interval = isLeanSeason(state.tick)
    ? FOOD_GROUND_WINTER_REGROWTH_TICKS
    : FOOD_GROUND_REGROWTH_TICKS;
  if (state.tick % interval !== 0) return 0;
  let grown = 0;
  for (const deposit of Object.values(state.foodDeposits)) {
    if (deposit.remaining >= deposit.capacity) continue;
    if (groundKind(deposit) === "game" && !herdReproduces(deposit)) continue;
    deposit.remaining += 1;
    grown += 1;
  }
  return grown;
}

/** Un troupeau ne se reproduit que s'il en reste assez (Step190). */
function herdReproduces(deposit: { remaining: number; capacity: number }): boolean {
  return deposit.remaining >= Math.ceil(deposit.capacity * GAME_REPRODUCTION_MIN_SHARE);
}

