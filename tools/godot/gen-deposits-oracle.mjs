#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/world` (deposits).
 * Appelle `normalizeDeposits`, `depositCapacities`, `addDepositSeeds`,
 * `extractAdjacent`, `extractFromSources`, `regrowAdjacent` et
 * `hasDepositAt` de l'ancien code et ecrit les cas dans
 * godot/tests/fixtures/deposits_oracle.json.
 *
 * Usage : node tools/godot/gen-deposits-oracle.mjs
 */
import { clone_data, serialize_deposits, write_oracle, with_modules } from "./oracle.mjs";

const NORMALIZE_CASES = [
  { name: "empty", seeds: [] },
  { name: "single", seeds: [{ x: 1, y: 2, amount: 400 }] },
  {
    name: "duplicates_sum",
    seeds: [
      { x: 1, y: 2, amount: 400 },
      { x: 1, y: 2, amount: 100 },
    ],
  },
  { name: "game_gets_home", seeds: [{ x: 4, y: 5, amount: 800, kind: "game" }] },
  { name: "forage_kind_kept", seeds: [{ x: 2, y: 2, amount: 2000, kind: "forage" }] },
  {
    name: "merge_kind_precedence",
    seeds: [
      { x: 3, y: 3, amount: 100, kind: "game" },
      { x: 3, y: 3, amount: 50 },
    ],
  },
];

const ADD_CASES = [
  {
    name: "add_to_empty",
    base: {},
    seeds: [
      { x: 1, y: 2, amount: 400 },
      { x: 1, y: 2, amount: 100 },
    ],
  },
  {
    name: "add_keeps_existing_kind_and_home",
    base: { "2,2": { remaining: 100, capacity: 300, kind: "game", home: "1,1" } },
    seeds: [{ x: 2, y: 2, amount: 50 }],
  },
  {
    name: "new_game_gets_key_as_home",
    base: { "2,2": { remaining: 100, capacity: 300 } },
    seeds: [{ x: 2, y: 2, amount: 800, kind: "game" }],
  },
];

const EXTRACT_BASE = {
  "5,4": { remaining: 2, capacity: 400 },
  "4,5": { remaining: 10, capacity: 400 },
  "6,5": { remaining: 10, capacity: 400 },
  "5,6": { remaining: 10, capacity: 400 },
  "4,4": { remaining: 400, capacity: 400 },
};

const EXTRACT_CASES = [
  { name: "canonical_order", base: EXTRACT_BASE, x: 5, y: 5, amount: 5 },
  { name: "more_than_available", base: EXTRACT_BASE, x: 5, y: 5, amount: 100 },
  { name: "nothing_adjacent", base: { "4,4": { remaining: 400, capacity: 400 } }, x: 5, y: 5, amount: 5 },
  { name: "zero_amount", base: EXTRACT_BASE, x: 5, y: 5, amount: 0 },
];

const SOURCE_CASES = [
  {
    name: "two_sources_drain_same_pool",
    base: {
      "4,5": { remaining: 10, capacity: 400 },
      "6,5": { remaining: 10, capacity: 400 },
      "6,4": { remaining: 400, capacity: 400 },
    },
    sources: [
      { x: 5, y: 5, share: 3 },
      { x: 5, y: 5, share: 20 },
      { x: 7, y: 5, share: 4 },
    ],
  },
];

const REGROW_BASE = {
  "5,4": { remaining: 398, capacity: 400 },
  "4,5": { remaining: 390, capacity: 400 },
  "6,5": { remaining: 400, capacity: 400 },
  "4,4": { remaining: 0, capacity: 400 },
};

const REGROW_CASES = [
  { name: "caps_and_skips_full", base: REGROW_BASE, x: 5, y: 5, amount: 5 },
  { name: "amount_beyond_room", base: REGROW_BASE, x: 5, y: 5, amount: 100 },
  { name: "no_adjacent", base: { "4,4": { remaining: 0, capacity: 400 } }, x: 5, y: 5, amount: 3 },
];

const HAS_PROBES = [
  { x: 5, y: 4 },
  { x: 4, y: 5 },
  { x: 4, y: 4 },
  { x: 7, y: 7 },
];

await with_modules(async (load) => {
  const deposits = await load("/src/domain/world/deposits.ts");

  const normalize_cases = NORMALIZE_CASES.map((item) => ({
    name: item.name,
    seeds: item.seeds,
    expected: serialize_deposits(deposits.normalizeDeposits(item.seeds)),
  }));

  const capacities_cases = NORMALIZE_CASES.map((item) => ({
    name: item.name,
    seeds: item.seeds,
    expected: deposits.depositCapacities(item.seeds),
  }));

  const add_cases = ADD_CASES.map((item) => {
    const map = clone_data(item.base);
    deposits.addDepositSeeds(map, item.seeds);
    return {
      name: item.name,
      base: item.base,
      seeds: item.seeds,
      expected: serialize_deposits(map),
    };
  });

  const extract_cases = EXTRACT_CASES.map((item) => {
    const map = clone_data(item.base);
    const taken = deposits.extractAdjacent(map, item.x, item.y, item.amount);
    return {
      name: item.name,
      base: item.base,
      x: item.x,
      y: item.y,
      amount: item.amount,
      expected: { taken, deposits: serialize_deposits(map) },
    };
  });

  const source_cases = SOURCE_CASES.map((item) => {
    const map = clone_data(item.base);
    const taken = deposits.extractFromSources(map, item.sources);
    return {
      name: item.name,
      base: item.base,
      sources: item.sources,
      expected: { taken, deposits: serialize_deposits(map) },
    };
  });

  const regrow_cases = REGROW_CASES.map((item) => {
    const map = clone_data(item.base);
    const grown = deposits.regrowAdjacent(map, item.x, item.y, item.amount);
    return {
      name: item.name,
      base: item.base,
      x: item.x,
      y: item.y,
      amount: item.amount,
      expected: { grown, deposits: serialize_deposits(map) },
    };
  });

  const has_cases = [
    {
      name: "with_stock_and_without",
      base: {
        "5,4": { remaining: 2, capacity: 400 },
        "4,5": { remaining: 0, capacity: 400 },
      },
      probes: HAS_PROBES.map((point) => ({
        x: point.x,
        y: point.y,
        expected: deposits.hasDepositAt(
          {
            "5,4": { remaining: 2, capacity: 400 },
            "4,5": { remaining: 0, capacity: 400 },
          },
          point.x,
          point.y,
        ),
      })),
    },
  ];

  write_oracle("deposits", {
    normalize_cases,
    capacities_cases,
    add_cases,
    extract_cases,
    source_cases,
    regrow_cases,
    has_cases,
  });
});
