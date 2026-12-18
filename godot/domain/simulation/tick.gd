class_name Simulation
extends RefCounted
## Le tick de simulation, age 1 — portage de `src/domain/simulation/tick.ts`
## et `tick.phases.ts`. Ordre fixe et deterministe :
##   1. chantiers (sous manoeuvre), paliers des maisons, usure, entretien
##   2. recolte : nourriture (fermes + Centre), cueillette/chasse, eau,
##      bois, pierre, feu de camp, guerisseur, repousse du sol, pas du gibier,
##      porteurs, feu des maisons, conservation, repas, boisson, plafonds
##   3. colonie : satisfaction (departs), admission, pression et crise
##      hydriques, verrou de la reserve
##   4. environnement (pollution, repousse des parcs)
##   5. dotation des postes pour le tick suivant
## Non porte ici, sans effet a l'age 1 (note dans la fiche Step212) :
## planches et outils d'atelier, factures d'argent (l'argent n'existe qu'a
## l'age 2), recherche (aucun projet), evenements (bac a sable, eteints).


## Ce que la recolte a mesure pour la colonie.
class Harvest:
	extends RefCounted

	var fed_colonists := 0
	var water_served := 0
	var water_need := 0


## Avance la partie d'un tick.
static func step_simulation(state: GameState) -> void:
	state.tick += 1
	_settle_workplaces(state)
	var harvest := _run_harvest(state)
	_advance_colony(state, harvest)
	Pollution.update_environment(state)
	Jobs.assign_jobs(state)
	WorkCycles.advance(state)


## Avance la partie de `count` ticks.
static func step_ticks(state: GameState, count: int) -> void:
	for _index in range(count):
		step_simulation(state)


## Phase 1 : construction, paliers des maisons, usure, entretien du palier 3.
static func _settle_workplaces(state: GameState) -> void:
	_advance_construction(state)
	Residence.write_residence_levels(state)
	Tools.maintain_workplaces(state)
	Residence.pay_residence_upkeep(state)


## Un chantier n'avance que sous un manoeuvre : il prend d'abord ses
## materiaux au Centre (si le drapeau l'exige et que le stock manque, il
## attend), puis marche jusqu'au chantier (`travel_ticks_left`), porte les
## materiaux (-1 tant que le travail depasse `construction_ticks`), puis
## construit a cadence doublee (-2).
static func _advance_construction(state: GameState) -> void:
	var manned := Manoeuvres.manned_site_ids(state)
	for building in ConstructionQueue.ordered(state):
		if not manned.has(building.id):
			continue
		if SiteMaterials.needs_carry(state, building) and not SiteMaterials.take(state, building):
			continue
		if building.travel_ticks_left > 0:
			building.travel_ticks_left -= 1
			if building.travel_ticks_left > 0:
				continue
		var definition: Dictionary = BuildingCatalog.definition(building.type)
		var build_ticks := int(definition["construction_ticks"])
		var pace := 1 if building.construction_ticks_left > build_ticks else 2
		building.construction_ticks_left -= pace
		if building.construction_ticks_left <= 0:
			building.status = "operational"
			building.construction_ticks_left = 0


## Phases 2 a 6 : recolte, chauffage, conservation, repas, boisson, plafonds.
static func _run_harvest(state: GameState) -> Harvest:
	GoodsDelivery.advance_shipments(state)
	Production.produce_food(state)
	Gathering.produce_gathered_food(state)
	Production.produce_water(state)
	Extraction.produce_wood(state)
	Extraction.produce_stone(state)
	Campfire.burn_wood(state)
	FireSupply.advance(state)
	Healer.treat(state)
	Gathering.regrow_food_grounds(state)
	Herds.move_game_herds(state)
	Heating.deliver_wood(state)
	Heating.burn_heating_wood(state)
	Spoilage.apply_food_spoilage(state)
	var harvest := Harvest.new()
	harvest.fed_colonists = Production.consume_food(state)
	harvest.water_need = state.population
	harvest.water_served = Production.consume_water(state)
	Storage.clamp_stocks(state.rules, state.resources, state.buildings)
	return harvest


## Phases 7 a 9 : satisfaction, population, pression/crise, reserve, dotation.
static func _advance_colony(state: GameState, harvest: Harvest) -> void:
	Satisfaction.update_satisfaction(state, harvest.fed_colonists, harvest.water_served)
	Population.update_population(state)
	state.water_pressure = Water.update_pressure(
		state.water_pressure, harvest.water_served, harvest.water_need, state.rules
	)
	state.water_crisis_ticks = Water.next_crisis_ticks(
		state.water_crisis_ticks, state.water_pressure, state.rules
	)
	Jobs.update_water_reserve_latch(state)
