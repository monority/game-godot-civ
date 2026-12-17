class_name Building
extends RefCounted
## Un batiment de l'etat — portage de `src/domain/building/building.ts` :
## champs, constantes, creation, filtres et comptage. `x` et `y` sont des
## cases entieres.

## Ancrage de toute colonie : jamais pose ni retire par le joueur.
const COLONY_CENTER_ID := "colony-center"
## Depot du kit : pose avec le Centre, gratuit et deja monte. Identifiant
## fixe pour qu'une partie n'en ait pas deux et que les sauvegardes restent
## stables.
const STARTING_DEPOT_ID := "depot-starting"

## Le chantier commence par un tick de portage des materiaux, tenu par un
## manoeuvre : `construction_ticks_left` porte les deux phases (au-dessus de
## `construction_ticks`, c'est le portage).
const _MATERIAL_DELIVERY_TICKS := 1

var id := ""
var type := ""
var x := 0
var y := 0
var status := "operational"
var construction_ticks_left := 0
## Ticks de trajet restants avant l'arrivee des materiaux (0 : aucun trajet).
var travel_ticks_left := 0
## Vrai quand les materiaux du chantier sont pris au Centre (ou payes a la
## pose quand le drapeau `site_materials_carried` est faux).
var materials_taken := false
## Ticks que met l'eau ou la nourriture du poste a rejoindre le stock
## (0 : livraison le jour meme, poste voisin du Centre ou cas d'oracle).
var goods_delay_ticks := 0
## Chantier prioritaire : passe en tete de la file (`ConstructionQueue`).
var priority := false
var staffed := false
var active := true
var level := ResidenceContent.STARTING_LEVEL
var wood := 0


## Operationnel ET actif : le filtre de chaque phase de production.
## Un batiment en chantier ou au repos ne compte pas.
func is_active() -> bool:
	return status == "operational" and active


## Actif ET dote — ce qu'une phase de production entend par « ce poste
## travaille ». Le repos faute d'outil n'en fait pas partie : un poste au
## repos reste dote.
func is_working() -> bool:
	return is_active() and staffed


## Les batiments qui mettent de la nourriture dans le grenier. Le filet du
## Centre et le commerce de l'atelier n'en sont pas.
static func is_food_post(building_type: String) -> bool:
	return (
		building_type == "farm"
		or building_type == "gatheringHut"
		or building_type == "huntingCamp"
	)


## Compte les batiments operationnels et actifs d'un type. `where` est un
## filtre optionnel (une case ou un etat a lui) ; un `Callable` vide ne
## filtre rien.
static func count_active_of_type(
	buildings: Dictionary,
	building_type: String,
	where: Callable = Callable(),
) -> int:
	var count := 0
	for building: Building in buildings.values():
		if building.type != building_type or not building.is_active():
			continue
		if where.is_valid() and not where.call(building):
			continue
		count += 1
	return count


## Cree un batiment neuf. Un chantier prend `construction_ticks + 1` (le
## portage) et nait `underConstruction` ; un type sans chantier nait
## `operational`. Un type inconnu rend `null` avec une erreur (l'ancien code
## leve une exception).
static func create_building(
	building_id: String,
	building_type: String,
	cell_x: int,
	cell_y: int,
) -> Building:
	if not BuildingCatalog.has_type(building_type):
		push_error("type de batiment inconnu : %s" % building_type)
		return null
	var definition: Dictionary = BuildingCatalog.definition(building_type)
	var construction_ticks := int(definition["construction_ticks"])
	var work := 0
	if construction_ticks > 0:
		work = construction_ticks + _MATERIAL_DELIVERY_TICKS
	var building := Building.new()
	building.id = building_id
	building.type = building_type
	building.x = cell_x
	building.y = cell_y
	building.status = "underConstruction" if work > 0 else "operational"
	building.construction_ticks_left = work
	return building
