#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/water`.
 * Appelle la loi de l'eau de l'ancien code sur deux jeux de regles (standard
 * et a plafond 40) et ecrit les cas dans godot/tests/fixtures/water_oracle.json.
 *
 * Usage : node tools/godot/gen-water-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

await with_modules(async (load) => {
  const water = await load("/src/domain/water/water.ts");
  const difficulties = await load("/src/content/difficulties.ts");

  const standard = difficulties.resolveRules("standard").water;
  const shortFuse = { ...standard, pressureMax: 40, crisisMaxTicks: 2 };
  const sets = { standard, short_fuse: shortFuse };
  const rulesOf = (name) => sets[name ?? "standard"];

  const served_cases = [
    { stock: 0, production: 10, population: 4 },
    { stock: 3, production: 2, population: 10 },
    { stock: 0, production: 10, population: 0 },
    { stock: 12, production: 0, population: 5 },
  ].map((item) => ({
    ...item,
    expected: water.waterServed(item.stock, item.production, item.population),
  }));

  const balance_cases = [
    { production: 10, population: 4 },
    { production: 0, population: 10 },
    { production: 3, population: 7 },
  ].map((item) => ({
    ...item,
    expected: water.waterBalancePerTick(item.production, item.population),
  }));

  const coverage_cases = [
    { served: 0, need: 0 },
    { served: 4, need: 4 },
    { served: 3, need: 4 },
    { served: 0, need: 5 },
  ].map((item) => ({
    ...item,
    expected: water.waterCoverage(item.served, item.need),
  }));

  const shortage_cases = [
    { served: 0, need: 0 },
    { served: 4, need: 4 },
    { served: 3, need: 4 },
    { served: 2, need: 4 },
    { served: 0, need: 3 },
  ].map((item) => ({
    ...item,
    expected: {
      severe: water.isSevereShortage(item.served, item.need),
      state: water.waterState(item.served, item.need),
    },
  }));

  const pressure_gain_cases = [
    { served: 0, need: 10, rules: "standard" },
    { served: 4, need: 10, rules: "standard" },
    { served: 7, need: 10, rules: "standard" },
    { served: 10, need: 10, rules: "standard" },
    { served: 0, need: 4, rules: "short_fuse" },
  ].map((item) => ({
    ...item,
    expected: water.waterPressureGain(item.served, item.need, rulesOf(item.rules)),
  }));

  const update_cases = [
    { current: 10, served: 10, need: 10, rules: "standard" },
    { current: 0, served: 10, need: 10, rules: "standard" },
    { current: 50, served: 8, need: 10, rules: "standard" },
    { current: 99, served: 0, need: 10, rules: "standard" },
    { current: 100, served: 0, need: 10, rules: "standard" },
    { current: 39, served: 0, need: 4, rules: "short_fuse" },
    { current: 50, served: 0, need: 4, rules: "short_fuse" },
  ].map((item) => ({
    ...item,
    expected: water.updateWaterPressure(
      item.current,
      item.served,
      item.need,
      rulesOf(item.rules),
    ),
  }));

  const grave_cases = [
    { pressure: 0, rules: "standard" },
    { pressure: 74, rules: "standard" },
    { pressure: 75, rules: "standard" },
    { pressure: 100, rules: "standard" },
    { pressure: 29, rules: "short_fuse" },
    { pressure: 30, rules: "short_fuse" },
  ].map((item) => ({
    ...item,
    expected: water.isGravePressure(item.pressure, rulesOf(item.rules)),
  }));

  const emergency_cases = [
    { pressure: 0, unserved: 10, rules: "standard" },
    { pressure: 74, unserved: 4, rules: "standard" },
    { pressure: 75, unserved: 4, rules: "standard" },
    { pressure: 100, unserved: 0, rules: "standard" },
    { pressure: 30, unserved: 3, rules: "short_fuse" },
    { pressure: 30, unserved: -2, rules: "short_fuse" },
  ].map((item) => ({
    ...item,
    expected: water.waterEmergencyCost(item.pressure, item.unserved, rulesOf(item.rules)),
  }));

  const level_cases = [
    { pressure: 0, rules: "standard" },
    { pressure: 24, rules: "standard" },
    { pressure: 25, rules: "standard" },
    { pressure: 49, rules: "standard" },
    { pressure: 50, rules: "standard" },
    { pressure: 74, rules: "standard" },
    { pressure: 75, rules: "standard" },
    { pressure: 99, rules: "standard" },
    { pressure: 100, rules: "standard" },
    { pressure: 10, rules: "short_fuse" },
    { pressure: 20, rules: "short_fuse" },
    { pressure: 30, rules: "short_fuse" },
    { pressure: 40, rules: "short_fuse" },
  ].map((item) => ({
    ...item,
    expected: water.waterPressureLevel(item.pressure, rulesOf(item.rules)),
  }));

  const crisis_cases = [
    { crisis_ticks: 0, pressure: 99, rules: "standard" },
    { crisis_ticks: 0, pressure: 100, rules: "standard" },
    { crisis_ticks: 9, pressure: 100, rules: "standard" },
    { crisis_ticks: 10, pressure: 100, rules: "standard" },
    { crisis_ticks: 1, pressure: 40, rules: "short_fuse" },
    { crisis_ticks: 2, pressure: 40, rules: "short_fuse" },
  ].map((item) => {
    const state = {
      waterCrisisTicks: item.crisis_ticks,
      waterPressure: item.pressure,
      rules: { water: rulesOf(item.rules) },
    };
    water.advanceWaterCrisis(state);
    return { ...item, expected: state.waterCrisisTicks };
  });

  write_oracle("water", {
    rules: { standard: normalize(standard), short_fuse: normalize(shortFuse) },
    served_cases,
    balance_cases,
    coverage_cases,
    shortage_cases,
    pressure_gain_cases,
    update_cases,
    grave_cases,
    emergency_cases,
    level_cases,
    crisis_cases,
  });
});
