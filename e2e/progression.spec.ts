import { expect, test } from "@playwright/test";
import { pause, research, tickOnce } from "./helpers.js";

/**
 * Age progression through the real UI, from the shipped village start.
 *
 * Step167 P4 re-pinned the Age-1 door: it asks for the age's own village —
 * twenty colonists AND a satisfaction band (70 %) held for thirty ticks — and
 * the Age-2 door asks fifty colonists at 85 % held sixty. Both are scenario
 * facts here: the journey's subject is the PANEL and the BUTTON, not the
 * governor. Every gate is read from the injected state by the production
 * predicates, and every transition goes through `advance-age`.
 *
 * The injection needs no tick: a command repaints the cockpit from the live
 * state, so a paused simulation reads what the fixture wrote instead of
 * recomputing it.
 */
test.describe("NOVA progression", () => {
  test("age progression loop: Age 1 → 2 → 3 through the progression panel", async ({ page }) => {
    await page.goto("/");
    await pause(page);

    // 2026-12-15 : depuis le 2026-12-14, la jauge de satisfaction ne vit que
    // derrière un Centre posé (`updateSatisfaction` : sans Centre, elle revient
    // à 0 et le compteur de palier à 0). Le fixture en pose donc un, comme le
    // joueur au premier geste, avant d'écrire ses valeurs.
    await page.locator("button[data-build-type='colonyCenter']").click();
    const canvas = page.locator("#app canvas");
    for (const position of [
      { x: 620, y: 180 },
      { x: 680, y: 220 },
      { x: 560, y: 260 },
      { x: 720, y: 300 },
    ]) {
      await canvas.click({ position });
      if (await page.evaluate(() => "colony-center" in window.__nova!.getState().buildings)) break;
    }
    expect(
      await page.evaluate(() => "colony-center" in window.__nova!.getState().buildings),
      "the Center was not placed on any tried spot",
    ).toBe(true);

    const panel = page.locator("#progression");
    const objective = page.locator("#objective");

    // --- Age 1: the village gate, one milestone still open on a bare board ---
    await page.evaluate(() => {
      const s = window.__nova!.getState();
      s.population = 24; // Step184 : la porte de l'âge 1 demande 24 bouches
      s.resources.food = 200; // … et de quoi les nourrir
      s.satisfaction = 100;
      s.satisfactionPalierTicks = 30;
      s.resources.money = 1500;
      // Step169 : l'âge de pierre paie ses découvertes en bois, et le kit n'en
      // ships plus — le fixture finance donc la recherche qu'il mesure.
      s.resources.wood = 100;
    });
    // Step179 : la recherche a son onglet, et la liste dit ce que la techno
    // apporte. Acheter reste un repaint qui ne tick pas.
    await page.locator("button[data-tab='techs']").click();
    await expect(panel).toContainText("Technologies de cet âge");
    // Step183 (propriétaire : « Crop rotation est pour moi age 2 ») : l'âge 1
    // n'offre plus qu'une découverte, la maçonnerie — la rotation des cultures
    // améliore des fermes qui n'existent qu'à l'âge 2.
    await expect(panel).toContainText("+1 pierre par carrière");
    await expect(panel).not.toContainText("+1 nourriture par ferme");
    await page.locator("button[data-action='research-masonry']").click();
    // 2026-12-11 : la techno part en projet, elle ne tombe plus au clic.
    await expect(panel).toContainText("Recherche en cours");
    expect(await page.evaluate(() => window.__nova!.getState().researchedTechs.length)).toBe(0);
    await research(page, "masonry");
    expect(await page.evaluate(() => window.__nova!.getState().researchedTechs.length)).toBe(1);
    // La recherche a coûté ses ticks : sans nourriture ni eau la jauge a glissé
    // et le compteur de palier est reparti (une barre qui tombe doit regagner
    // la porte). Le fixture remet la barre au plein pour lire la porte, qui est
    // ce que ce test mesure.
    await page.evaluate(() => {
      const s = window.__nova!.getState();
      s.satisfaction = 100;
      s.satisfactionPalierTicks = 30;
      s.resources.food = 600;
      s.resources.water = 600;
    });
    // UN tick, à 1× — jamais `tickOnce`, qui passe par 8× : mesuré le
    // 2026-12-12, le clic de pause y arrive une dizaine de ticks trop tard, la
    // jauge glisse alors de 100 à son palier d'arrivée, change de palier, et
    // REMET À ZÉRO les trente ticks que le fixture vient de poser — la porte
    // restait fermée sur la seule ligne de satisfaction. À 1×, un tick coûte
    // 2 points, le palier ne bouge pas, et le compteur repart de 30 → 31.
    const fresh = await page.evaluate(() => window.__nova!.getState().tick);
    await page.locator("button[data-action='speed-1x']").click();
    await expect
      .poll(async () => page.evaluate(() => window.__nova!.getState().tick))
      .toBeGreaterThan(fresh);
    await pause(page);
    await page.locator("button[data-tab='age']").click();
    await expect(panel).toContainText("✓");

    // back to the age tab: the milestones and the door live there
    await page.locator("button[data-tab='age']").click();
    await expect(panel).toContainText("Âge de la Fondation (âge 1)");
    await expect(panel).toContainText("24 habitants");
    await expect(panel).toContainText("Satisfaction 70 % tenue 30 ticks");
    // Step179 L5: the door counts one technology, and the click above paid it.
    await expect(panel).toContainText("1 technologie");
    // every row reads as met, which is what opens the door — four rows since
    // Step184 (24 mouths, 200 food, the held band, the technology)
    await expect(panel.getByText("✓", { exact: true })).toHaveCount(4);
    // the old four doors are gone: no building count, no granary
    await expect(panel).not.toContainText("24 bâtiments opérationnels");
    await expect(panel).not.toContainText("Nourriture 100");

    // --- advance to Age 2 via the panel button (UI) ---
    // Step158 lot C: the open door carries the age's bilan, and the banner is
    // clamp(220px, …, 340px): the bilan must wrap inside it.
    await expect(objective).toContainText("Porte ouverte — passe à l'âge 2.");
    await expect(objective).toContainText("Bilan de l'âge 1");
    const overflow = await objective.evaluate((el) => el.scrollWidth - el.clientWidth);
    expect(overflow, "the bilan overflows the banner horizontally").toBeLessThanOrEqual(0);
    const advance1 = page.locator("button[data-action='advance-age']");
    await expect(advance1).toBeVisible();
    await advance1.click();

    // The bilan belongs to the age that just ended: the new age's door is shut.
    await expect(objective).not.toContainText("Bilan de l'âge 1");
    expect(await page.evaluate(() => window.__nova!.getState().age)).toBe(2);
    await expect(panel).toContainText("Âge de l'Expansion (âge 2)");
    await expect(panel).not.toContainText("marché opérationnel");
    await expect(panel).toContainText("50 habitants");
    await expect(page.locator("button[data-action='advance-age']")).toHaveCount(0);

    // --- Age 2: the prosperity band, held longer ---
    await page.evaluate(() => {
      const s = window.__nova!.getState();
      s.population = 50;
      s.satisfaction = 100;
      s.satisfactionPalierTicks = 60;
      s.resources.money = 1500;
    });
    await page.locator("button[data-tab='techs']").click();
    // Age 2's own discoveries are offered. Step183 : l'âge 1 n'a plus qu'une
    // techno et la porte l'exige, donc il ne reste À L'ÂGE 2 aucune découverte
    // d'âge précédent à lire — la maçonnerie est dans « Acquises ».
    await expect(panel).toContainText("Acquises (1)");
    await expect(panel).toContainText("Maçonnerie");
    await expect(panel).not.toContainText("Âges précédents");
    await expect(panel).toContainText("Routes commerciales");
    // 2026-12-11 : les prérequis se lisent sous l'effet. Depuis Step183 c'est
    // la maçonnerie qui a été achetée à l'âge 1 : Mines profondes est donc
    // ouverte, et l'Irrigation annonce la rotation des cultures, devenue elle
    // aussi une découverte de l'âge 2.
    await expect(panel).toContainText("Requiert : Rotation des cultures");
    await expect(panel).not.toContainText("Requiert : Maçonnerie");
    await research(page, "cropRotation");
    await research(page, "irrigation");
    // Même cause qu'à l'âge 1 : les ticks de la recherche ont fait glisser la
    // jauge et repartir son compteur ; le fixture les remet, le tick les publie.
    await page.evaluate(() => {
      const s = window.__nova!.getState();
      s.satisfaction = 100;
      s.satisfactionPalierTicks = 60;
      s.resources.food = 600;
      s.resources.water = 600;
    });
    await tickOnce(page);
    await page.locator("button[data-tab='age']").click();
    await expect(panel).toContainText("50 habitants");
    await expect(panel).toContainText("Satisfaction 85 % tenue 60 ticks");
    // Step179 L5: the Age-2 door asks two technologies; the carriage brings the
    // second one (the first was bought in Age 1).
    await expect(panel).toContainText("2 technologies");
    await expect(panel.getByText("✓", { exact: true })).toHaveCount(3);

    // --- advance to Age 3 via the panel button (UI) ---
    const advance2 = page.locator("button[data-action='advance-age']");
    await expect(advance2).toBeVisible();
    await advance2.click();
    expect(await page.evaluate(() => window.__nova!.getState().age)).toBe(3);

    // --- Age 3 renders: name and the phenotype's four rows ---
    await expect(panel).toContainText("Âge de la Prospérité (âge 3)");
    await expect(panel).toContainText("20 couchages");
    await expect(panel).toContainText("30 bâtiments opérationnels");
    await expect(panel).toContainText("Population 20");
    await expect(panel).toContainText("Nourriture 75");
    // the village owns no beds and no thirty buildings: the rows stay open
    await expect(panel).toContainText("0/20");
    await expect(page.locator("button[data-action='advance-age']")).toHaveCount(0);
  });
});
