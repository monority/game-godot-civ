# Tranche verticale — âge 1 (« Centre → porte »)

Statut : décidé avec le propriétaire le 2026-12-15. On avance ensemble, un lot
à la fois, chaque lot validé par un playtest.

## Décisions prises

1. **Périmètre** : une partie d'âge 1 jouée à la main, du terrain vide au
   Centre jusqu'à la porte de l'âge 2. C'est la tranche de qualité finale :
   pas de nouveau contenu avant qu'elle soit lisible et agréable.
2. **Chantier habité** : on commence par le **visuel** (le chantier apparaît,
   un ouvrier l'anime). La loi actuelle ne bouge pas : portage + construction,
   avancés par une main libre. Le **trajet** de l'ouvrier (marche, temps =
   distance, routes) vient dans un lot séparé, avec mesure des dates.
3. **Validation** : après chaque lot, le propriétaire joue 10 minutes avec
   une question écrite, donne 3 observations, puis on décide ensemble :
   garder, ajuster ou refaire.

## Piliers (déjà écrits, on ne les réécrit pas)

Référence : `00-GAME-DESIGN-CONTRACT.md` §4.

- P1 Lisibilité — le joueur voit l'état et la cause sans deviner.
- P2 Déterminisme — même état, même graine, même résultat.
- P3 Production = consommation + pertes + marge.
- P4 Le joueur décide, l'automatisation propose.
- P5 Petite surface, interaction profonde.

Chaque fiche de lot répond à ces cinq questions avant d'être codée.

## Objectif d'expérience du slice

À la fin de la tranche, un nouveau joueur doit pouvoir dire, sans aide :

> « Je comprends pourquoi ma colonie grandit ou bloque : je vois l'eau, la
> nourriture, le bois, les logements, ce que construit chaque ouvrier, et ce
> qu'il me manque pour passer à l'âge 2. »

## Définition du slice (critères de sortie)

- [ ] Terrain vide → Centre : choisir un emplacement lisible.
- [ ] Chaîne âge 1 : maison, puits, cueillette, camp de chasse, carrière,
      camp de bûcherons, dépôt, routes — chaque effet se voit.
- [x] Inspecteur et survols en français du joueur, tenus dans la fenêtre.
- [x] Troupeau mobile : aire et rayon visibles au survol.
- [x] Chantier visible : le bâtiment posé montre son chantier, un ouvrier
      vient le construire (visuel d'abord, loi inchangée).
- [ ] Nourriture, eau, satisfaction, logement : lecture immédiate de l'état
      et de la cause.
- [ ] Porte de l'âge 2 atteinte par le joueur de référence, dates mesurées.
- [ ] Playtest de 10 minutes réussi : le joueur répond à la question du slice.

## Lots

| Lot | Contenu | Règle | Playtest |
| --- | --- | --- | --- |
| 1 Lisibilité | Inspecteur en français (nom du catalogue, état traduit), survol tenu dans la fenêtre, aire/rayon du troupeau au survol — **livré** | inchangée | « Où est l'aire d'un troupeau, que fait ce bâtiment, que dit ce survol ? » |
| 2 Chantier visible | Chantier + ouvrier animé sur un bâtiment en construction — **livré** (`docs/roadmap/Step191bis-lot2-chantier-visible.md`) | inchangée | « Qu'est-ce qui se construit ici, et qui le construit ? » |
| 3 Trajet de l'ouvrier | Un ouvrier marche jusqu'au chantier ; temps = distance ; dates remesurées | change (à mesurer) | « Pourquoi ce chantier avance lentement ? » |
| suite | Extension de la cueillette aléatoire, montagne (forêt + pierre), etc. | à décider | à décider |

## Protocole de playtest (après chaque lot)

1. Avant : la question écrite du lot (une seule).
2. Le propriétaire joue 10 minutes sur `/?view=full` ou `/`, sans aide.
3. 3 observations écrites : ce qui est clair, ce qui bloque, ce qui manque.
4. Décision à deux : garder / ajuster / refaire. On note la décision dans ce
   document et dans `DESIGN-DECISIONS.md`.
