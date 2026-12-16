/**
 * Fixed-timestep frame loop (ADR-002): rendering runs independently,
 * simulation advances in fixed ticks. Backlog capped so pause /
 * suspension never fast-forwards on resume.
 */

/** One simulation tick at 1× — 2 000 ms, i.e. 0,5 tick/s (Step167-quater,
 * pacing: NOVA is a slow city builder and a year must not pass in 30 seconds).
 * Halved once already from 2 ticks/s, and again on 2026-12-16 (Step215,
 * owner: « il faut que ce soit très lent ») : a season lasts 60 s and a year
 * 4 minutes at 1×. */
export const BASE_TICK_MS = 2000;

/**
 * Milliseconds between simulation ticks at an ABSOLUTE rate.
 * `SPEED_SETTINGS` carries ticks per second (1 at 1×, 8 at 8×), so the
 * interval is the reciprocal. The old `BASE_TICK_MS / ticksPerSecond`
 * halved the interval again at 1× (250 ms) and ran every speed at twice the
 * labelled pace.
 */
export function tickIntervalMs(ticksPerSecond: number): number {
  return 1000 / ticksPerSecond;
}

export function startFixedTimestepLoop(
  onTick: () => void,
  tickMs: () => number,
  onError?: (error: unknown) => void,
): { stop(): void } {
  let last = performance.now();
  let accumulator = 0;
  let frameHandle = 0;
  let stopped = false;

  function frame(now: number): void {
    if (stopped) return;
    accumulator += now - last;
    last = now;
    accumulator = Math.min(accumulator, 1000);
    const step = tickMs();
    try {
      while (accumulator >= step) {
        onTick();
        accumulator -= step;
      }
    } catch (error) {
      // A throwing tick must never kill the loop silently: stop
      // deliberately (no reschedule below) and report through onError
      // so the app can pause and tell the player what happened.
      stopped = true;
      cancelAnimationFrame(frameHandle);
      onError?.(error);
      return;
    }
    frameHandle = requestAnimationFrame(frame);
  }
  frameHandle = requestAnimationFrame(frame);

  return {
    stop: () => {
      stopped = true;
      cancelAnimationFrame(frameHandle);
    },
  };
}
