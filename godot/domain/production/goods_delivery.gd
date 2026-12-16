class_name GoodsDelivery
extends RefCounted
## Portage de l'eau et de la nourriture recoltee jusqu'au stock central,
## age 1 (nouvelle mecanique Godot). Un poste eloigne du Centre n'ajoute plus
## au stock le tick de production : la charge part en colis et arrive apres
## `Building.goods_delay_ticks` ticks. Un poste voisin du Centre (delai 0)
## livre le jour meme, comme avant.

## Envoie une charge : directe dans le stock si le poste n'a pas de delai,
## sinon en colis depuis la case du poste.
static func send(state: GameState, kind: String, amount: int, building: Building) -> void:
	if amount <= 0:
		return
	var delay := building.goods_delay_ticks
	if delay <= 0:
		deposit(state, kind, amount)
		return
	var shipment := GoodsShipment.new()
	shipment.kind = kind
	shipment.amount = amount
	shipment.x = building.x
	shipment.y = building.y
	shipment.ticks_left = delay
	state.shipments.append(shipment)


## Les colis avancent d'un tick ; ceux qui arrivent entrent dans le stock.
## Rend la quantite livree ce tick.
static func advance_shipments(state: GameState) -> int:
	var arrived := 0
	var remaining: Array[GoodsShipment] = []
	for shipment in state.shipments:
		shipment.ticks_left -= 1
		if shipment.ticks_left <= 0:
			deposit(state, shipment.kind, shipment.amount)
			arrived += shipment.amount
		else:
			remaining.append(shipment)
	state.shipments = remaining
	return arrived


static func deposit(state: GameState, kind: String, amount: int) -> void:
	if kind == "water":
		state.resources.add_water(amount)
	else:
		state.resources.add_food(amount)
