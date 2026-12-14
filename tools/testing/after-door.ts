/**
 * Sonde « après la porte » : que fait le joueur entre la porte de l'âge 1 et
 * l'âge 2 ?
 *
 * Le banc `ai-age1` s'arrête à la porte (« tout ce qui suit est l'histoire d'un
 * autre âge »). Cette sonde commence là où il finit : elle joue le joueur de
 * référence (`playGame`, carte vide) sans plafond d'âge, et relève le tick de
 * chaque porte, la population, les technos achetées et les bâtiments posés.
 *
 * Lecture seule : aucun réglage, aucune règle. Une sonde qui toucherait au jeu
 * mentirait sur ce qu'elle prétend mesurer.
 *
 * Usage : node tools/testing/after-door.mjs [--ticks N] [--json]
 */
import { playGame, SHIPPED_TUNING } from "../../tests/selfplay.governor.js";
import { SHIPPED_WORLD_CONFIG } from "@/content/world.js";
import { TECH_DEFINITIONS } from "@/content/techs.js";
import type { GameState } from "@/domain/simulation/state.js";
import type { BuildingType } from "@/content/buildings.js";
import {
  canAdvanceAge,
  evaluateMilestones,
} from "@/domain/progression/progression.js";
import { housingCapacity } from "@/domain/population/population.js";
import { environmentalQuality } from "@/domain/environment/environment.js";
import { staffingDecision } from "@/domain/jobs/jobs.js";
import { carrierCount } from "@/domain/building/heating.js";
import { BUILDING_DEFINITIONS } from "@/content/buildings.js";

/** Fenêtre par défaut : 1 500 ticks = le budget des bancs longs. */
const DEFAULT_TICKS = 1500;
/**
 * Plafond de MAISONS du joueur de référence. `playGame` en pose 14 par défaut,
 * ce qui arrête la colonie à 84 bouches à l'âge 3 (14 × 6 lits) : c'est le banc
 * qui s'arrête, pas le jeu. La sonde l'ouvre, et l'imprime pour que la lecture
 * ne confonde plus les deux.
 */
const DEFAULT_HOUSES = 40;

interface Row {
  tick: number;
  age: number;
  population: number;
  housing: number;
  satisfaction: number;
  /** Qualité de l'air : une des trois clés d'admission depuis l'âge 2. */
  air: number;
  food: number;
  water: number;
  wood: number;
  stone: number;
  planks: number;
  money: number;
  staffed: number;
  buildings: number;
  /**
   * Step188 étape 1 : les mains qui NE FONT RIEN ce tick.
   *
   * Une seule source de lecture, la loi de staffage du tick
   * (`staffingDecision`) plus les porteurs de bois (le seul emploi filler qui
   * existe) : une seconde formule ici mesurerait un autre jeu.
   */
  idleHands: number;
  gateOpen: boolean;
  milestonesDone: number;
  milestonesTotal: number;
  built: BuildingType[];
  techs: string[];
}

/** Les mains non employées : population moins les postes staffés moins les porteurs. */
function idleHands(state: GameState): number {
  const { assigned } = staffingDecision(state);
  let posted = 0;
  for (const building of Object.values(state.buildings)) {
    if (!assigned.has(building.id)) continue;
    posted += BUILDING_DEFINITIONS[building.type].jobCapacity;
  }
  return Math.max(0, state.population - posted - carrierCount(state));
}

function techLabel(id: string): string {
  return TECH_DEFINITIONS[id]?.displayName ?? id;
}

function snapshot(
  state: GameState,
  seenBuildings: Set<string>,
  seenTechs: Set<string>,
): Row {
  const built: BuildingType[] = [];
  for (const building of Object.values(state.buildings)) {
    if (seenBuildings.has(building.id)) continue;
    seenBuildings.add(building.id);
    if (building.type === "colonyCenter") continue;
    built.push(building.type);
  }
  const techs = state.researchedTechs.filter((id) => !seenTechs.has(id)).map(techLabel);
  for (const id of state.researchedTechs) seenTechs.add(id);
  const milestones = evaluateMilestones(state, state.age);
  return {
    tick: state.tick,
    age: state.age,
    population: state.population,
    housing: housingCapacity(state),
    satisfaction: state.satisfaction,
    air: environmentalQuality(state),
    food: Math.floor(state.resources.food),
    water: Math.floor(state.resources.water),
    wood: Math.floor(state.resources.wood),
    stone: Math.floor(state.resources.stone),
    planks: Math.floor(state.resources.planks),
    money: Math.floor(state.resources.money),
    staffed: Object.values(state.buildings).filter((b) => b.staffed).length,
    idleHands: idleHands(state),
    buildings: Object.keys(state.buildings).length,
    gateOpen: canAdvanceAge(state),
    milestonesDone: milestones.filter((m) => m.done).length,
    milestonesTotal: milestones.length,
    built,
    techs,
  };
}

function playAfterDoor(tickBudget: number, houses: number): Row[] {
  const rows: Row[] = [];
  const seenBuildings = new Set<string>();
  const seenTechs = new Set<string>();
  playGame({
    opening: "village",
    stopEarly: false,
    tickBudget,
    housingCap: houses,
    config: SHIPPED_WORLD_CONFIG,
    tuning: SHIPPED_TUNING,
    onTick: (state) => {
      rows.push(snapshot(state, seenBuildings, seenTechs));
    },
  });
  return rows;
}

