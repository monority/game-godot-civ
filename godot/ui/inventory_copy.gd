class_name InventoryCopy
extends RefCounted
## Textes du panneau Inventaire (age 1) : stock global, resume des habitants,
## activites des habitants actifs et contenu des batiments. Aucune regle ici :
## les valeurs viennent de `ColonyInventory`, `InfoCopy` et des constantes des
## modules de regles.

const HEADER_VILLAGERS := "Habitants"
const HEADER_BUILDINGS := "Bâtiments"
const EMPTY_VILLAGERS := "Aucun habitant en activité."
const EMPTY_BUILDINGS := "Aucun bâtiment."

const ROLE_LABELS: Dictionary = {
	"gatheringHut": "Cueilleur",
	"huntingCamp": "Chasseur",
	"lumberCamp": "Bûcheron",
	"quarry": "Carrier",
	"well": "Porteur d'eau",
	"waterSource": "Porteur d'eau",
}

const KIND_LABELS: Dictionary = {
	"food": "nourriture",
	"water": "eau",
	"wood": "bois",
	"stone": "pierre",
	"planks": "planches",
}

const PHASE_LABELS: Dictionary = {
	"to_work": "va au gisement",
	"harvest": "récolte",
	"return": "rentre au poste",
}


## « Stock : nourriture 12/20 · eau 0/10 · bois 40/40 · pierre 3/40 · herbes 5 ».
static func stock_line(state: GameState) -> String:
	var values := ColonyInventory.stock(state)
	var cap := int(values["material_capacity"])
	return "Stock : nourriture %d/%d · eau %d/%d · bois %d/%d · pierre %d/%d · herbes %d" % [
		int(values["food"]), int(values["food_capacity"]),
		int(values["water"]), int(values["water_capacity"]),
		int(values["wood"]), cap,
		int(values["stone"]), cap,
		int(values["herbs"]),
	]


## « Habitants : 4 · lits : 4 · postes tenus : 1 · manœuvres : 1 · chauffage : 0 ».
static func summary_line(state: GameState) -> String:
	var values := ColonyInventory.summary(state)
	return "Habitants : %d · lits : %d · postes tenus : %d · manœuvres : %d · chauffage : %d" % [
		int(values["population"]),
		int(values["beds"]),
		int(values["workers"]),
		int(values["manoeuvres"]),
		int(values["heating_carriers"]),
	]


## Ligne d'un habitant actif selon son role.
static func villager_line(row: Dictionary) -> String:
	match str(row.get("role", "")):
		"worker":
			return _worker_line(row)
		"manoeuvre":
			return _manoeuvre_line(row)
		"heating":
			return _heating_line(row)
		"fire":
			return _fire_carrier_line(row)
		"shipment":
			return _shipment_line(row)
	return ""


static func _worker_line(row: Dictionary) -> String:
	var role := str(ROLE_LABELS.get(str(row["type"]), "Habitant"))
	var phase := str(row["phase"])
	var place := str(PHASE_LABELS.get(phase, phase))
	if bool(row.get("delivery", false)):
		if phase == WorkCycles.PHASE_TO_WORK:
			place = "va au poste"
		elif phase == WorkCycles.PHASE_RETURN:
			place = "rentre au Centre"
	elif bool(row.get("waiting", false)):
		place = "attend au gisement (stock plein)"
	return "%s — %s · %s" % [role, place, _load_label(row)]


static func _load_label(row: Dictionary) -> String:
	var load := int(row["load"])
	if load <= 0:
		return "sac vide"
	var kind := str(row["kind"])
	var herbs := int(row.get("carry_herbs", 0))
	if kind == "food" and herbs > 0:
		var food := int(row.get("carry_food", 0))
		return "%d nourriture + %d %s" % [food, herbs, _plural(herbs, "herbe", "herbes")]
	return "%d/%d %s" % [
		load, int(row["capacity"]), str(KIND_LABELS.get(kind, kind)),
	]


