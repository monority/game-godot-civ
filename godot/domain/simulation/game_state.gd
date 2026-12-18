class_name GameState
extends RefCounted
## Etat minimal de la partie — l'age 1 pour l'instant. Il grandit avec les
## lots : chaque module y ajoute le champ qu'il possede reellement (stocks,
## population, technologies...). Les fonctions lisent ce que ce type expose.

## Horloge de simulation, en ticks.
var tick := 0
## Age courant de la colonie (1 = age de la Fondation).
var age := ProgressionContent.STARTING_AGE
## Regles resolues de la partie (difficulte `standard`).
var rules := Rules.new()
var world: World
## Population de la colonie (habitants).
var population := 0
## Stocks de la colonie (`ResourceStock`).
var resources := ResourceStock.new()
## Part fractionnaire de la derniere perte de nourriture, dans [0, 1).
var food_spoil_carry := 0.0
## Batiments par identifiant (`Building`).
var buildings := {}
## Routes par identifiant (`Road`).
var roads := {}
## Gisements finis par cle de case (`Deposit`).
var wood_deposits := {}
var stone_deposits := {}
var food_deposits := {}
## Charges d'eau ou de nourriture en route vers le stock (`GoodsShipment`).
var shipments: Array[GoodsShipment] = []
## Cycles de travail des postes de gisement (Godot seul, hors snapshots).
var worker_cycles: Dictionary = {}
## Trajets des porteurs de bois vers les feux de camp (`FireSupply.Trip`),
## par identifiant de feu (hors snapshots).
var fire_trips: Dictionary = {}
## Vrai en partie reelle : les cycles debitent les gisements et creditent
## les stocks au retour. Faux pour les oracles TS et leurs lois.
var work_cycles_take_stock := false
## Vrai en partie reelle : un manoeuvre prend les materiaux d'un chantier au
## Centre et les porte jusqu'a l'arrivee. Faux pour les oracles TS.
var site_materials_carried := false
## Pollution globale, 0 a 100.
var pollution := 0
## Jauge de pression hydrique, 0 a 100.
var water_pressure := 0
## Ticks consecutifs au maximum de pression, 0 a 10.
var water_crisis_ticks := 0
## Reserve hydrique engagee (bande grave).
var water_reserve_latched := false
## Satisfaction de la colonie, 0 a 100.
var satisfaction := 100
## Feux de camp qui ont brule ce tick (0 a 2), lu par la satisfaction.
var campfire_lit := 0
## Herbes rares recoltees, livrees directement au stock (hors snapshots TS).
var herbs := 0
## Guerisseur qui a soigne ce tick (0 ou 1), lu par la satisfaction.
var healer_treated := 0
## Part des unites de cueillette transformees en herbes rares ; 0 desactive
## la regle Godot seule (utilise par la comparaison aux oracles TS).
var gather_rare_rate := AgeOneContent.RARE_GATHER_RATE
## Ticks consecutifs dans la bande de satisfaction courante.
var satisfaction_palier_ticks := 0
## Ticks consecutifs sous le seuil de mecontentement.
var mecontentement_ticks := 0
## Technologies etudiees (identifiants du catalogue).
var researched_techs: Array[String] = []
## Postes au repos faute d'outil ce tick (derive, jamais sauvegarde).
var resting_workplaces := {}
## L'usure des outils est active (a partir de l'age 3).
var wear_enabled := true
## Prochains identifiants deterministes (`building-N` / `road-N`).
var building_counter := 1
var road_counter := 1
