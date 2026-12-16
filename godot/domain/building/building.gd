class_name Building
extends RefCounted
## Aides d'etat d'un batiment — debut du portage de
## `src/domain/building/building.gd`. Le reste suivra avec ses lots.
## Un batiment est un dictionnaire (`type`, `status`, `active`, ...).


## Operationnel ET actif : le filtre de chaque phase de production.
## Un batiment en chantier ou au repos ne compte pas.
static func is_active(building: Dictionary) -> bool:
	return building["status"] == "operational" and bool(building["active"])


## Compte les batiments operationnels et actifs d'un type.
## L'ancien code a un filtre `where` optionnel : non porte tant que
## personne ne l'appelle.
static func count_active_of_type(buildings: Dictionary, type: String) -> int:
	var count := 0
	for building in buildings.values():
		if building["type"] != type or not is_active(building):
			continue
		count += 1
	return count
