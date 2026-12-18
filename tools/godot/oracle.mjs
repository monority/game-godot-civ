/**
 * Outils partages par les generateurs d'oracle TS -> Godot
 * (`tools/godot/gen-*-oracle.mjs`).
 */
import { writeFileSync, mkdirSync } from "node:fs";
import { createServer } from "vite";

/** Cle de champ en snake_case (convention Godot). */
export const snake = (key) => key.replace(/[A-Z]/g, (letter) => "_" + letter.toLowerCase());

/** Normalise les cles d'un objet (champs), recursivement. */
export const normalize = (value) => {
  if (Array.isArray(value)) return value.map(normalize);
  if (value && typeof value === "object") {
    return Object.fromEntries(
      Object.entries(value).map(([key, item]) => [snake(key), normalize(item)]),
    );
  }
  return value;
};

/** Ecrit godot/tests/fixtures/<name>_oracle.json. */
export function write_oracle(name, oracle) {
  const dir = new URL("../../godot/tests/fixtures/", import.meta.url);
  mkdirSync(dir, { recursive: true });
  writeFileSync(new URL(name + "_oracle.json", dir), JSON.stringify(oracle, null, 2) + "\n");
  console.log("oracle ecrit : " + name + "_oracle.json");
}

/** Copie profonde de donnees JSON (les cas d'oracle sont des donnees pures). */
export const clone_data = (value) => JSON.parse(JSON.stringify(value));

/** Forme comparable des gisements : les champs optionnels vides sont omis. */
export const serialize_deposits = (deposits) =>
  Object.fromEntries(
    Object.entries(deposits).map(([key, deposit]) => [
      key,
      {
        remaining: deposit.remaining,
        capacity: deposit.capacity,
        ...(deposit.kind === undefined ? {} : { kind: deposit.kind }),
        ...(deposit.home === undefined ? {} : { home: deposit.home }),
      },
    ]),
  );

/** Charge les modules TS par Vite SSR, puis ferme le serveur. */
export async function with_modules(run) {
  const server = await createServer({
    server: { middlewareMode: true },
    appType: "custom",
    logLevel: "error",
  });
  try {
    await run((path) => server.ssrLoadModule(path));
  } finally {
    await server.close();
  }
}
