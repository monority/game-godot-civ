class_name ResourceStock
extends RefCounted
## Stocks de la colonie — debut du portage de `src/domain/resource/resource.ts`.
## L'argent est une tresorerie comptee, sans plafond, jamais negative ; les
## autres stocks seront portes avec leurs lots (les outils suivront).


var food := 0
var water := 0
var money := 0
var wood := 0
var stone := 0
var planks := 0


## Ajoute ou retire de l'argent. Un solde negatif est ramene a 0 : un paiement
## partiel ne cree jamais de dette.
func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
