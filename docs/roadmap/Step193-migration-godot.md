# Step193 — migration de NOVA vers Godot : diagnostic et plan

> **Statut : DIAGNOSTIC + PLAN PROPOSÉ (2026-12-16). Aucun code de jeu migré.**
> Demande du propriétaire, citée : « J'ai installé godot dans le container. il
> faudrait lancer la migration. D'abord diagnostic puis plan ».

## 1. Diagnostic de l'environnement Godot

| Point | Mesure |
|---|---|
| Version | Godot 4.8 stable officielle (`/usr/local/bin/godot` → `/opt/godot/godot`) |
| Langage | **GDScript seul** : pas de build .NET, pas de `dotnet` dans l'image. C# exigerait Godot .NET + SDK .NET. |
| Modèles d'export | Installés dans `~/.local/share/godot/export_templates/4.8.stable` : Linux, Windows, macOS |
| Rendu dans le container | Vulkan absent ; **OpenGL 3 (Compatibility) fonctionne** sous Xvfb + llvmpipe (logiciel) |
| Capture d'écran | Possible : scène Godot lancée sous `Xvfb :99`, `--rendering-driver opengl3`, image sauvée par `get_viewport().get_texture().get_image().save_png(...)` |
| Tests sans écran | Possibles : `godot --headless --script res://tests/run.gd` (vérifié) |
| Audio | Pas de carte son : pilote factice, sans effet sur le jeu |

Conséquence : on peut coder, tester et **voir** le jeu dans ce container avec
OpenGL 3. Forward+ (Vulkan) ne peut pas être vérifié ici. Je propose le rendu
**Compatibility** pour viser tous les PC et rester vérifiable dans le container.

## 2. Diagnostic du code actuel

| Partie | Fichiers | Lignes | Rôle |
|---|---:|---:|---|
| `src/domain` | 49 | 7 129 | Règles pures, déterministes, sans DOM ni Three.js |
| `src/application` | 25 | 3 042 | Requêtes, statistiques, alertes, sauvegarde JSON v29 |
| `src/content` | 17 | 1 669 | Catalogues de données (bâtiments, ressources, progression) |
| `src/app` | 79 | 6 698 | Interface DOM, entrées souris/clavier, infobulles, inspecteur, session |
| `src/styles` | 1 | 1 464 | Feuille CSS de toute l'interface |
| `src/renderer` | 20 | 1 879 | Scène 3D Three.js : terrain, grille, bâtiments, routes, dépôts, gibier, survol, chantier/ouvrier, caméra, lumière |
| **Total `src`** | **190** | **~20 400** | |
| `tests` | 70 | 16 799 | 510 tests passés, 10 sautés (Vitest) |
| `tools` | ~20 | 340 Ko | Joueur de référence, bancs, scénarios, sondes |

Faits marquants :

- **Aucun modèle ni texture externe** : tout le décor est fait de formes
  simples en code. Le rendu Godot peut être refait avec des maillages
  procéduraux, sans fournir d'assets.
- **Le cœur est déjà isolé** (ADR-001) : `domain` ne dépend ni du navigateur ni
  de Three.js. C'est la partie la plus facile à porter, mais aussi la plus
  grosse avec ses tests.
- **La sauvegarde est un JSON versionné** (version 29, migrations en place),
  stocké aujourd'hui dans `localStorage`. Godot écrira dans `user://`.
- **Le déterminisme est la promesse du jeu** : tick fixe, tirage pur sur
  (graine, tick), dates de référence mesurées (âge 1 t38, âge 2 porte t128,
  âge 3 t132 sur `after-door --houses 32`). Un portage fidèle doit retrouver
  ces chiffres ; c'est le meilleur test de non-régression.
- **L'interface et les tests sont écrits pour le web** : DOM/CSS et
  Vitest/Playwright ne se transposent pas directement. Il faut les réécrire.
- La branche `features/app-bureau` (coque Electron, commit `8643bd1`) est
  **mise de côté** : elle n'est pas fusionnée dans cette branche.

## 3. Les deux stratégies possibles

### A. Portage complet en GDScript dans Godot (recommandé)

Le jeu devient un projet Godot unique : règles, interface et 3D en GDScript.
L'ancienne version TypeScript reste dans le dépôt comme **référence** tant que
le portage n'a pas prouvé sa parité, puis elle est retirée.

- Pour : un seul moteur, un seul langage, un vrai exécutable Godot, pas de
  dépendance à Node.
- Contre : réécrire ~20 400 lignes + 16 800 lignes de tests. C'est le gros du
  travail ; ce n'est pas une simple enveloppe.

### B. Godot devant, simulation TypeScript derrière (déconseillé)

Godot affiche et gère l'interface ; la simulation reste le code TypeScript
actuel, lancé comme processus Node et joint par messages.

- Pour : garde les règles et les tests tels quels ; le portage se limite au
  rendu (1 879 lignes) et à l'interface (6 698 lignes).
- Contre : le jeu final embarque Node et deux processus ; messages à chaque
  tick ; deux langages à maintenir pour toujours. Ce n'est pas un jeu Godot.

**Recommandation : stratégie A.** Le jeu est petit en surface (formes
simples, peu de systèmes) et le déterminisme fournit un oracle précis. La
stratégie B économise du temps court terme mais garde une architecture tordue.

## 4. Plan proposé (stratégie A)

Projet Godot dans un dossier `godot/` à la racine, à côté du code actuel
pendant la migration. Chaque phase se termine par une porte de sortie vérifiée.

