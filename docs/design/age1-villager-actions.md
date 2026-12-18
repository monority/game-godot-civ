# NOVA — Actions des habitants à l'âge 1

> Document de conception (17 décembre 2026). Il liste toutes les actions
> qu'un habitant peut faire ou fera à l'âge 1, avec leur cible, leurs étapes
> et leur état d'avancement dans le projet Godot. Ce n'est pas une règle
> verrouillée : les chiffres se règlent avec le propriétaire.

## 1. Ce qu'est une action

Une action est une chose simple qu'un habitant fait à un tick. Elle a :

- un **nom** lisible ;
- un **acteur** (ouvrier, porteur, bûcheron, cueilleur, etc.) ;
- un **déclencheur** (besoin de la colonie, bâtiment doté, saison) ;
- une **cible** (case, bâtiment, gisement) ;
- des **étapes** (partir, faire, rentrer) ;
- une **charge** éventuelle (unités portées) ;
- une **fin** (charge pleine, stock vide, poste arrêté, gisement épuisé).

## 2. Liste des actions à l'âge 1

| # | Action | Acteur | Déclencheur | Cible | État |
|---|---|---|---|---|---|
| 1 | **Se reposer / flâner** | Habitant sans poste | Aucun poste libre | Maison, Centre ou feu de camp | Fait (rendu) |
| 2 | **Se déplacer** | Tous | Changement de lieu | Case libre, porte de bâtiment | Fait (rendu) |
| 3 | **Porter les matériaux** | Manœuvre libre | Chantier créé ou prioritaire | Chantier | Fait (prise au Centre, trajet, livraison + rendu) |
| 4 | **Construire** | Manœuvre libre | Matériaux arrivés | Chantier | Fait (murs qui montent) |
| 5 | **Cueillir** | Cueilleur de hutte | Hutte opérationnelle et dotée | Terre de cueillette à portée 2 | Fait (cycle économique + rendu) |
| 6 | **Chasser** | Chasseur | Camp de chasse opérationnel et doté | Troupeau de gibier à portée 2 | Fait (cycle économique + rendu) |
| 7 | **Couper du bois** | Bûcheron | Camp de bûcherons opérationnel et doté | Case de bois voisine | Fait (cycle économique + rendu) |
| 8 | **Extraire la pierre** | Carrier | Carrière opérationnelle et dotée | Case de pierre voisine | Fait (cycle économique + rendu) |
| 9 | **Puiser l'eau** | Porteur d'eau | Source d'eau ou puits doté | Source / puits | Fait (cycle économique + rendu) |
| 10 | **Livrer au Centre** | Porteur de marchandise | Colis d'eau ou de nourriture en route | Centre | Fait (colis + rendu) |
| 11 | **Rentrer du bois pour chauffer** | Porteur de chauffage | Automne, coffre de maison à garnir | Maison | Fait (1 porteur, rendu) |
| 12 | **Entretenir le feu de camp** | Habitant libre | Réserve du feu sous 24 et bois au stock | Feu de camp | Fait (porteur + réserve + rendu) |
| 13 | **Soigner** | Guérisseur | Cabane dotée et herbe disponible | Cabane de guérisseur | Partiel (soin au tick ; geste à faire) |
| 14 | **Manger et boire** | Tous | Chaque tick | Centre / grenier / citerne | Fait (besoin au tick) |
| 15 | **Se rassembler au feu** | Habitant sans poste | Feu de camp allumé | Autour du feu | Fait (rendu) |
| 16 | **Dormir** | Tous | Nuit (à définir) | Maison | À faire |
| 17 | **Partir de la colonie** | Mécontent | Satisfaction sous 50 % trop longtemps | Hors carte | Fait (loi de départ) |
| 18 | **Chercher un poste** | Habitant libre | Poste créé et main libre | Poste de travail | Fait (dotation au tick) |
| 19 | **Attendre au Centre** | Colon sans maison | Aucun logement | Centre | Fait (rendu) |

