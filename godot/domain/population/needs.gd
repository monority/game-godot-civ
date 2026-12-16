class_name Needs
extends RefCounted
## Loi des besoins — portage de `src/domain/population/needs.ts` (pur, sans etat).
## Age 1 : mange, bu, un lit. Age 2 ajoute l'air, age 3 le confort.
## La cible de satisfaction est la moyenne ponderee des parts, multipliee par
## la part moyenne des trois besoins essentiels ; la chaleur d'hiver est un
## bonus additif borne.

const DISCONTENT_THRESHOLD := 50
const COMFORT_POPULATION_PER_PARK := 10
const AIR_NEED_AGE := 2
const COMFORT_NEED_AGE := 3
const _ESSENTIAL_NEED_COUNT := 3
const _WATER_WEIGHT := 2
const _BED_WEIGHT := 1
const _AIR_WEIGHT := 2
const _COMFORT_WEIGHT := 1


## Ce que le tick a mesure, et ce que le village possede.
class Inputs:
	extends RefCounted

	var population := 0
	var fed := 0
	var served := 0
	var beds := 0
	var parks := 0
	var air_ok := true
	var age := 1
	var comfort_population_per_park := 10
	## Part des maisons chaudes, ou `null` hors saison de chauffe.
	var warmth: Variant = null
	var warmth_bonus := 0
	## Bonus additif du feu de camp (0..12 a l'age 1).
	var fire_bonus := 0
	## Bonus additif du guerisseur (0 ou 6 a l'age 1).
	var healer_bonus := 0


static func _share(provided: int, population: int) -> float:
	if population == 0:
		return 1.0
	return minf(1.0, float(provided) / float(population))


## Parts des besoins ouverts par l'age, avec leur poids.
static func _need_shares(inputs: Inputs) -> Array:
	var shares: Array = [
		{"share": _share(inputs.fed, inputs.population), "weight": 0},
		{"share": _share(inputs.served, inputs.population), "weight": _WATER_WEIGHT},
		{"share": _share(inputs.beds, inputs.population), "weight": _BED_WEIGHT},
	]
	if inputs.age >= AIR_NEED_AGE:
		shares.append({"share": 1.0 if inputs.air_ok else 0.0, "weight": _AIR_WEIGHT})
	if inputs.age >= COMFORT_NEED_AGE:
		shares.append({
			"share": _share(inputs.comfort_population_per_park * inputs.parks, inputs.population),
			"weight": _COMFORT_WEIGHT,
		})
	var others := 0
	for index in range(1, shares.size()):
		others += int(shares[index]["weight"])
	shares[0]["weight"] = others + 1
	return shares


static func _essential_factor(shares: Array) -> float:
	var total := 0.0
	for index in range(mini(_ESSENTIAL_NEED_COUNT, shares.size())):
		total += float(shares[index]["share"])
	return total / float(_ESSENTIAL_NEED_COUNT)


## Cible de la jauge, en pourcentage entier 0-100.
static func satisfaction_target(inputs: Inputs) -> int:
	if inputs.population == 0:
		return 100
	var shares := _need_shares(inputs)
	var weight := 0.0
	var served := 0.0
	for need in shares:
		weight += float(need["weight"])
		served += float(need["share"]) * float(need["weight"])
	var base := ((100.0 * served) / weight) * _essential_factor(shares)
	var warmth := 0.0
	if inputs.warmth != null:
		warmth = minf(1.0, maxf(0.0, float(inputs.warmth)))
	var bonus := (
		float(maxi(0, inputs.warmth_bonus)) * warmth
		+ float(maxi(0, inputs.fire_bonus))
		+ float(maxi(0, inputs.healer_bonus))
	)
	return mini(100, roundi(base + bonus))