static func _manoeuvre_line(row: Dictionary) -> String:
	var site := "%s (%d,%d)" % [str(row["name"]), int(row["x"]), int(row["y"])]
	if bool(row["waiting"]):
		return "Manœuvre — attend des matériaux pour %s" % site
	if bool(row["travel"]):
		var load := str(row["load"])
		if load == "":
			return "Manœuvre — part chercher des matériaux pour %s" % site
		var kind := str(KIND_LABELS.get(load, load))
		return "Manœuvre — porte une charge de %s vers %s" % [kind, site]
	return "Manœuvre — construit %s" % site


static func _heating_line(row: Dictionary) -> String:
	var count := int(row["count"])
	return "Chauffage : %d %s de bois vers les maisons" % [
		count, _plural(count, "porteur", "porteurs"),
	]


static func _fire_carrier_line(row: Dictionary) -> String:
	var count := int(row["count"])
	return "Feu de camp : %d %s de bois" % [
		count, _plural(count, "porteur", "porteurs"),
	]


static func _shipment_line(row: Dictionary) -> String:
	var kind := str(KIND_LABELS.get(str(row["kind"]), str(row["kind"])))
	return "Colis (%d,%d) — %d %s vers le Centre (%s)" % [
		int(row["x"]), int(row["y"]), int(row["amount"]), kind,
		_ticks_rest(int(row["ticks_left"])),
	]


## Ligne d'un batiment : chantier, feu, guerisseur, maison ou poste.
static func building_line(state: GameState, row: Dictionary) -> String:
	var kind := str(row["type"])
	var head := "%s (%d,%d)" % [str(row["name"]), int(row["x"]), int(row["y"])]
	if str(row["activity"]) == Activity.UNDER_CONSTRUCTION:
		var site: Building = state.buildings.get(str(row["id"]))
		if site == null:
			return head
		var reason := Activity.UNDER_CONSTRUCTION
		return "%s — %s" % [head, InfoCopy.activity_line(state, site, reason)]
	if kind == "campfire":
		return "%s — %s" % [head, _campfire_text(row)]
	if kind == "healer":
		return "%s — %s" % [head, _healer_text(row)]
	if kind == "residence":
		return "%s — %s" % [head, _residence_text(row)]
	return "%s — %s" % [head, _post_text(row)]


static func _campfire_text(row: Dictionary) -> String:
	if not bool(row["active"]):
		return "arrêté"
	return "allumé" if bool(row["lit"]) else "éteint"


static func _healer_text(row: Dictionary) -> String:
	var activity := str(row["activity"])
	if activity != Activity.OPERATIONAL:
		if activity == Activity.INACTIVE:
			return "arrêté"
		return str(InfoCopy.ACTIVITY_LABELS.get(activity, activity))
	if bool(row["healer_ready"]):
		return "soigne avec %d herbe (+%d)" % [Healer.HERBS_PER_TREATMENT, Healer.BONUS]
	return "attend des herbes"


static func _residence_text(row: Dictionary) -> String:
	var body := "palier %d · %d lits · coffre %d/%d bois" % [
		int(row["level"]),
		int(row["beds"]),
		int(row["chest_wood"]),
		int(row["chest_capacity"]),
	]
	if not bool(row["active"]):
		return "arrêté · " + body
	return body


static func _post_text(row: Dictionary) -> String:
	if not bool(row["active"]):
		return "arrêté"
	var definition: Dictionary = BuildingCatalog.definition(str(row["type"]))
	if int(definition.get("job_capacity", 0)) <= 0:
		return "opérationnel"
	var activity := str(row["activity"])
	return str(InfoCopy.ACTIVITY_LABELS.get(activity, activity))


static func _plural(count: int, one: String, many: String) -> String:
	return one if count == 1 else many


static func _ticks_rest(count: int) -> String:
	return "1 tick restant" if count == 1 else "%d ticks restants" % count
