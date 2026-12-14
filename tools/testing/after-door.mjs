#!/usr/bin/env node
/**
 * « Après la porte » loader (read-only): loads `after-door.ts` through Vite's
 * SSR module loader so the probe reads the project's own TypeScript and `@/`
 * alias, exactly like `ai-age1.mjs` does.
 *
 * Usage: node tools/testing/after-door.mjs [--ticks N] [--json]
 */
import { createServer } from "vite";

const argv = process.argv.slice(2);
const server = await createServer({
  server: { middlewareMode: true },
  appType: "custom",
  logLevel: "error",
});
try {
  const probe = await server.ssrLoadModule("/tools/testing/after-door.ts");
  process.exitCode = probe.run(argv);
} finally {
  await server.close();
}
