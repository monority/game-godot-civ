#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/rules` et la difficulte livree.
 * Lit l'ancien TypeScript par Vite et ecrit les regles `standard`, l'identite
 * et les sondes de `isDifficultyId` dans godot/tests/fixtures/rules_oracle.json.
 * Les cles passent en snake_case, comme dans le portage GDScript.
 *
 * Usage : node tools/godot/gen-rules-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

const ID_PROBES = ["standard", "impossible", 42];

await with_modules(async (load) => {
  const difficulties = await load("/src/content/difficulties.ts");
  const standard = difficulties.DIFFICULTIES.standard;

  const oracle = {
    default_difficulty: difficulties.DEFAULT_DIFFICULTY,
    labels: Object.fromEntries(
      Object.entries(difficulties.DIFFICULTIES).map(([key, value]) => [key, value.label]),
    ),
    standard: {
      id: standard.id,
      rules: normalize(difficulties.resolveRules("standard")),
    },
    id_probes: ID_PROBES.map((value) => ({
      value,
      known: difficulties.isDifficultyId(value),
    })),
  };

  write_oracle("rules", oracle);
});
