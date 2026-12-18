#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour le debut de `domain/progression` :
 * `hasTech` et `techLevel`.
 * Ecrit les cas dans godot/tests/fixtures/progression_oracle.json.
 *
 * Usage : node tools/godot/gen-progression-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const EFFECTS = [
  "farmFood",
  "wellWater",
  "quarryStone",
  "workshopCommerce",
  "logisticsRadius",
];

const HAS_TECH_IDS = ["masonry", "tradeRoutes", "inconnue"];

const TECH_LISTS = [
  { name: "none", techs: [] },
  { name: "one_commerce", techs: ["tradeRoutes"] },
  { name: "two_farm", techs: ["cropRotation", "irrigation"] },
  { name: "mixed", techs: ["cropRotation", "masonry", "irrigation", "deepMining"] },
  { name: "unknown_ignored", techs: ["inconnue", "masonry"] },
];

await with_modules(async (load) => {
  const progression = await load("/src/domain/progression/progression.ts");
  const cases = TECH_LISTS.map((item) => {
    const state = { researchedTechs: item.techs };
    const levels = Object.fromEntries(
      EFFECTS.map((effect) => [effect, progression.techLevel(state, effect)]),
    );
    const hasTech = Object.fromEntries(
      HAS_TECH_IDS.map((id) => [id, progression.hasTech(state, id)]),
    );
    return {
      name: item.name,
      techs: item.techs,
      expected: { levels, has_tech: hasTech },
    };
  });
  write_oracle("progression", { effects: EFFECTS, cases });
});
