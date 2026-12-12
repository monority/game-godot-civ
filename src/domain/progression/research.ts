import { RESEARCH_SPEED } from "@/content/research.js";
import { TECH_DEFINITIONS } from "@/content/techs.js";
import type { GameState } from "@/domain/simulation/state.js";

/**
 * La recherche comme projet (2026-12-11) : la loi pure du temps.
 *
 * `advanceResearch` est appelée une fois par tick, APRÈS la satisfaction du
 * tick — c'est la même jauge que la porte lit, donc aucune lecture d'un tick
 * en retard. Le prix a été payé au démarrage (commande), la loi ne fait
 * qu'avancer l'ouvrage et le livrer.
 *
 * Rien ici ne connaît l'UI, la sauvegarde ou les commandes.
 */

/**
 * La vitesse du projet, en ticks de progression par tick de jeu.
 *
 * À 100 % de satisfaction : 1 (la durée du catalogue est la durée réelle).
 * À 50 % : 0,75. Sous 0 % (impossible) : le plancher. La valeur ne peut pas
 * dépasser 1 : une colonie parfaitement heureuse ne cherche pas « plus vite que
 * le temps », elle ne perd rien.
 */
export function researchSpeed(satisfaction: number): number {
  const speed = RESEARCH_SPEED.floor + satisfaction / RESEARCH_SPEED.satisfactionDivisor;
  return Math.max(RESEARCH_SPEED.floor, Math.min(1, speed));
}

/** Les ticks que le catalogue demande pour cette techno (0 si inconnue). */
function researchTicksFor(techId: string): number {
  return TECH_DEFINITIONS[techId]?.researchTicks ?? 0;
}

/**
 * Fait avancer le projet en cours d'un tick. Retourne l'identifiant livré ce
 * tick-là (ou null). Une techno inconnue ou déjà acquise annule le projet au
 * lieu de le laisser tourner à vide : c'est une sauvegarde incohérente, pas une
 * progression.
 */
export function advanceResearch(state: GameState): string | null {
  const project = state.research;
  if (project === null) return null;
  const ticks = researchTicksFor(project.techId);
  if (ticks <= 0 || state.researchedTechs.includes(project.techId)) {
    state.research = null;
    return null;
  }
  project.progress += researchSpeed(state.satisfaction);
  if (project.progress < ticks) return null;
  state.researchedTechs.push(project.techId);
  state.research = null;
  return project.techId;
}
