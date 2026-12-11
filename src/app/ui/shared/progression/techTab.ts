import { resourceIcon } from "../icons.js";
import { sectionHeader, textButton } from "../../kit.js";
import {
  TECH_TAB,
  acquiredGroupLabel,
  pastGroupLabel,
  techBusyTitle,
  techEffectLine,
  techProgressLine,
  techRequiresLine,
  techUnlockLine,
} from "../../copy/techs.js";
import type { ResearchView, TechView } from "./types.js";

/**
 * L'onglet Technologies (Step179) : les technos DE L'ÂGE COURANT d'abord, avec
 * leur effet en une ligne et leur prix ; les âges passés et les technos déjà
 * acquises sont repliés dessous.
 *
 * Pourquoi l'âge courant seul : à l'âge 3, la liste affichait les huit
 * technos non achetées depuis l'âge 1, dont deux à 10 bois à côté de deux à
 * 1 200 $. Ce ne sont pas les mêmes décisions et ce n'était pas la même
 * échelle ; la liste de l'âge redevient une liste courte (2 à 4 lignes).
 */

export interface TechTab {
  element: HTMLDivElement;
  /** Le stock a changé : repeint les prix sans reconstruire la liste. */
  setAffordable(techs: TechView[]): void;
  /** Le projet a avancé : met à jour sa ligne et l'infobulle des autres. */
  setResearch(research: ResearchView | null): void;
}

interface TechRow {
  button: HTMLButtonElement;
  /** La ligne de progression, seulement sur la techno en cours. */
  progress: HTMLDivElement | null;
}

/** L'infobulle d'une ligne : projet en cours, projet en attente, ou prix. */
function researchTitle(tech: TechView, research: ResearchView | null): string {
  if (research !== null && research.techId === tech.id) {
    return techProgressLine(research.progress, research.ticks);
  }
  if (research !== null) return techBusyTitle();
  if (tech.requires === null) return TECH_TAB.affordable;
  return [TECH_TAB.affordable, techRequiresLine(tech.requires)].join(" · ");
}

/** Une recherche se lit comme un prix : nom à gauche, icône et nombre à droite. */
function createResearchRow(
  tech: TechView,
  research: ResearchView | null,
  onClick: () => void,
): { element: HTMLDivElement; row: TechRow } {
  const element = document.createElement("div");
  element.className = "nova-tech";

  const button = textButton("", `research-${tech.id}`, onClick);
  button.classList.add("nova-research");
  const name = document.createElement("span");
  name.className = "nova-research-name";
  name.textContent = tech.displayName;
  const cost = document.createElement("span");
  cost.className = "nova-costs";
  if (tech.woodCost > 0) {
    const amount = document.createElement("span");
    amount.textContent = String(tech.woodCost);
    cost.append(resourceIcon("wood"), amount);
  } else {
    cost.textContent = `${String(tech.cost)}$`;
  }
  button.replaceChildren(name, cost);
  button.title = researchTitle(tech, research);
  if (research !== null && research.techId === tech.id) {
    button.dataset.researching = "true";
  }

  const effect = document.createElement("div");
  effect.className = "nova-tech-effect";
  // L'effet chiffré, puis ce que la techno ouvre : les deux promesses sur une
  // ligne, séparées par un point médian (le panneau n'a pas la hauteur d'un
  // paragraphe).
  effect.textContent = [techEffectLine(tech.effect), techUnlockLine(tech.unlocks)]
    .filter((part): part is string => part !== null)
    .join(" · ");

  element.append(button, effect);
  // Le projet en cours (2026-12-11) remplace la ligne de prérequis : il est
  // déjà payé, il ne manque plus que le temps.
  let progress: HTMLDivElement | null = null;
  if (research !== null && research.techId === tech.id) {
    progress = document.createElement("div");
    progress.className = "nova-tech-progress";
    progress.textContent = techProgressLine(research.progress, research.ticks);
    element.appendChild(progress);
  } else if (tech.requires !== null) {
    // La techno préalable manquante, sous l'effet : c'est une promesse qui
    // n'est pas encore à portée, pas une ligne de prix.
    const requires = document.createElement("div");
    requires.className = "nova-tech-requires";
    requires.textContent = techRequiresLine(tech.requires);
    element.appendChild(requires);
  }
  return { element, row: { button, progress } };
}

/** Un groupe replié : rien ne coûte de hauteur tant qu'on ne l'ouvre pas. */
function collapsible(summaryText: string): { element: HTMLDetailsElement; body: HTMLDivElement } {
  const details = document.createElement("details");
  details.className = "nova-details";
  const summary = document.createElement("summary");
  summary.textContent = summaryText;
  const body = document.createElement("div");
  body.className = "nova-details-body";
  details.append(summary, body);
  return { element: details, body };
}

/**
 * La progression change à chaque tick : on réécrit le texte, pas le DOM.
 * Module-level pour que `createTechTab` reste sous 60 lignes.
 */
function paintResearch(rows: Map<string, TechRow>, project: ResearchView | null): void {
  for (const [id, row] of rows) {
    if (project !== null && project.techId === id) {
      row.button.dataset.researching = "true";
      row.button.title = techProgressLine(project.progress, project.ticks);
      if (row.progress !== null) {
        row.progress.textContent = techProgressLine(project.progress, project.ticks);
      }
    } else {
      delete row.button.dataset.researching;
      if (project !== null) row.button.title = techBusyTitle();
    }
  }
}

function acquiredGroup(names: string[]): HTMLDetailsElement {
  const group = collapsible(acquiredGroupLabel(names.length));
  group.body.textContent = names.join(" · ");
  return group.element;
}

export function createTechTab(
  techsNow: TechView[],
  techsPast: TechView[],
  researched: string[],
  research: ResearchView | null,
  onResearchTech: (techId: string) => void,
): TechTab {
  const element = document.createElement("div");
  element.className = "nova-tabpanel-body";
  element.dataset.panel = "techs";

  element.appendChild(sectionHeader(TECH_TAB.title, true));

  const rows = new Map<string, TechRow>();
  if (techsNow.length === 0) {
    const empty = document.createElement("div");
    empty.className = "nova-sub";
    empty.textContent = TECH_TAB.empty;
    element.appendChild(empty);
  }
  for (const tech of techsNow) {
    const { element: rowElement, row } = createResearchRow(tech, research, () =>
      onResearchTech(tech.id),
    );
    rows.set(tech.id, row);
    element.appendChild(rowElement);
  }

  if (techsPast.length > 0) {
    const past = collapsible(pastGroupLabel(techsPast.length));
    for (const tech of techsPast) {
      const { element: rowElement, row } = createResearchRow(tech, research, () =>
        onResearchTech(tech.id),
      );
      rows.set(tech.id, row);
      past.body.appendChild(rowElement);
    }
    element.appendChild(past.element);
  }

  if (researched.length > 0) element.appendChild(acquiredGroup(researched));

  function setAffordable(techs: TechView[]): void {
    for (const tech of techs) {
      const row = rows.get(tech.id);
      if (!row) continue;
      row.button.dataset.affordable = tech.affordable ? "true" : "false";
    }
  }
  setAffordable([...techsNow, ...techsPast]);

  return {
    element,
    setAffordable,
    setResearch: (project) => paintResearch(rows, project),
  };
}
