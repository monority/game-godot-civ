class_name Water
extends RefCounted
## Loi de l'eau — portage adapte de `src/domain/water/water.ts`.
## Les puits produisent avant que les colons boivent : la base du tick est le
## stock rempli par la production, pas le reste apres la boisson. Chaque
## fonction lit `Rules.water` ; la difficulte garde ses valeurs.

## Une unite d'eau sert un coloniste. Constante de production dans l'ancien
## code ; elle rejoindra `Production` avec son lot.
const WATER_PER_SERVED_COLONIST_PER_TICK := 1


## Colons servis ce tick : min(stock + production, population).
static func served(stock: int, production_per_tick: int, population: int) -> int:
	var available := stock + production_per_tick
	var servable := floori(float(available) / float(WATER_PER_SERVED_COLONIST_PER_TICK))
	return mini(servable, population)


## Solde de presentation B = production - besoin. Ignore le stock expres.
static func balance_per_tick(production_per_tick: int, population: int) -> int:
	return production_per_tick - population * WATER_PER_SERVED_COLONIST_PER_TICK


## Couverture 0-1. Aucun besoin : rien ne manque.
static func coverage(served_count: int, need: int) -> float:
	if need == 0:
		return 1.0
	return float(served_count) / float(need)


## Une penurie est grave sous 75 % du besoin (test en entiers : 75 % exact
## reste leger).
static func is_severe_shortage(served_count: int, need: int) -> bool:
	return need > 0 and 4 * served_count < 3 * need


## Etat hydrique : "balanced" (besoin nul ou servi), "light" ou "severe".
static func state(served_count: int, need: int) -> String:
	if need == 0 or served_count >= need:
		return "balanced"
	if is_severe_shortage(served_count, need):
		return "severe"
	return "light"


## Points de pression gagnes ce tick quand la penurie est grave : au prorata
## de la gravite, au moins 1.
static func pressure_gain(served_count: int, need: int, rules: Rules) -> int:
	if not is_severe_shortage(served_count, need):
		return 0
	var severity := float(3 * need - 4 * served_count) / float(3 * need)
	var gain := roundi(float(rules.water.pressure_gain_at_blackout) * severity)
	return maxi(1, gain)


## Pression du tick suivant : monte pendant une penurie grave, tient pendant
## une penurie legere, retombe quand la couverture revient en entier. Bornee
## a [0, pressure_max].
static func update_pressure(current: int, served_count: int, need: int, rules: Rules) -> int:
	var water_rules := rules.water
	var held := mini(water_rules.pressure_max, maxi(0, roundi(float(current))))
	var condition := state(served_count, need)
	if condition == "balanced":
		return maxi(0, held - water_rules.pressure_recovery_per_tick)
	if condition == "light":
		return held
	return mini(water_rules.pressure_max, held + pressure_gain(served_count, need, rules))


## La bande grave commence a 75 % du plafond, teste en entiers.
static func is_grave_pressure(pressure: int, rules: Rules) -> bool:
	return 4 * pressure >= 3 * rules.water.pressure_max


## Facture d'eau d'urgence : 1 argent par coloniste non servi, a partir de la
## bande grave. Zero sous le seuil, zero si personne n'a soif.
static func emergency_cost(pressure: int, unserved: int, rules: Rules) -> int:
	if not is_grave_pressure(pressure, rules):
		return 0
	return maxi(0, unserved)


## Bande de la jauge : "normal", "tension", "crisis", "grave" ou "critical".
## Fractions du plafond de la partie : 25 %, 50 %, 75 %, 100 %.
static func pressure_level(pressure: int, rules: Rules) -> String:
	var maximum := rules.water.pressure_max
	if pressure >= maximum:
		return "critical"
	if is_grave_pressure(pressure, rules):
		return "grave"
	if 2 * pressure >= maximum:
		return "crisis"
	if 4 * pressure >= maximum:
		return "tension"
	return "normal"


## Compteur de crise du tick suivant : avance tant que la pression est au
## plafond, remis a zero sinon. Plafonne a `crisis_max_ticks`.
static func next_crisis_ticks(crisis_ticks: int, pressure: int, rules: Rules) -> int:
	if pressure >= rules.water.pressure_max:
		return mini(rules.water.crisis_max_ticks, crisis_ticks + 1)
	return 0