Actions prévues plus tard (âge 2 et suivants) : labourer, semer, récolter
une ferme, planter un parc, fabriquer à l'atelier, transporter des
marchandises, commercer, explorer, défendre. Elles ne sont pas détaillées ici.

## 3. Le cycle de travail des postes (mode économique livré)

Le module `godot/domain/labor/work_cycles.gd` suit un habitant par poste de
gisement dans `GameState.worker_cycles` (champ Godot seul, hors snapshots).

- **Champs** : poste (`workplace`), métier, nature de charge (`wood`,
  `stone`, `food`), phase, case cible, charge (`load`), capacité, nombre de
  voyages, ticks de trajet restants et total, part de nourriture et d'herbes
  portée (`carry_food`, `carry_herbs`).
- **Phases** :
  1. `idle` : choisit une cible (gisement le plus fourni à portée, à égalité
     le plus proche puis l'ordre canonique) ; sans cible, reste au repos.
  2. `to_work` : marche **du poste** à la case de ressource (1 case/tick).
  3. `harvest` : prélève une récolte par tick sur la case, débite le
     gisement et crédite le stock du poste. La charge grandit de tick en tick
     (1, 2, 3…). Quand elle atteint sa capacité, ou si la case se vide, le
     porteur rentre avec ce qu'il porte.
  4. `return` : retourne au poste (1 case/tick), vide sa charge, compte un
     voyage, puis repart.
- **Mode économique** : activé par `GameState.work_cycles_take_stock` (vrai
  dans `GameOpening.build`, faux par défaut pour garder les oracles TS sans
  diff). Quand il est vrai, les lois directes `Extraction` et `Gathering`
  sautent leurs postes : seuls les cycles débitent les gisements et
  créditent les stocks (plafonnés par `Storage`). Les herbes rares suivent le
  même tirage déterministe par unité que `Gathering.roll_rare`.
- **Cadence** : un voyage vaut `HARVEST_TICKS_PER_TRIP = 8` récoltes. Le
  rendement par récolte (`WorkStock.harvest_yield`) ajoute la part de trajet
  du poste à la cible pour garder le débit utile sur un voyage complet. Le
  débit par poste vient de `WorkStock.rate_per_tick`, lu aussi par les
  lectures du gouverneur et par la dotation (`Jobs`) : cueillette 6/tick,
  chasse 9/tick, eau 9/tick, bois 2/tick, pierre 2/tick (arrondi au
  supérieur). Les parts `FOOD_RATE_PERCENT = 75` et `WATER_RATE_PERCENT = 90`
  (Godot seul) ne s'appliquent qu'en mode économique ; le mode affichage
  (oracles TS) garde 8 / 12 / 10, la charge 3 et une unité par tick.
- **Récolte sans gaspillage** : en mode économique, le prélèvement de bois ou
  de pierre est borné par la place libre du stock matériaux
  (`Storage.material_capacity`, `WorkStock.material_room`). Stock plein, le
  gisement n'est pas débité et le cycle attend au gisement, sac vide ; une
  place partielle donne un prélèvement partiel ; la place libérée est reprise
  au tick suivant. La nourriture repousse et l'eau ne s'épuise pas : elles
  gardent la règle nominale. L'attente est dite dans les panneaux
  (`WorkCycles.waiting_at_deposit` → ligne « Bûcheron — attend au gisement
  (stock plein) · sac vide », Inventaire et habitant cliqué) ; elle est
  fausse en mode affichage, pour la nourriture et pour l'eau.
- **Cible de nourriture** : le gouverneur vise `population + 1` (la part
  d'herbes rares est déjà retirée par `Gathering.expected_food`) au lieu de
  `population + 2`, pour que deux huttes suffisent à 8 habitants avec les
  débits ralentis et gardent une main pour le guérisseur.
- **Gisement épuisé** : le gouverneur abandonne un poste de nourriture dont
  la portée garde moins d'une récolte nominale, pour ne pas rester bloqué sur
  des restes qui repoussent un par un.
- **Arrêt propre** : poste non opérationnel, sans main, au repos d'outil ou
  supprimé → son cycle est retiré.
- **Rendu** (`WorkCycleView`, enfant de `WorkerView`) : jeton sur la case de
  ressource pendant le prélèvement, sac de la couleur de la charge dès qu'une
  unité est portée, trajet sur la ligne poste ↔ ressource (Centre ↔ poste
  pour l'eau, lue dans `cycle.home`), pause figée avec l'échelle de temps.

### Le cycle d'eau (postes `well` et `waterSource`)

- **Postes** : `well` et `waterSource` (nature `water`) n'ont un cycle que
  quand `work_cycles_take_stock` est vrai ; avec le drapeau faux (oracles),
  aucun cycle d'eau n'est créé et la loi TS `Production.produce_water` reste
  intacte.
- **Phases** : `to_work` du Centre au poste → `harvest` au poste (la charge
  grandit, le stock n'est pas encore crédité) → `return` du poste au Centre
  (case `cycle.home`, drapeau `cycle.delivery`) → crédit de l'eau à l'arrivée,
  plafonné par `Storage.water_capacity` → `to_work` du Centre au poste.
- **Cadence** : 8 récoltes par voyage, rendement par récolte compensant le
  trajet Centre ↔ poste avec la base `WorkStock.water_rate_per_tick` (9/tick
  en mode économique, 10/tick en mode affichage), soit 9 eau/tick sur un
  voyage complet. Quand la réserve d'eau est vide au
  départ, le premier voyage est court (`WorkStock.URGENT_HARVEST_TICKS = 2`
  récoltes) pour livrer vite ; les voyages suivants sont pleins.
- **Arrêt propre** : poste sans main, arrêté, au repos d'outil ou supprimé →
  son cycle est retiré, plus de livraison.

### L'entretien du feu de camp (réserve et porteur)

- **Réserve** : chaque feu garde ses bûches dans `Building.wood` (plafond
  `Campfire.RESERVE_CAPACITY = 24`, une saison d'automne de 20 ticks pendant
  laquelle le porteur de chauffage prend la dernière main). `Campfire.lit_fires`
  rend les feux actifs avec au moins une bûche (2 feux au plus, ordre des
  identifiants) ; `Campfire.burn_wood` brûle 1 bûche par tick dans leur
  réserve, sans toucher au stock global. Un feu de réserve vide est éteint,
  même avec du bois au stock.
- **Porteur** : `FireSupply` détache un habitant libre au plus (postes reliés
  au réseau d'accès et porteurs de chauffage retirés des mains). Il choisit
  le feu le plus vide (`carrier_targets`), prend
  `Campfire.WOOD_PER_TRIP = 6` bûches au stock du Centre au départ (borné par
  la place libre du feu), suit `ConstructionTravel.travel_ticks` (1 case/tick
  à pied, 2 par route reliée au Centre, comme le portage des matériaux),
  verse la charge dans la réserve à l'arrivée, revient à vide, puis repart.
  Un feu qui disparaît en route rend sa charge au stock.
- **Rendu** : porteur à sac marron (`wood`) entre le Centre et le feu,
  sélectionnable (« Habitant — Porteur de bois », « Porte du bois vers Feu de
  camp (x,y). »), compté dans l'inventaire (« Feu de camp : 1 porteur de
  bois ») et retiré des flâneurs (`VillagerPlan`).

### Les matériaux de chantier (mode économique, drapeau `site_materials_carried`)

- **Drapeau** : `GameState.site_materials_carried` (faux par défaut pour les
  oracles TS, vrai dans `GameOpening.build`). Avec le drapeau faux, la pose
  débite le bois, les planches et la pierre comme avant.
- **Pose** : avec le drapeau vrai, la pose ne débite plus les matériaux
  (l'argent et l'eau restent débités, nuls à l'âge 1). La validation compte
  les matériaux **promis** aux chantiers pas encore pris (`SiteMaterials`).
- **Prise et trajet** : un manœuvre par chantier (pool `Manoeuvres`, ordre
  de la file `ConstructionQueue`) prend les matériaux au Centre au départ du
  trajet — le stock baisse à ce moment-là ; si le stock ne suffit pas, il
  attend au Centre et rien n'est débité. Le trajet suit
  `ConstructionTravel` (1 case/tick à pied, 2 par route reliée) ; à
  l'arrivée les matériaux sont livrés, puis la construction suit (tick de
  portage puis cadence doublée).
- **Rendu** : l'ouvrier porte un sac de la couleur du matériau dominant
  (`wood`, `stone`, `planks`) pendant le trajet chargé ; le panneau dit
  « En attente de matériaux » quand le stock manque au départ.

### Le panneau Inventaire (habitants et bâtiments)

Le bouton `Inventaire (I)` de la barre du haut, ou la touche `I`, ouvre un
panneau en haut à droite sous le panneau d'information.

- **Stock** : nourriture, eau, bois, pierre avec leur plafond (`Storage`),
  et herbes rares.
- **Habitants** : résumé (population, lits, postes tenus, manœuvres,
  porteurs de chauffage), puis une ligne par habitant actif : métier,
  phase et charge en sac (`WorkCycles`), manœuvre de chantier et sa charge
  (`SiteMaterials`), porteur de chauffage (`Heating`), porteur du feu
  (`FireSupply`) et colis en route (`GameState.shipments`).
- **Bâtiments** : une ligne par bâtiment dans l'ordre canonique des cases :
  maison (palier, lits, coffre de bois), feu de camp (allumé ou éteint),
  guérisseur (soin ou attente d'herbes), chantier (même ligne que le
  panneau d'information), autres postes (état ou raison d'`Activity`).
- **Modules** : `ColonyInventory` (lecture seule), `InventoryCopy` (textes)
  et `InventoryPanel` (affichage) ; aucune règle dans l'interface.

### Le clic sur les éléments de la carte

Un clic gauche sans outil sélectionne l'élément montré : un bâtiment, un
troupeau de cerfs, un buisson à baies, un gisement de pierre ou de bois, une
forêt, ou un habitant visible (ouvrier, manœuvre, porteur, habitant sans
poste). Le panneau d'information dit son état et le repère ambre marque sa
case ou le suit s'il se déplace ; `P` ne priorise que le bâtiment retenu.
Un gisement épuisé, un bâtiment retiré ou un jeton disparu vide la sélection.
Modules : `Inspector` (cibles de case), `TokenTargets` et `TokenPicker`
(jetons), `SelectionCopy` (textes), `SelectionController` (cible et repère).

## 4. Ordre et priorités prévus

1. Porter les matériaux d'un chantier prioritaire, puis des autres chantiers.
2. Puiser l'eau et l'apporter au Centre.
3. Cueillir, chasser, couper du bois, extraire la pierre.
4. Chauffer les maisons en automne ; porter le bois des feux toute l'année.
5. Se rassembler au feu allumé ou flâner.
6. Partir si la satisfaction reste trop basse.

## 5. Questions ouvertes

- **Gibier mobile** : le chasseur suit-il la case du troupeau à chaque tick ?
- **Partage de case** : deux postes qui visent le même gisement doivent-ils
  se répartir les unités (comme la loi actuelle) ?
- **Animation** : plus tard, marchandises plus détaillées, haches, paniers.
- **Charge par métier** : réglée provisoirement à 8 récoltes avec part de
  trajet pour tous les métiers ; à affiner avec le propriétaire si un métier
  doit porter plus ou moins.
- **Lieu de dépôt** : réglé pour les gisements au poste (le stock est
  crédité à chaque récolte, la charge est vidée au retour) ; pour l'eau,
  réglé par le cycle d'eau : la charge est portée jusqu'au Centre et l'eau
  n'est créditée qu'à l'arrivée (le trajet se voit sur les stocks).
