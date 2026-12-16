#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/rules` et la difficulte livree.
 * Lit l'ancien TypeScript par Vite et ecrit les regles `standard`, l'identite
 * et les sondes de `isDifficultyId` dans godot/tests/fixtures/rules_oracle.json.
 * Les cles passent en snake_case, comme dans le portage GDScript.
 *
 * Usage : node tools/godot/gen-rules-oracle.mjs
 */
import { writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "vite";

const ID_PROBES = ["standard", "impossible", 42];

const snake = (key) => key.replace(/[A-Z]/g, (letter) => "_" + letter.toLowerCase());

/** Normalise les cles d'un objet (champs), recursivement. */
const normalize = (value) => {
  if (Array.isArray(value)) return value.map(normalize);
  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [snake(key), normalize(item)]),
    );
  }
  return value;
};

const server = await createServer({
  server: { middlewareMode: true },
  appType: "custom",
  logLevel: "error",
});
try {
  const difficulties = await server.ssrLoadModule("/src/content/difficulties.ts");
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

  const dir = new URL("../../godot/tests/fixtures/", import.meta.url);
  mkdirSync(dir, { recursive: true });
  writeFileSync(new URL("rules_oracle.json", dir), JSON.stringify(oracle, null, 2) + "\n");
  console.log("oracle ecrit : rules_oracle.json");
} finally {
  await server.close();
}
