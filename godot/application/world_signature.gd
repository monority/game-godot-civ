class_name WorldSignature
extends RefCounted
## Signature de ce que le decor 3D affiche : batiments (identifiant, type,
## statut, et pour un chantier les ticks de trajet et de travail qui font
## monter les murs) et gisements encore vivants. La vue n'est reconstruite que
## quand cette signature change.

static func of(state: GameState) -> String:
	var parts: PackedStringArray = []
	for id in state.buildings:
		var building: Building = state.buildings[id]
		parts.append("%s:%s:%s" % [str(id), building.type, building.status])
		if building.status == "underConstruction":
			parts.append("t:%d:%d:%d" % [
				building.travel_ticks_left,
				building.construction_ticks_left,
				1 if building.priority else 0,
			])
	for key in state.food_deposits:
		if (state.food_deposits[key] as Deposit).remaining > 0:
			parts.append("f:%s" % str(key))
	for key in state.stone_deposits:
		if (state.stone_deposits[key] as Deposit).remaining > 0:
			parts.append("s:%s" % str(key))
	parts.sort()
	return "|".join(parts)
