class_name SiteMaterials
extends RefCounted
## Matériaux d'un chantier, âge 1 (mécanique Godot). Avec le drapeau
## `GameState.site_materials_carried`, la pose ne débite plus le bois, les
## planches ni la pierre : un manœuvre les prend au Centre au départ du
## trajet et les livre à l'arrivée. Sans le drapeau (oracles TS), la pose
## débite comme avant et ce module est neutre.

## Matériaux d'un chantier au prix de l'âge courant.
static func cost(state: GameState, building: Building) -> Dictionary:
	var material := PriceContent.building_material_cost(building.type, state.age)
	return {
		"wood": int(material["wood"]),
		"planks": int(material["planks"]),
		"stone": PriceContent.building_stone_cost(building.type, state.age),
	}


## Vrai si le drapeau est vrai et que le chantier attend encore sa prise.
static func needs_carry(state: GameState, building: Building) -> bool:
	return (
		state.site_materials_carried
		and building.status == "underConstruction"
		and not building.materials_taken
	)


## Matériaux promis aux chantiers pas encore pris (borne de validation).
static func pending_cost(state: GameState) -> Dictionary:
	var total := {"wood": 0, "planks": 0, "stone": 0}
	if not state.site_materials_carried:
		return total
	for building: Building in state.buildings.values():
		if not needs_carry(state, building):
			continue
		var site_cost := cost(state, building)
		for key in total:
			total[key] = int(total[key]) + int(site_cost[key])
	return total


## Vrai si le chantier est piloté par le drapeau et que sa prise manque.
static func can_take(state: GameState, building: Building) -> bool:
	if not needs_carry(state, building):
		return false
	return _can_pay(state, cost(state, building))


## Vrai quand le chantier est piloté par le drapeau et que le stock manque
## au départ : le manœuvre attend au Centre.
static func waiting(state: GameState, building: Building) -> bool:
	return needs_carry(state, building) and not _can_pay(state, cost(state, building))


## Prise au Centre : débite les matériaux si le stock suffit, puis marque la
## prise. Rend faux (sans rien changer) quand le stock manque.
static func take(state: GameState, building: Building) -> bool:
	if not needs_carry(state, building):
		return false
	var site_cost := cost(state, building)
	if not _can_pay(state, site_cost):
		return false
	state.resources.deduct_wood(int(site_cost["wood"]))
	state.resources.deduct_planks(int(site_cost["planks"]))
	state.resources.deduct_stone(int(site_cost["stone"]))
	building.materials_taken = true
	return true


static func _can_pay(state: GameState, site_cost: Dictionary) -> bool:
	return (
		state.resources.wood >= int(site_cost["wood"])
		and state.resources.planks >= int(site_cost["planks"])
		and state.resources.stone >= int(site_cost["stone"])
	)


## Nature du sac porté pendant le trajet chargé, ou vide.
static func load_kind(state: GameState, building: Building) -> String:
	if not state.site_materials_carried or not building.materials_taken:
		return ""
	if building.status != "underConstruction" or building.travel_ticks_left <= 0:
		return ""
	var site_cost := cost(state, building)
	if int(site_cost["wood"]) > 0:
		return "wood"
	if int(site_cost["stone"]) > 0:
		return "stone"
	if int(site_cost["planks"]) > 0:
		return "planks"
	return ""
