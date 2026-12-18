class_name TokenTargets
extends RefCounted
## Descripteurs des jetons visibles de l'age 1 (habitants, ouvriers, porteurs)
## pour la selection : cle stable (`key`) et champs lus par `SelectionCopy`.
## Aucune regle ici.

static func worker(building_id: String, job_type: String) -> Dictionary:
	return {
		"type": "villager",
		"role": "worker",
		"key": "worker:" + building_id,
		"building_id": building_id,
		"job_type": job_type,
	}


static func manoeuvre(building_id: String) -> Dictionary:
	return {
		"type": "villager",
		"role": "manoeuvre",
		"key": "manoeuvre:" + building_id,
		"building_id": building_id,
	}


static func heating(target: Vector2i, slot: int) -> Dictionary:
	return {
		"type": "villager",
		"role": "heating",
		"key": "heating:%d,%d:%d" % [target.x, target.y, slot],
		"target_cell": target,
	}


static func fire_carrier(target: Vector2i, slot: int) -> Dictionary:
	return {
		"type": "villager",
		"role": "fire",
		"key": "fire:%d,%d:%d" % [target.x, target.y, slot],
		"target_cell": target,
	}


static func goods(kind: String, target: Vector2i, slot: int) -> Dictionary:
	return {
		"type": "villager",
		"role": "goods",
		"key": "goods:%s:%d,%d:%d" % [kind, target.x, target.y, slot],
		"goods_kind": kind,
		"target_cell": target,
	}


static func idle(place: Dictionary, index: int) -> Dictionary:
	var mode := "walk"
	if bool(place.get("gather", false)):
		mode = "gather"
	elif bool(place.get("orbit", false)):
		mode = "orbit"
	return {
		"type": "villager",
		"role": "idle",
		"key": "idle:%d" % index,
		"mode": mode,
		"home": place.get("home", Vector2i.ZERO),
		"target_cell": place.get("target", Vector2i.ZERO),
	}
