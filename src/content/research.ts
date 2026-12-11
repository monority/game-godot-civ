/**
 * La recherche comme projet (2026-12-11, décision propriétaire : « elle devrait
 * coûter du temps, et dépendre de la satisfaction »).
 *
 * Une techno ne tombe plus à l'instant où on la paie : elle devient un projet
 * qui progresse de `ticks`, et la colonie n'en mène qu'UN à la fois. Le temps
 * est le vrai coût ; l'argent et le bois restent le prix d'entrée.
 *
 * La satisfaction est un MULTIPLICATEUR borné, jamais une porte : une colonie à
 * 100 % cherche à la vitesse nominale (1 tick de progression par tick), une
 * colonie à 50 % deux fois plus lentement, et le plancher empêche une crise de
 * geler un projet déjà payé. La progression ne recule jamais.
 *
 * Les nombres vivent ici, pas dans la loi : les âges 4-15 rendront la
 * satisfaction plus dure à tenir (besoins empilés, pollution) et c'est CE
 * fichier qu'on réglera alors, sans toucher au code de la simulation.
 */
export const RESEARCH_SPEED = {
  /** Jamais en dessous : une crise ralentit, elle n'annule pas. */
  floor: 0.5,
  /** À 100 % de satisfaction, floor + 100 / 200 = 1 (vitesse nominale). */
  satisfactionDivisor: 200,
} as const;