function printAgeLine(rows: Row[], age: number): void {
  const inAge = rows.filter((row) => row.age === age);
  const first = inAge[0];
  const last = inAge[inAge.length - 1];
  if (!first || !last) {
    console.log(`  âge ${String(age)} : jamais atteint dans la fenêtre`);
    return;
  }
  const gate = inAge.find((row) => row.gateOpen);
  const stalls = inAge.filter((row) => row.population < first.population).length;
  console.log(
    `  âge ${String(age)} : t${String(first.tick)} → t${String(last.tick)} ` +
      `(${String(inAge.length)} ticks) · bouches ${String(first.population)} → ${String(last.population)}` +
      (gate ? ` · porte ouverte t${String(gate.tick)}` : " · porte jamais ouverte"),
  );
  console.log(
    `    satisfaction min ${String(Math.min(...inAge.map((row) => row.satisfaction)))} %` +
      ` · air min ${String(Math.min(...inAge.map((row) => row.air)).toFixed(2))}` +
      ` · nourriture à 0 sur ${String(inAge.filter((row) => row.food === 0).length)} ticks` +
      ` · eau à 0 sur ${String(inAge.filter((row) => row.water === 0).length)} ticks` +
      ` · bois à 0 sur ${String(inAge.filter((row) => row.wood === 0).length)} ticks` +
      ` · planches à 0 sur ${String(inAge.filter((row) => row.planks === 0).length)} ticks` +
      ` · ticks en recul de population ${String(stalls)}`,
  );
  console.log(
    `    stocks max : bois ${String(Math.max(...inAge.map((row) => row.wood)))}` +
      ` · pierre ${String(Math.max(...inAge.map((row) => row.stone)))}` +
      ` · planches ${String(Math.max(...inAge.map((row) => row.planks)))}` +
      ` · nourriture ${String(Math.max(...inAge.map((row) => row.food)))}`,
  );
  const idle = inAge.map((row) => row.idleHands);
  const sum = idle.reduce((total, value) => total + value, 0);
  console.log(
    `    mains libres : min ${String(Math.min(...idle))} · moyenne ` +
      `${(sum / idle.length).toFixed(1)} · max ${String(Math.max(...idle))}` +
      ` · ticks à 0 main libre ${String(idle.filter((value) => value === 0).length)} / ${String(idle.length)}`,
  );
}

function printActions(rows: Row[]): void {
  console.log("\n  Ce que le joueur pose (ticks d'action)");
  let shown = 0;
  for (const row of rows) {
    if (row.built.length === 0 && row.techs.length === 0) continue;
    const parts = [...row.built, ...row.techs.map((id) => `techno ${id}`)];
    console.log(`  ${String(row.tick).padStart(4)} · âge ${String(row.age)} · ${parts.join(", ")}`);
    shown += 1;
  }
  if (shown === 0) console.log("  aucune construction, aucune techno");
  const idle = rows.filter((row) => row.built.length === 0 && row.techs.length === 0).length;
  console.log(`  ticks sans construction ni techno : ${String(idle)} / ${String(rows.length)}`);
}

function printReport(rows: Row[], houses: number): void {
  const last = rows[rows.length - 1];
  if (!last) return;
  const ages = [...new Set(rows.map((row) => row.age))];
  console.log(
    `Après la porte — carte vide, joueur de référence, ${String(rows.length)} ticks · ` +
      `plafond du joueur ${String(houses)} maisons · âges ${ages.join("→")} · ` +
      `bouches max ${String(Math.max(...rows.map((row) => row.population)))}`,
  );
  for (const age of [1, 2, 3]) printAgeLine(rows, age);
  console.log(
    `\n  Fin de fenêtre : t${String(last.tick)} · âge ${String(last.age)} · bouches ${String(last.population)}` +
      ` · satisfaction ${String(last.satisfaction)} % · food ${String(last.food)}` +
      ` · eau ${String(last.water)} · bois ${String(last.wood)} · planches ${String(last.planks)}` +
      ` · argent ${String(last.money)}`,
  );
  console.log(
    `  bouches/lits ${String(last.population)}/${String(last.housing)}` +
      ` · postes staffés ${String(last.staffed)} · bâtiments ${String(last.buildings)}` +
      ` · portes franchies ${String(ages.length - 1)}`,
  );
  printPlateau(rows);
  printActions(rows);
}

/** Où la population s'arrête, et ce qui la retient (lits libres ou autre chose). */
function printPlateau(rows: Row[]): void {
  const peak = Math.max(...rows.map((row) => row.population));
  const firstPeak = rows.find((row) => row.population === peak);
  if (!firstPeak) return;
  const free = rows.filter((row) => row.housing > row.population).length;
  console.log(
    `\n  Pic de population ${String(peak)} bouches à t${String(firstPeak.tick)} ` +
      `(${String(rows.length - firstPeak.tick)} ticks de fenêtre après le pic)`,
  );
  console.log(
    `  ticks avec un lit libre : ${String(free)} / ${String(rows.length)}` +
      ` · lits au pic : ${String(firstPeak.housing)}`,
  );
}

function readNumber(argv: string[], flag: string, fallback: number): number {
  const index = argv.indexOf(flag);
  if (index < 0) return fallback;
  const value = Number(argv[index + 1]);
  if (!Number.isFinite(value) || value <= 0) {
    throw new Error(`${flag} attend un entier positif`);
  }
  return value;
}

export function run(argv: string[]): number {
  let ticks: number;
  let houses: number;
  try {
    ticks = readNumber(argv, "--ticks", DEFAULT_TICKS);
    houses = readNumber(argv, "--houses", DEFAULT_HOUSES);
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    return 1;
  }
  const rows = playAfterDoor(ticks, houses);
  if (rows.length === 0) {
    console.error("le joueur de référence n'a joué aucun tick");
    return 1;
  }
  if (argv.includes("--json")) {
    console.log(JSON.stringify({ rows }, null, 2));
    return 0;
  }
  printReport(rows, houses);
  return 0;
}
