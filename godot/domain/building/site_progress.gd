class_name SiteProgress
extends RefCounted
## Avancement d'un chantier, pour le decor. Un chantier commence par le trajet
## des materiaux (`Building.travel_ticks_left`, compte a la pose), puis par le
## travail (`Building.construction_ticks_left`, qui inclut le tick de portage
## `construction_ticks + 1`). Aucune regle de jeu ne lit ce module.


## Vrai tant que le batiment est un chantier.
static func is_site(building: Building) -> bool:
	return building.status == "underConstruction"


## Part du travail faite, de 0 (pose) a 1 (operationnel).
static func work_fraction(building: Building) -> float:
	if not is_site(building):
		return 1.0
	var definition: Dictionary = BuildingContent.DEFINITIONS.get(building.type, {})
	var build_ticks := int(definition.get("construction_ticks", 0))
	if build_ticks <= 0:
		return 1.0
	var left := maxi(0, building.construction_ticks_left)
	return clampf(1.0 - float(left) / float(build_ticks + 1), 0.0, 1.0)


## Vrai quand les materiaux sont arrives au chantier.
static func materials_arrived(building: Building) -> bool:
	return not is_site(building) or building.travel_ticks_left <= 0