### Phase 0 — Socle Godot (1 petit lot)

- `godot/project.godot` : nom NOVA, rendu Compatibility, fenêtre 1280×800.
- Dossiers `content/`, `domain/`, `application/`, `render/`, `ui/`, `tests/`.
- Lanceur de tests GDScript simple, sans addon : `godot --headless --script
  res://tests/run.gd`, code de sortie non nul en cas d'échec.
- Script de capture sous Xvfb + OpenGL 3 pour vérifier à l'écran.
- **Porte** : une scène vide s'ouvre, un test passe, une capture montre une
  forme 3D simple.

### Phase 1 — Règles et contenu en GDScript (le gros morceau)

- Ordre de portage : `content` → `shared/rules` → stockage/économie/production
  → métiers/logistique → population/environnement/saison → bâtiment/monde →
  progression/événements → `simulation` (tick, commandes, état).
- Portage fidèle du tirage déterministe (hash 32 bits, `Math.imul` à reproduire
  avec des entiers 32 bits explicites en GDScript).
- Portage des tests au fil de l'eau, plus un **oracle de parité** : les mêmes
  scénarios tournent dans l'ancien TypeScript et dans Godot, et on compare les
  dates et une empreinte d'état à des ticks choisis.
- **Porte** : `ai-age1` donne t38, `after-door --houses 32` donne âge 1 t38,
  âge 2 porte t128, âge 3 t132 ; les scénarios 9/9 gardent leurs dates.

### Phase 2 — Application et sauvegarde

- Requêtes, statistiques, alertes, préférences.
- Sauvegarde JSON version 29 : même schéma, migrations reprises, fichier dans
  `user://`. Charge-t-on une sauvegarde produite par l'ancienne version ?
  C'est le test le plus net que les règles sont identiques.
- **Porte** : charger une sauvegarde v29 existante, sauvegarder, recharger et
  continuer donnent les mêmes résultats.

### Phase 3 — Monde 3D et interactions

- Terrain, grille, dépôts, routes, bâtiments, chantier + ouvrier animé,
  troupeaux, survol, caméra orbitale, lumière et brouillard, signature de
  scène (ne reconstruire que ce qui change), ramassage de la souris par
  raycast.
- **Porte** : captures comparées à l'ancien rendu pour terrain vide, Centre,
  maison, chantier, âge 2/3 ; survol, sélection et pose au sol fonctionnent.

### Phase 4 — Interface et jouabilité

- Panneaux, inspecteur, infobulles, objectifs, contrôles, raccourcis clavier,
  textes français : tout en nœuds `Control` + thème Godot.
- **Porte** : la tranche verticale âge 1 « Centre → porte » jouée par le
  propriétaire dans Godot (playtest de 10 minutes).

### Phase 5 — Outils, export et nettoyage

- Joueur de référence, bancs et scénarios portés en GDScript (ou lancés par
  Godot sans écran).
- Export Linux / Windows / macOS avec les modèles installés ; test d'un
  exécutable exporté.
- Décision sur l'ancienne version web (archivée ou supprimée), mise à jour
  README, STATE, ADR.

## 5. Risques et parades

| Risque | Parade |
|---|---|
| Le portage change une règle sans le voir | Oracle de parité TS/Godot + dates de référence + reprise des tests |
| Le déterminisme diffère (flottants, entiers) | Réécrire le tirage en opérations 32 bits explicites, comparer les empreintes d'état |
| Le rendu Godot ne ressemble plus à l'ancien | Captures côte à côte à chaque scène, avant d'ajouter l'interface |
| Les tests web ne suivent pas | Runner GDScript sans dépendance ; compter les tests portés à chaque lot |
| Le projet devient double pour toujours | Portes de sortie par phase ; retrait du TypeScript décidé en phase 5 |
| Vulkan indisponible ici | Rendu Compatibility (OpenGL 3), vérifiable sous Xvfb |

## 6. Décisions demandées au propriétaire

1. **Stratégie** : portage complet en GDScript (A, recommandé) ou Godot devant
   + TypeScript derrière (B) ?
2. **Langage** : GDScript seul (seul installé), ou installer Godot .NET + SDK
   .NET pour du C# ?
3. **Rendu** : Compatibility (OpenGL 3, vérifiable ici, marche partout) ou
   Forward+ (Vulkan, plus beau, non vérifiable dans le container) ?
4. **Rythme** : commencer par la phase 0 seule, ou enchaîner phase 0 + début de
   la phase 1 ?

Réponse attendue : un choix par point, puis je crée la fiche du premier lot et
je code.

## 7. Décisions retenues (2026-12-16)

1. **Stratégie A** : portage complet en GDScript dans `godot/`, l'ancien
   TypeScript reste la référence de parité jusqu'en phase 5.
2. **GDScript seul** : le container n'a ni Godot .NET ni SDK .NET.
3. **Rendu Compatibility (OpenGL 3)** : pas de pilote Vulkan dans le container.
4. **Rythme** : phase 0 d'abord, puis phase 1.

Essai préalable validé par le propriétaire le 2026-12-16 : le projet Godot
minimal `godot/` s'exporte en `.exe` Windows (`nova.exe`) et « un cube qui
tourne » s'affiche à l'ouverture sur Windows (`features/godot-projet-essai`,
commit `4b80004`). La phase 0 est la fiche
`docs/roadmap/Step194-godot-phase-0.md`.
