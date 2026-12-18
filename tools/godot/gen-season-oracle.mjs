#!/usr/bin/env node
/**
 * Oracle de parite TS -> Godot pour `domain/season`.
 * Appelle les lectures du calendrier de l'ancien code sur des ticks couvrant
 * les bordures de saison et deux annees, et ecrit les cas dans
 * godot/tests/fixtures/season_oracle.json.
 *
 * Usage : node tools/godot/gen-season-oracle.mjs
 */
import { normalize, write_oracle, with_modules } from "./oracle.mjs";

const TICKS = [0, 1, 29, 30, 59, 60, 89, 90, 119, 120, 150, 239, 240, 400];

await with_modules(async (load) => {
  const season = await load("/src/domain/season/season.ts");
  const cases = TICKS.map((tick) => ({
    tick,
    expected: normalize({
      current_season: season.currentSeason({ tick }),
      is_lean: season.isLeanSeason(tick),
      ticks_left: season.ticksLeftInSeason(tick),
      ticks_until_lean: season.ticksUntilLeanSeason(tick),
    }),
  }));
  write_oracle("season", { cases });
});
