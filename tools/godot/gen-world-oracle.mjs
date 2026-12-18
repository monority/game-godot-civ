#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/world`.
 * Appelle `createWorld`, `inBounds` et `isBlocked` de l'ancien code et ecrit
 * les cas dans godot/tests/fixtures/world_oracle.json.
 *
 * Usage : node tools/godot/gen-world-oracle.mjs
 */
import { write_oracle, with_modules } from "./oracle.mjs";

const CREATE_CASES = [
  { name: "shipped_seed", config: { seed: "nova-default", width: 24, height: 24 } },
  { name: "small_board", config: { seed: "small", width: 10, height: 8 } },
  {
    name: "explicit_blocked_and_duplicates",
    config: {
      seed: "nova-default",
      width: 12,
      height: 10,
      blocked_cells: ["2,1", "2,1", "0,0", "11,9"],
    },
  },
];

const PROBES = [
  { x: -1, y: 0 },
  { x: 0, y: 0 },
  { x: 5, y: 3 },
  { x: 6, y: 3 },
  { x: 0, y: 4 },
  { x: 2, y: 1 },
  { x: 2, y: 2 },
];

const toConfig = (config) => ({
  seed: config.seed,
  width: config.width,
  height: config.height,
  blockedCells: config.blocked_cells ?? [],
});

await with_modules(async (load) => {
  const world = await load("/src/domain/world/world.ts");

  const create_cases = CREATE_CASES.map((item) => {
    const created = world.createWorld(toConfig(item.config));
    return {
      name: item.name,
      config: item.config,
      expected: {
        seed: created.seed,
        width: created.width,
        height: created.height,
        blocked_cells: Object.keys(created.blockedCells).sort(),
      },
    };
  });

  const probeConfig = {
    seed: "probe",
    width: 6,
    height: 4,
    blocked_cells: ["2,1"],
  };
  const probeWorld = world.createWorld(toConfig(probeConfig));
  const probe_cases = [
    {
      name: "probe_board",
      config: probeConfig,
      probes: PROBES.map((point) => ({
        x: point.x,
        y: point.y,
        in_bounds: world.inBounds(point.x, point.y, probeWorld),
        blocked: world.isBlocked(probeWorld, point.x, point.y),
      })),
    },
  ];

  write_oracle("world", { create_cases, probe_cases });
});
