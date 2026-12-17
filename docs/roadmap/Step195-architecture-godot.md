# Step195 — architecture Godot : courte, conventionnée

Décision du propriétaire (2026-12-16), citée : « structure courte mais
conventionnée / professionnelle et logique. Il faut que ça soit bien rangé ».
Cette fiche est la référence du rangement de `godot/` avant le portage
(phase 1). Elle s'inspire du découpage déjà propre de `src/` (l'ancien code).

## 1. Le principe

- **Six couches, un seul sens de lecture** : `ui` → `render` → `application`
  → `domain` → `content`. Une couche n'appelle jamais une couche au-dessus.
- **Dossiers courts** : les six couches existent. Un sous-dossier ne naît
  qu'avec son premier fichier. Pas de dossier vide, pas de cérémonie.
- **Un fichier = une responsabilité.** Fichier ≤ 300 lignes, fonction ≤ 60
  lignes, méthodes des classes internes comprises (gardes dans
  `tests/structure_test.gd`).

## 2. Arborescence

```text
godot/
  project.godot
  main.tscn               scène de départ (remplacée en phases 3–4)
  main.gd
  content/                catalogues de données (bâtiments, ressources, saisons)
  domain/                 règles pures et déterministes
    shared/               socle sans règle (rng.gd, cells.gd)
    rules/                règles globales (difficulté, plafonds)
    simulation/           état, tick, commandes, ouverture
    building/ economy/ production/ jobs/ logistics/ population/
    environment/ season/ storage/ world/ resource/ progression/ events/
  application/            requêtes, statistiques, sauvegarde
    queries/              lecture seule de l'état
    persistence/          sauvegarde JSON v29, migrations
  render/                 présentation 3D (terrain, bâtiments, chantier, caméra)
  ui/                     panneaux, textes du joueur, entrées
  tests/                  suites headless (run.gd + une suite par module)
```

Les sous-dossiers de `domain/` sont les mêmes sujets que `src/domain/` dans
l'ancien code. On n'en crée un qu'au moment de porter son premier module.

## 3. Nommage

| Élément | Convention | Exemple |
|---|---|---|
| Dossier | minuscules, anglais, snake_case | `application/persistence/` |
| Fichier | snake_case, anglais ; un `class_name` par fichier, en PascalCase, égal au nom du fichier | `domain/shared/rng.gd` → `class_name Rng` |
| Fonction, variable | snake_case | `hash_string`, `cell_key` |
| Constante | UPPER_SNAKE | `SAVE_VERSION` |
| Type | PascalCase | `BuildingSpec` |
| Test | `tests/<sujet>_test.gd` | `tests/rng_test.gd` |

Le code et les identifiants sont en anglais, comme l'ancien code. Les
commentaires et la documentation sont en français.

## 4. Règles de code

- **`content` et `domain` sont purs** : pas de nœud, pas de temps réel, pas
  d'entrée/sortie, pas de `Engine`, `Input`, `OS` ni `FileAccess`.
- **L'état passe en paramètre** et ressort : on ne modifie jamais un objet
  global. Pas de variable globale, pas de singleton autoload.
- **`application`** lit et écrit l'état et la sauvegarde ; aucune interface.
- **`render` et `ui`** ne contiennent aucune règle ; ils lisent l'état.
- **Tout hasard passe par `domain/shared/rng.gd`** : 32 bits explicites pour
  reproduire l'ancien tirage à l'identique.
- **Pas d'erreur silencieuse** : une fonction de règle refuse (valeur de
  retour ou `false`), elle ne corrige pas en douce.
- **Exports inutiles interdits** : une fonction n'est publique que si un
  autre fichier l'appelle (ou un test).

## 5. Tests

- Un module livré arrive avec sa suite, inscrite dans `tests/run.gd`.
- Le test de structure garde : présence des couches, réglages du projet,
  taille des fichiers et des fonctions, **sens des dépendances**.
- Un module de règle porté ajoute sa comparaison avec l'ancien TypeScript
  (oracle de parité) dès qu'une date ou un état de référence est concerné.

## 6. Garde du sens des dépendances

`structure_test.gd` lit les chemins `res://` cités dans chaque `.gd` d'une
couche et refuse toute cible hors de la liste :

| Couche | Peut citer |
|---|---|
| `content` | `content` |
| `domain` | `content`, `domain` |
| `application` | `content`, `domain`, `application` |
| `render` | `content`, `domain`, `render` |
| `ui` | `content`, `domain`, `application`, `render`, `ui` |

La garde lit aussi les références par `class_name` : chaque nom global est
rangé dans la couche de son fichier, et un fichier ne peut citer un nom
d'une couche qu'il n'a pas le droit d'appeler. Les commentaires et les
chaînes sont ignorés : un libellé n'est pas une dépendance. La lecture des
fonctions tient compte de l'indentation : une méthode de classe interne de
plus de 60 lignes est refusée comme une fonction de premier niveau. La
garde reste une lecture de texte, sans analyse sémantique.
