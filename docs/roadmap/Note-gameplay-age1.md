# Note de gameplay — l'âge 1 (15 décembre 2026)

> **Rôle.** Photographie de l'âge 1 tel qu'il est livré après Step191 (gibier
> mobile, gouverneur chasseur), avec les chiffres lus dans le code et les
> mesures du joueur de référence. Ce n'est pas une règle : c'est une base pour
> les arbitrages qui suivent.

## 1. Le départ

- Carte vide **24 × 24**, **5 colons**, **0 nourriture**, **0 eau**, **30 bois**
  en stock dans un dépôt de départ collé au Centre. Le premier geste est de
  poser le **Centre de colonie** (gratuit).
- Ressources déjà sur la carte (rien n'apparaît à la pose du Centre) :
  - **16 terrains de cueillette** de 2 000 (repoussent toujours : +1 par cellule
    tous les 2 ticks, tous les 4 ticks en hiver) ;
  - **6 troupeaux de gibier** de 800 (repoussent seulement s'il en reste au
    moins 25 %, soit 200 ; sinon le troupeau est vidé et ne revient pas) ;
  - **8 piles de bois** de 400 (la forêt repousse via les parcs, âge 2+) ;
  - **6 gisements de pierre** de 300 (ne repoussent jamais) ;
  - pas de monnaie avant l'âge 2 : tout l'âge 1 se paie en bois ou en pierre.

## 2. La boucle de l'âge 1

- **Le Centre** : gratuit, donne **1 nourriture/tick** et aucune main.
- **Les maisons** : 3 bois, **4 lits** à l'âge 1 (5 à l'âge 2, 6 à l'âge 3),
  aucune main. Sans lit libre, personne n'arrive.
- **L'admission** : au plus **1 colon/tick**, s'il y a un lit libre, une
  satisfaction au-dessus de 50 % et un air respirable.
- **L'eau** : puits à **5 bois**, 0 pierre à l'âge 1 (1 pierre à partir de
  l'âge 2), **10 eau/tick** pour 1 main. L'eau est exemptée de logistique.
- **La nourriture**, deux sols et deux postes, portée 2 cases, partage par
  poids (1 à côté, 0,75 à 2 cases) :
  - **Hutte de cueillette** : 2 bois, **8 nourriture/tick**, 1 main, seulement
    la cueillette ;
  - **Camp de chasseurs** : 2 bois + 1 pierre, **12 nourriture/tick**, 1 main,
    seulement le gibier.
- **La chaîne du bois** : **carrière** (8 bois, 2 pierre/tick, 1 main) →
  **camp de bûcherons** (2 pierre, 2 bois/tick, 1 main). Le **dépôt** coûte
  5 bois et ajoute **+150** au plafond de matériaux (base 150).
- **La technologie** : une seule à l'âge 1, **Maçonnerie** (10 bois, 2 ticks
  de recherche) : la carrière passe de 2 à 3 pierre/tick.
- **Les routes** : gratuites à l'âge 1.
- **Les chantiers** : portage puis construction (2 ticks), avancés par un
  **manœuvre** — les mains libres forment ce pool, 4 au plus, un par chantier.
  Sans main libre, un chantier attend.
- **Interdits à l'âge 1** : ferme, parc, atelier, entrepôt, grand dépôt
  (tous âge 2+).

## 3. Les besoins et la jauge

- Un colon mange **1 nourriture** et boit **1 eau** par tick. Grenier et
  citerne plafonnent à 600.
- À l'âge 1, trois besoins pèsent dans la jauge : **mangé (4 parts)**, **bu
  (2 parts)**, **logé (1 part)**. La cible est leur moyenne pondérée : la faim
  coûte plus que tous les autres besoins réunis.
- Pas de mort instantanée : sous **50 %**, le village est `precaire` ; après
  **90 ticks** dans cette bande, un colon part. Le reste du temps, la jauge
  glisse de 1/tick vers le haut (2/tick vers le bas).
- **Saisons** : 4 saisons de 30 ticks (un an = 120 ticks). En hiver : repousse
  divisée par deux (tous les 4 ticks), chauffage de **0,25 bois par lit et par
  tick** (le feu n'existe qu'en hiver), conservation plus dure.
- **La porte de l'âge 1** : **24 habitants**, **200 nourriture** en stock,
  **satisfaction 70 % tenue 30 ticks**, **1 technologie**.

## 4. Le gibier mobile et la chasse (Step191)

- Un troupeau a une **aire** (`home`). Toutes les **10 ticks**, il a une
  **chance sur deux** de faire un pas orthogonal vers une case libre, sans
  sortir d'un **rayon de 2 cases** autour de son aire. Tirage déterministe
  (graine, aire, tick) ; aucun `Math.random`.
- Un camp de chasseurs posé **à côté de l'aire** (pas de la case du moment)
  perd le troupeau quand il va au bout de son aire : mesuré sur la carte
  livrée, 10 à 120 ticks hors de portée sur 300 selon l'aire. Le troupeau
  revient ; le camp attend.
- Un troupeau de 800 à 12/tick : environ 60 à 85 ticks de chasse utile si on
  laisse les 200 qui permettent la reproduction. Les 6 troupeaux valent
  **4 800** nourriture au total : un coup de collier, pas un régime.
- **Joueur de référence du village** : à l'âge 1, il pose un camp par aire
  vivante tant qu'il manque un poste de nourriture (sinon une hutte), déplace
  un camp dont l'aire est vidée vers une aire vivante sans camp, et l'éteint
  s'il n'y a plus de gibier. Le plateau D2 ne chasse pas.

## 5. Ce que la chasse change (mesures)

| Ligne | Sans chasse (15/12, avant Step191) | Avec chasse (livré) |
|---|---|---|
| Contrat de session (village, 32 lits) | porte t120, 60 colons | **porte t38**, 32 colons, 2 camps staffés |
| `ai-age1` (24 lits) | porte t47 | **porte t38** |
| `after-door --houses 32` | âge 1 t120, âge 2 t126, âge 3 t214, 192 bouches, 102 bâts | **âge 1 t38, âge 2 t128, âge 3 t132**, 192 bouches, 105 bâts, satisfaction min 84 %/92 %, aucune perte |
| `ai-bilan` (600 ticks) | portes âge 1 t66/t74 | portes âge 1 t30–t40, 288/288 à t600, aucune perte |

La chasse divise le temps de l'âge 1 par environ 3 : une saison (30 ticks) et
demie au lieu d'un an. Elle ne casse ni l'eau, ni la satisfaction, ni les
lignes de fin de partie.

## 6. Points d'attention et questions pour le propriétaire

1. **Durée de l'âge 1** : t38 sur 120 ticks, contre t120 sans chasse. Le
   propriétaire avait demandé un « âge 1 super solide » (Step167). Si l'âge 1
   doit rester une saison de jeu, les leviers sont les constantes du gibier
   (stock 800, rendement 12, seuil 25 %, rayon 2, pas toutes les 10 ticks à
   50 %), le prix du camp ou la porte (24 habitants / 200 nourriture).
2. **Gibier = stock fini** : 6 × 800 = 4 800, sans élevage ni ferme avant
   l'âge 2. La chasse accélère le début d'âge 1, puis la cueillette (16 × 2 000
   qui repousse) prend le relais. L'élevage et la ferme restent le palier
   suivant pour la nourriture à grande échelle.
3. **Camp fixe** : le camp attend un troupeau qui sort de sa portée (3 à 40 %
   du temps) ; il n'est déplacé que quand son aire est vidée. Faut-il un camp
   qui suit, un rayon plus grand, ou un bâtiment « à portée de l'aire » ?
4. **Portée invisible** : le survol dit « repousse / ne repousse plus /
   disparu », mais l'aire et le rayon du troupeau ne sont pas dessinés sur la
   carte. Piste d'interface avant de toucher aux règles.
5. **Autres plateaux** : le joueur de référence ne chasse qu'au village, à
   l'âge 1. Le plateau D2 garde ses pins ; faut-il y chasser aussi ?
6. **Affichage préexistant** (hors gibier, relevé à l'inspection visuelle) :
   l'inspecteur d'un bâtiment montre ses mots techniques (`building-1 —
   huntingCamp · underConstruction`), et un survol long près du bord droit
   dépasse la fenêtre à 1280 px.
7. **Lots suivants du monde non cellulaire** : cueillette qui s'étend avec une
   chance dans une fourchette, montagne (bois + pierre sur la même aire),
   entité de monde générale.

## 7. Où lire la loi

| Sujet | Fichier |
|---|---|
| Bâtiments, coûts, rendements | `src/content/buildings.ts`, `src/content/depots.ts`, `src/content/prices.ts` |
| Cueillette, gibier, mobilité | `src/content/gathering.ts`, `src/domain/production/gathering.ts`, `src/domain/world/herds.ts` |
| Population, besoins, jauge | `src/domain/population/population.ts`, `needs.ts`, `satisfaction.ts` |
| Porte de l'âge 1 | `src/content/progression.ts` (`AGE_MILESTONES[1]`) |
| Saisons, hiver | `src/content/seasons.ts` |
| Carte livrée | `src/content/world.ts` (`SHIPPED_WORLD_CONFIG`) |
| Joueur de référence | `tests/selfplay.governor.ts`, `selfplay.growth.ts`, `selfplay.stoneage.ts`, `selfplay.hunting.ts` |
| Fiches liées | `docs/roadmap/Step190-gibier-reproduction.md`, `Step191-monde-non-cellulaire.md` |
