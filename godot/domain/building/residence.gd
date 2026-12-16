class_name Residence
extends RefCounted
## L'echelle des maisons — portage de `src/domain/building/residence.ts`.
## Une maison suit l'age (un palier par age, jamais ne redescend) et les
## maisons de palier 3 paient un entretien en planches et en outils tous les
## 20 ticks. Aucune regle d'age 2 ou 3 ici : seules les lectures sont portees.

const RESIDENCE_UPKEEP_INTERVAL_TICKS := 20
## Planches prises par maison au palier 3, a chaque facture.
const RESIDENCE_UPKEEP_PLANKS_PER_HOUSE := 2
const RESIDENCE_UPKEEP_TOOLS_PER_HOUSE := 1


## Le palier d'une maison a l'age donne : un palier par age, borne aux deux
## extremites de l'echelle.
static func residence_level_for_age(age: int) -> int:
	return mini(
		maxi(age, ResidenceContent.STARTING_LEVEL),
		ResidenceContent.max_level(),
	)


## Phase de tick : chaque maison monte au palier de l'age courant, jamais ne
## redescend.
static func write_residence_levels(state: GameState) -> void:
	var level := residence_level_for_age(state.age)
	for building: Building in state.buildings.values():
		if building.type != "residence":
			continue
		if building.level < level:
			building.level = level


## Couchages d'un batiment : capacite du catalogue pour les autres types,
## palier de la maison pour une residence.
static func housing_of(building: Building) -> int:
	var definition: Dictionary = BuildingContent.DEFINITIONS[building.type]
	var catalog_capacity := int(definition["housing_capacity"])
	if building.type != "residence":
		return catalog_capacity
	var level_definition: Variant = ResidenceContent.level_definition(building.level)
	if level_definition == null:
		return catalog_capacity
	return int((level_definition as Dictionary)["housing"])


## Maisons qui doivent l'entretien : residence active de palier 3 ou plus,
## dans l'ordre des cases puis des identifiants.
static func houses_owing_upkeep(state: GameState) -> Array[Building]:
	var houses: Array[Building] = []
	for building: Building in state.buildings.values():
		if building.type == "residence" and building.is_active() and building.level >= 3:
			houses.append(building)
	houses.sort_custom(func(a: Building, b: Building) -> bool:
		return Cells.compare_cells_with_id(
			Vector2i(a.x, a.y), a.id, Vector2i(b.x, b.y), b.id
		) < 0
	)
	return houses


## Ce que coute la facture a venir sur toute la colonie (zero hors des ticks
## multiples de 20).
static func residence_upkeep_due(state: GameState) -> Dictionary:
	if state.tick % RESIDENCE_UPKEEP_INTERVAL_TICKS != 0:
		return {"planks": 0, "tools": 0}
	var houses := houses_owing_upkeep(state).size()
	return {
		"planks": houses * RESIDENCE_UPKEEP_PLANKS_PER_HOUSE,
		"tools": houses * RESIDENCE_UPKEEP_TOOLS_PER_HOUSE,
	}


## Phase de tick : paie la facture maison par maison (debits plafonnes a
## zero). Rend le nombre de maisons mal servies (planches OU outil incomplet
## compte une fois).
static func pay_residence_upkeep(state: GameState) -> int:
	if state.tick % RESIDENCE_UPKEEP_INTERVAL_TICKS != 0:
		return 0
	var unpaid := 0
	var house_count := houses_owing_upkeep(state).size()
	for _index in range(house_count):
		var planks := state.resources.deduct_planks(RESIDENCE_UPKEEP_PLANKS_PER_HOUSE)
		var tools := state.resources.deduct_tools(RESIDENCE_UPKEEP_TOOLS_PER_HOUSE)
		if planks < RESIDENCE_UPKEEP_PLANKS_PER_HOUSE or tools < RESIDENCE_UPKEEP_TOOLS_PER_HOUSE:
			unpaid += 1
	return unpaid
