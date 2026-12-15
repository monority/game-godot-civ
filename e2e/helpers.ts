import { expect, type Page } from "@playwright/test";

/**
 * Test helpers for the NOVA browser surface.
 *
 * `window.__nova` is declared globally by src/app/diagnostics.ts: the specs
 * read the production handle directly instead of a drifting local copy.
 */

/** Wait until the simulation tick reaches at least `tick`. */
export async function waitForTick(page: Page, tick: number): Promise<void> {
  await expect
    .poll(
      async () =>
        page.evaluate(() => window.__nova?.getState().tick),
      { timeout: 30_000, intervals: [250] },
    )
    .toBeGreaterThanOrEqual(tick);
}

export async function pause(page: Page): Promise<void> {
  await page.getByRole("button", { name: "pause", exact: true }).click();
}

/** Laisse passer un tick puis remet la pause : un fixture écrit à la main
 * n'atteint les panneaux qu'au prochain `refreshStats`, que le tick déclenche. */
export async function tickOnce(page: Page): Promise<void> {
  const from = await page.evaluate(() => window.__nova!.getState().tick);
  await page.locator("button[data-action='speed-8x']").click();
  await waitForTick(page, from + 1);
  await pause(page);
}

/**
 * Achète une techno et attend sa LIVRAISON (2026-12-11) : la recherche est un
 * projet de quelques ticks, pas un achat instantané. Le spec remet la
 * simulation en pause après coup, comme il l'avait trouvée.
 */
export async function research(page: Page, techId: string): Promise<void> {
  await page.locator(`button[data-action='research-${techId}']`).click();
  await page.locator("button[data-action='speed-8x']").click();
  await expect
    .poll(
      async () =>
        page.evaluate(
          (id) => window.__nova!.getState().researchedTechs.includes(id),
          techId,
        ),
      { timeout: 30_000 },
    )
    .toBe(true);
  await pause(page);
}

/**
 * Pose le Centre comme le joueur : la carte de la palette, puis un clic sur le
 * canevas. Les positions essayées sont les mêmes que dans les autres voyages
 * (village, onboarding).
 */
export async function placeCenter(page: Page): Promise<void> {
  await page.locator("button[data-build-type='colonyCenter']").click();
  const canvas = page.locator("#app canvas");
  for (const position of [
    { x: 620, y: 180 },
    { x: 680, y: 220 },
    { x: 560, y: 260 },
    { x: 720, y: 300 },
  ]) {
    await canvas.click({ position });
    if (await page.evaluate(() => "colony-center" in window.__nova!.getState().buildings)) return;
  }
  throw new Error("the Center could not be placed on any tried spot");
}

