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
| 3 | **Porter les matériaux** | Manœuvre libre | Chantier créé ou prioritaire | Chantier | Fait (trajet + rendu) |
| 4 | **Construire** | Manœuvre libre | Matériaux arrivés | Chantier | Fait (murs qui montent) |
| 5 | **Cueillir** | Cueilleur de hutte | Hutte opérationnelle et dotée | Terre de cueillette à portée 2 | Fait (cycle 1 par 1 + rendu) |
| 6 | **Chasser** | Chasseur | Camp de chasse opérationnel et doté | Troupeau de gibier à portée 2 | Fait (cycle 1 par 1 + rendu) |
| 7 | **Couper du bois** | Bûcheron | Camp de bûcherons opérationnel et doté | Case de bois voisine | Fait (cycle 1 par 1 + rendu) |
| 8 | **Extraire la pierre** | Carrier | Carrière opérationnelle et dotée | Case de pierre voisine | Fait (cycle 1 par 1 + rendu) |
| 9 | **Puiser l'eau** | Porteur d'eau | Source d'eau ou puits doté | Source / puits | Partiel (production et colis ; cycle d'action à brancher) |
| 10 | **Livrer au Centre** | Porteur de marchandise | Colis d'eau ou de nourriture en route | Centre | Fait (colis + rendu) |
| 11 | **Rentrer du bois pour chauffer** | Porteur de chauffage | Automne, coffre de maison à garnir | Maison | Fait (1 porteur, rendu) |
| 12 | **Entretenir le feu de camp** | Habitant | Feu allumé | Feu de camp | Partiel (brûle 1 bois/tick ; geste d'apport à faire) |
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

## 3. Le cycle de travail des gisements (socle livré)

Le module `godot/domain/labor/work_cycles.gd` suit un habitant par poste de
gisement dans `GameState.worker_cycles` (champ Godot seul, hors snapshots).

- **Champs** : poste, métier, nature de charge (`wood`, `stone`, `food`),
  phase, case cible, charge (`load`), capacité (`CARRY_CAPACITY = 3`), nombre
  de voyages, ticks de trajet restants et total.
- **Phases** :
  1. `idle` : choisit une cible (gisement le plus fourni à portée, à égalité
     le plus proche puis l'ordre canonique) ; sans cible, reste au repos.
  2. `to_work` : marche du Centre à la case de ressource (1 case/tick).
  3. `harvest` : prélève **une unité par tick** sur la case (1, 2, 3). Si la
     case se vide avant la charge pleine, rentre avec ce qu'il porte ; sinon
     passe en retour.
  4. `return` : retourne au Centre (1 case/tick), vide sa charge, compte un
     voyage, puis repart.
- **Arrêt propre** : poste non opérationnel, sans main, au repos d'outil ou
  supprimé → son cycle est retiré.
- **Rendu** (`WorkCycleView`, enfant de `WorkerView`) : jeton sur la case de
  ressource pendant le prélèvement, sac de la couleur de la charge dès qu'une
  unité est portée, trajet sur la ligne Centre ↔ ressource, pause figée avec
  l'échelle de temps.
- **Limite actuelle, dite** : les stocks et les gisements restent ceux des
  lois de production du tick (oracles TS). Le cycle décrit et affiche les
  actions ; il ne débite pas encore les gisements ni ne crédite les stocks à
  l'arrivée. La bascule économique est le lot suivant, avec réglage des
  cadences (une charge de 3 unités par voyage ne donne pas les mêmes débits
  que 2 bois/tick ou 8 nourriture/tick).

## 4. Ordre et priorités prévus

1. Porter les matériaux d'un chantier prioritaire, puis des autres chantiers.
2. Puiser l'eau et l'apporter au Centre.
3. Cueillir, chasser, couper du bois, extraire la pierre.
4. Chauffer les maisons en automne.
5. Se rassembler au feu ou flâner.
6. Partir si la satisfaction reste trop basse.

## 5. Questions ouvertes

- **Charge par métier** : 3 unités pour tous, ou 3 bois / 3 pierres / plus de
  nourriture pour garder les débits actuels ?
- **Lieu de dépôt** : retour au Centre, ou dépôt au poste puis colis vers le
  Centre (comme l'eau et la nourriture éloignées) ?
- **Gibier mobile** : le chasseur suit-il la case du troupeau à chaque tick ?
- **Partage de case** : deux postes qui visent le même gisement doivent-ils
  se répartir les unités (comme la loi actuelle) ?
- **Animation** : plus tard, marchandises plus détaillées, haches, paniers.
