class_name ResourceStock
extends RefCounted
## Stocks de la colonie — debut du portage de `src/domain/resource/resource.ts`.
## L'argent est une tresorerie comptee, sans plafond, jamais negative ; les
## debits sont plafonnes au stock et rendent le montant vraiment pris.

var food := 0
var water := 0
var money := 0
var wood := 0
var stone := 0
var planks := 0
## Outils d'atelier (preleves par l'entretien des maisons de palier 3).
var tools := 0


## Ajoute ou retire de l'argent. Un solde negatif est ramene a 0 : un paiement
## partiel ne cree jamais de dette.
func add_money(amount: int) -> void:
	money = maxi(0, money + amount)


func add_food(amount: int) -> void:
	food = maxi(0, food + amount)


func add_water(amount: int) -> void:
	water = maxi(0, water + amount)


func add_wood(amount: int) -> void:
	wood = maxi(0, wood + amount)


func add_stone(amount: int) -> void:
	stone = maxi(0, stone + amount)


func deduct_food(amount: int) -> int:
	var taken := mini(food, amount)
	food -= taken
	return taken


func deduct_water(amount: int) -> int:
	var taken := mini(water, amount)
	water -= taken
	return taken


func deduct_money(amount: int) -> int:
	var taken := mini(money, amount)
	money -= taken
	return taken


func deduct_wood(amount: int) -> int:
	var taken := mini(wood, amount)
	wood -= taken
	return taken


func deduct_stone(amount: int) -> int:
	var taken := mini(stone, amount)
	stone -= taken
	return taken


func deduct_planks(amount: int) -> int:
	var taken := mini(planks, amount)
	planks -= taken
	return taken


func deduct_tools(amount: int) -> int:
	var taken := mini(tools, amount)
	tools -= taken
	return taken
