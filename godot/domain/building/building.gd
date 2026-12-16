class_name Building
extends RefCounted
## Un batiment de l'etat — debut du portage de
## `src/domain/building/building.ts`. Seuls les champs lus par `Storage` sont
## livres ici ; les autres suivront avec leurs lots.


var type := ""
var status := "operational"
var active := true


## Operationnel ET actif : le filtre de chaque phase de production.
## Un batiment en chantier ou au repos ne compte pas.
func is_active() -> bool:
	return status == "operational" and active


## Compte les batiments operationnels et actifs d'un type.
## L'ancien code a un filtre `where` optionnel : non porte tant que
## personne ne l'appelle.
static func count_active_of_type(buildings: Dictionary, type: String) -> int:
	var count := 0
	for building: Building in buildings.values():
		if building.type == type and building.is_active():
			count += 1
	return count
