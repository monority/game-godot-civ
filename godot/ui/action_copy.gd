class_name ActionCopy
extends RefCounted
## Textes joueur des actions de pose, age 1 : refus, confirmation, aide de
## l'outil choisi et prix affiche. Aucune regle ici, seulement des mots.

const REFUSALS: Dictionary = {
	"unknownBuildingType": "batiment inconnu",
	"outOfBounds": "hors de la carte",
	"blockedCell": "case bloquee (massif ou rocher)",
	"occupied": "case deja occupee",
	"depositBlocked": "un gisement occupe cette case",
	"colonyCenterExists": "un Centre de colonie existe deja",
	"ageLocked": "batiment d'un age suivant",
	"techLocked": "technologie requise",
	"insufficientMoney": "argent insuffisant",
	"insufficientWater": "eau insuffisante",
	"insufficientWood": "bois insuffisant",
	"insufficientPlanks": "planches insuffisantes",
	"insufficientStone": "pierre insuffisante",
	"emptyPath": "aucune case de route",
	"unknownBuilding": "batiment inconnu",
	"notUnderConstruction": "seul un chantier peut etre prioritaire",
}

const NO_TOOL_HINT := "Choisis un batiment (1-9), une route (R) ou priorise un chantier (P)."
const ROAD_HINT := "Route : glisse sur les cases, relache pour poser."


static func refusal_line(reason: String) -> String:
	return str(REFUSALS.get(reason, reason))


static func placed_line(type: String) -> String:
	var definition: Dictionary = BuildingCatalog.definition(type)
	return "Pose reussie : %s." % str(definition.get("display_name", type))


static func road_placed_line(count: int) -> String:
	var suffix := "case" if count == 1 else "cases"
	return "Route posee : %d %s." % [count, suffix]


## Confirmation de la bascule de priorite d'un chantier (touche P).
static func priority_line(building_id: String, state: GameState) -> String:
	var building: Building = state.buildings.get(building_id)
	if building == null:
		return ""
	var definition: Dictionary = BuildingCatalog.definition(building.type)
	var name := str(definition.get("display_name", building.type))
	if not building.priority:
		return "Priorite retiree : %s." % name
	var rank := ConstructionQueue.rank_of(state, building_id)
	return "Priorite mise : %s (rang %d dans la file)." % [name, rank]


## Textes du gouverneur : allumage, arret, action posee, arret sur audit.
static func governor_on_line() -> String:
	return "Gouverneur actif : il pose pour la colonie."


static func governor_off_line() -> String:
	return "Gouverneur arrete."


static func governor_action_line(result: Dictionary) -> String:
	var type := str(result.get("type", ""))
	var definition: Dictionary = BuildingCatalog.definition(type)
	var name := str(definition.get("display_name", type))
	var cell: Vector2i = result.get("cell", Vector2i.ZERO)
	if str(result.get("action", "")) == "abandon":
		return "Gouverneur abandonne : %s (%d,%d)." % [name, cell.x, cell.y]
	return "Gouverneur pose : %s (%d,%d)." % [name, cell.x, cell.y]


static func governor_audit_line(problem: String) -> String:
	return "Gouverneur arrete : %s." % problem


## Prix d'un batiment a l'age de depart, en bois et en pierre.
static func price_label(type: String) -> String:
	var age := ProgressionContent.STARTING_AGE
	var material := PriceContent.building_material_cost(type, age)
	var parts: Array[String] = []
	var wood := int(material["wood"])
	if wood > 0:
		parts.append("%d bois" % wood)
	var stone := PriceContent.building_stone_cost(type, age)
	if stone > 0:
		parts.append("%d pierre" % stone)
	return "gratuit" if parts.is_empty() else ", ".join(parts)


## Aide affichee quand un outil est choisi.
static func tool_line(tool: String) -> String:
	if tool == Toolbar.ROAD:
		return ROAD_HINT
	if tool == Toolbar.NONE:
		return NO_TOOL_HINT
	var definition: Dictionary = BuildingCatalog.definition(tool)
	var name := str(definition.get("display_name", tool))
	return "%s : %s. Clique une case libre." % [name, price_label(tool)]
