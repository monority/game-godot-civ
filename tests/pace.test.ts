import { describe, expect, it } from "vitest";
import { BASE_TICK_MS, tickIntervalMs } from "@/app/loop.js";
import { SPEED_SETTINGS } from "@/app/ui/kit.js";
import { SEASONS, SEASON_LENGTH_TICKS } from "@/content/seasons.js";

/**
 * The pace guard (Step167-quater, owner: « les saisons vont beaucoup trop vite,
 * c'est un city builder, c'est censé être lent »).
 *
 * The clock is a law like any other and it drifted silently once: at 2 ticks/s
 * with 15-tick seasons a YEAR went by in 30 seconds, and nobody had written the
 * number down. These assertions exist so the next tuning of the tick, the speeds
 * or the season length has to say, in seconds, what a year costs the player.
 *
 * Step215 (owner, 2026-12-16): « il faut que ce soit très lent » — 1× is now
 * 0,5 tick/s, so a season lasts 60 s and a year 4 minutes.
 */

const YEAR_TICKS = SEASON_LENGTH_TICKS * SEASONS.length;

/** Real seconds a run of ticks takes at an absolute rate. */
function seconds(ticks: number, ticksPerSecond: number): number {
  return (ticks * tickIntervalMs(ticksPerSecond)) / 1000;
}

describe("pace of the game", () => {
  it("a year lasts four minutes at 1× — long enough to plan a winter", () => {
    expect(YEAR_TICKS).toBe(120);
    expect(BASE_TICK_MS).toBe(2000);
    expect(seconds(YEAR_TICKS, 0.5)).toBe(240);
    // one season = 60 s at 1×; the lean one is the beat the player plans for
    expect(seconds(SEASON_LENGTH_TICKS, 0.5)).toBe(60);
    expect(SEASONS.filter((season) => season.lean)).toHaveLength(1);
  });

  it("1× is a real crawl and 8× is exactly four ticks a second", () => {
    const paused = SPEED_SETTINGS.find((setting) => setting.id === "pause");
    const running = SPEED_SETTINGS.filter((setting) => setting.ticksPerSecond > 0);
    expect(paused?.ticksPerSecond).toBe(0);
    expect(running[0]).toMatchObject({ id: "1x", ticksPerSecond: 0.5 });
    expect(running.at(-1)).toMatchObject({ id: "8x", ticksPerSecond: 4 });
    // a year still takes 30 s at the fastest speed: fast-forward, not teleport
    expect(seconds(YEAR_TICKS, 4)).toBe(30);
  });
});
