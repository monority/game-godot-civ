class_name BuildingContent
extends RefCounted
## Catalogue des batiments — donnees pures, portees de `src/content/buildings.ts`
## (les depots de `depots.ts` sont ici : la coupure de l'ancien code n'etait
## qu'une limite de 300 lignes).
##
## Chaque entree est un dictionnaire a champs fixes :
## type, display_name, display_name_plural, construction_ticks, money_cost,
## wood_cost, plank_cost, stone_cost, water_cost, job_capacity,
## housing_capacity, required_age, requires_tech ("": aucune technologie).

const DEFINITIONS: Dictionary = {
	residence = {
		type = "residence", display_name = "Maison", display_name_plural = "Maisons",
		construction_ticks = 2, money_cost = 0, wood_cost = 3, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 0, housing_capacity = 1,
		required_age = 1, requires_tech = "",
	},
	farm = {
		type = "farm", display_name = "Ferme", display_name_plural = "Fermes",
		construction_ticks = 2, money_cost = 0, wood_cost = 3, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 1, housing_capacity = 0,
		required_age = 2, requires_tech = "",
	},
	gatheringHut = {
		type = "gatheringHut", display_name = "Hutte de cueillette",
		display_name_plural = "Huttes de cueillette", construction_ticks = 2,
		money_cost = 0, wood_cost = 2, plank_cost = 0, stone_cost = 0, water_cost = 0,
		job_capacity = 1, housing_capacity = 0, required_age = 1, requires_tech = "",
	},
	huntingCamp = {
		type = "huntingCamp", display_name = "Camp de chasseurs",
		display_name_plural = "Camps de chasseurs", construction_ticks = 2,
		money_cost = 0, wood_cost = 2, plank_cost = 0, stone_cost = 1, water_cost = 0,
		job_capacity = 1, housing_capacity = 0, required_age = 1, requires_tech = "",
	},
	well = {
		type = "well", display_name = "Puits", display_name_plural = "Puits",
		construction_ticks = 2, money_cost = 0, wood_cost = 5, plank_cost = 0,
		stone_cost = 1, water_cost = 0, job_capacity = 1, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
	workshop = {
		type = "workshop", display_name = "Atelier", display_name_plural = "Ateliers",
		construction_ticks = 2, money_cost = 0, wood_cost = 6, plank_cost = 0,
		stone_cost = 2, water_cost = 1, job_capacity = 1, housing_capacity = 0,
		required_age = 2, requires_tech = "",
	},
	lumberCamp = {
		type = "lumberCamp", display_name = "Camp de bûcherons",
		display_name_plural = "Camps de bûcherons", construction_ticks = 2,
		money_cost = 0, wood_cost = 0, plank_cost = 0, stone_cost = 2, water_cost = 0,
		job_capacity = 1, housing_capacity = 0, required_age = 1, requires_tech = "",
	},
	quarry = {
		type = "quarry", display_name = "Carrière", display_name_plural = "Carrières",
		construction_ticks = 2, money_cost = 0, wood_cost = 8, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 1, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
	colonyCenter = {
		type = "colonyCenter", display_name = "Centre de colonie",
		display_name_plural = "Centres de colonie", construction_ticks = 2,
		money_cost = 0, wood_cost = 0, plank_cost = 0, stone_cost = 0, water_cost = 0,
		job_capacity = 0, housing_capacity = 0, required_age = 1, requires_tech = "",
	},
	park = {
		type = "park", display_name = "Parc", display_name_plural = "Parcs",
		construction_ticks = 2, money_cost = 0, wood_cost = 4, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 0, housing_capacity = 0,
		required_age = 2, requires_tech = "",
	},
	depot = {
		type = "depot", display_name = "Dépôt", display_name_plural = "Dépôts",
		construction_ticks = 2, money_cost = 0, wood_cost = 5, plank_cost = 0,
		stone_cost = 0, water_cost = 0, job_capacity = 0, housing_capacity = 0,
		required_age = 1, requires_tech = "",
	},
	largeDepot = {
		type = "largeDepot", display_name = "Grand dépôt",
		display_name_plural = "Grands dépôts", construction_ticks = 2,
		money_cost = 0, wood_cost = 0, plank_cost = 4, stone_cost = 8, water_cost = 0,
		job_capacity = 0, housing_capacity = 0, required_age = 2,
		requires_tech = "masonry",
	},
	warehouse = {
		type = "warehouse", display_name = "Entrepôt",
		display_name_plural = "Entrepôts", construction_ticks = 2, money_cost = 0,
		wood_cost = 0, plank_cost = 2, stone_cost = 8, water_cost = 0,
		job_capacity = 0, housing_capacity = 0, required_age = 2,
		requires_tech = "masonry",
	},
}


## Les batiments qu'une technologie ouvre, dans l'ordre du catalogue.
static func requiring_tech(tech_id: String) -> Array[String]:
	var found: Array[String] = []
	for type in DEFINITIONS:
		if DEFINITIONS[type]["requires_tech"] == tech_id:
			found.append(type)
	return found
