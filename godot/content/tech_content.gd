class_name TechContent
extends RefCounted
## Catalogue des technologies — portage de `src/content/techs.ts`.
##
## Champs : id, display_name, cost (argent), wood_cost (bois), age,
## requires ("" : aucun prerequis), research_ticks, effect, shipped
## (false = prototype garde hors du catalogue livre).

const DEFINITIONS: Dictionary = {
	cropRotation = {
		id = "cropRotation", display_name = "Rotation des cultures", cost = 0,
		wood_cost = 10, age = 2, requires = "", research_ticks = 2,
		effect = "farmFood", shipped = true,
	},
	wellShafts = {
		id = "wellShafts", display_name = "Puits à galerie", cost = 0,
		wood_cost = 10, age = 1, requires = "", research_ticks = 2,
		effect = "wellWater", shipped = false,
	},
	masonry = {
		id = "masonry", display_name = "Maçonnerie", cost = 0, wood_cost = 10,
		age = 1, requires = "", research_ticks = 2, effect = "quarryStone",
		shipped = true,
	},
	tradeRoutes = {
		id = "tradeRoutes", display_name = "Routes commerciales", cost = 150,
		wood_cost = 0, age = 2, requires = "", research_ticks = 2,
		effect = "workshopCommerce", shipped = true,
	},
	irrigation = {
		id = "irrigation", display_name = "Irrigation", cost = 150,
		wood_cost = 0, age = 2, requires = "cropRotation", research_ticks = 2,
		effect = "farmFood", shipped = true,
	},
	deepMining = {
		id = "deepMining", display_name = "Mines profondes", cost = 150,
		wood_cost = 0, age = 2, requires = "masonry", research_ticks = 2,
		effect = "quarryStone", shipped = true,
	},
	wheelbarrow = {
		id = "wheelbarrow", display_name = "Brouette", cost = 150, wood_cost = 0,
		age = 2, requires = "", research_ticks = 2, effect = "logisticsRadius",
		shipped = true,
	},
	cobbledRoads = {
		id = "cobbledRoads", display_name = "Routes pavées", cost = 800,
		wood_cost = 0, age = 3, requires = "wheelbarrow", research_ticks = 3,
		effect = "logisticsRadius", shipped = true,
	},
	winterWheat = {
		id = "winterWheat", display_name = "Blé d'hiver", cost = 1200,
		wood_cost = 0, age = 3, requires = "irrigation", research_ticks = 3,
		effect = "farmFood", shipped = true,
	},
}
