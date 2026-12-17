class_name Gathering
extends RefCounted
## Recolte de la cueillette et de la chasse — portage de la phase de
## `src/domain/production/gathering.ts`. Un poste actif et dote prend a son
## sol, par poids (voisin 1, distance 2 : 0,75), sans jamais depasser ce qui
## reste ; la terre repousse sur son battement (deux fois plus lent en hiver).


## Un poste de nourriture et son profil.
class Post:
	extends RefCounted

	var building: Building
	var profile: FoodGrounds.Profile


## Un poste qui travaille ce tick : operationnel, actif, dote, pas au repos.
static func _working_posts(state: GameState) -> Array[Post]:
	var posts: Array[Post] = []
	for building: Building in state.buildings.values():
		var profile := FoodGrounds.post_profile(building.type)
		if profile == null or not building.is_active() or not building.staffed:
			continue
		if Tools.is_resting_for_tools(state, building):
			continue
		var post := Post.new()
		post.building = building
		post.profile = profile
		posts.append(post)
	return posts


## Partage d'un budget sur des poids (pur) : le plancher partout, puis le
## reste aux plus fortes fractions, a egalite par ordre canonique.
static func _weighted_grants(budget: int, weights: Array) -> Array[int]:
	var weight_sum := 0.0
	for weight in weights:
		weight_sum += float(weight)
	var quotas: Array[float] = []
	var grants: Array[int] = []
	var granted := 0
	for weight in weights:
		var quota := float(budget) * float(weight) / weight_sum
		quotas.append(quota)
		var whole := floori(quota)
		grants.append(whole)
		granted += whole
	var left := budget - granted
	var by_remainder: Array = []
	for index in quotas.size():
		by_remainder.append({"index": index, "fraction": quotas[index] - float(floori(quotas[index]))})
	by_remainder.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if float(a["fraction"]) != float(b["fraction"]):
			return float(a["fraction"]) > float(b["fraction"])
		return int(a["index"]) < int(b["index"])
	)
	for entry in by_remainder:
		if left <= 0:
			break
		grants[int(entry["index"])] += 1
		left -= 1
	return grants


## Plan d'un poste (pur) : ce qu'il prend sur chaque case, net de ce que les
## postes precedents ont deja reserve.
static func _post_take_plan(
	state: GameState,
	post: Building,
	profile: FoodGrounds.Profile,
	reserved: Dictionary,
) -> Array:
	var cells: Array = []
	for cell in FoodGrounds.post_reach_cells(post.x, post.y, profile.reach):
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = state.food_deposits.get(key)
		var remaining := 0
		if deposit != null and FoodGrounds.ground_kind(deposit) == profile.kind:
			remaining = deposit.remaining
		remaining -= int(reserved.get(key, 0))
		if remaining > 0:
			cells.append({"x": cell.x, "y": cell.y, "distance": cell.distance, "remaining": remaining})
	var taken := {}
	var budget := profile.yield_per_tick
	while budget > 0:
		var open: Array = []
		for cell in cells:
			var key := Cells.cell_key(int(cell["x"]), int(cell["y"]))
			if int(cell["remaining"]) > int(taken.get(key, 0)):
				open.append(cell)
		if open.is_empty():
			break
		var weights: Array = []
		for cell in open:
			weights.append(1.0 if int(cell["distance"]) == 1 else profile.far_efficiency)
		var grants := _weighted_grants(budget, weights)
		var progressed := false
		for index in open.size():
			var cell: Dictionary = open[index]
			var key := Cells.cell_key(int(cell["x"]), int(cell["y"]))
			var already := int(taken.get(key, 0))
			var room := int(cell["remaining"]) - already
			var grant := mini(grants[index], room)
			if grant <= 0:
				continue
			taken[key] = already + grant
			budget -= grant
			progressed = true
		if not progressed:
			break
	var plan: Array = []
	for cell in cells:
		var key := Cells.cell_key(int(cell["x"]), int(cell["y"]))
		var amount := int(taken.get(key, 0))
		if amount > 0:
			plan.append({"x": int(cell["x"]), "y": int(cell["y"]), "amount": amount})
	return plan


## Plan complet du tick (pur) : chaque poste dans l'ordre canonique des cases,
## chacun net des reservations des precedents.
static func _post_take_plans(state: GameState) -> Array:
	var posts := _working_posts(state)
	posts.sort_custom(func(a: Post, b: Post) -> bool:
		return Cells.compare_cell_coords(
			Vector2i(a.building.x, a.building.y), Vector2i(b.building.x, b.building.y)
		) < 0
	)
	var reserved := {}
	var plans: Array = []
	for post in posts:
		var cells := _post_take_plan(state, post.building, post.profile, reserved)
		for cell in cells:
			var key := Cells.cell_key(int(cell["x"]), int(cell["y"]))
			reserved[key] = int(reserved.get(key, 0)) + int(cell["amount"])
		plans.append({"building": post.building, "cells": cells})
	return plans


## Nourriture attendue de `units` unites prelevees : la part qui n'est pas
## transformee en herbe rare (plancher), pour les lectures du gouverneur.
static func expected_food(units: int, rare_rate: float) -> int:
	return floori(float(maxi(0, units)) * (1.0 - clampf(rare_rate, 0.0, 1.0)))


## Tirage rare d'une unite prelevee a une case : meme tick, meme case et
## meme rang d'unite donnent toujours le meme resultat.
static func _is_rare(state: GameState, x: int, y: int, unit_index: int) -> bool:
	if state.gather_rare_rate <= 0.0:
		return false
	var seed := Rng.hash_string("gather:%d:%d:%d:%d" % [state.tick, x, y, unit_index])
	return Rng.new(seed).next() < state.gather_rare_rate


## Tirage rare public, partage avec les cycles de travail (`WorkStock`).
static func roll_rare(state: GameState, x: int, y: int, unit_index: int) -> bool:
	return _is_rare(state, x, y, unit_index)


## Phase de tick : les postes prennent a leur sol ; chaque unite est soit une
## herbe rare (stock direct), soit de la nourriture envoyee au grenier
## (directe si le poste est voisin du Centre, sinon par colis). Rend le total
## preleve au sol (nourriture + herbes).
static func produce_gathered_food(state: GameState) -> int:
	if state.work_cycles_take_stock:
		return 0
	var taken := 0
	var offsets := {}
	for plan in _post_take_plans(state):
		var building: Building = plan["building"]
		var post_taken := 0
		var post_food := 0
		for cell in plan["cells"]:
			var x := int(cell["x"])
			var y := int(cell["y"])
			var key := Cells.cell_key(x, y)
			var deposit: Deposit = state.food_deposits.get(key)
			if deposit == null:
				continue
			var amount := mini(int(cell["amount"]), deposit.remaining)
			if amount <= 0:
				continue
			deposit.remaining -= amount
			var offset := int(offsets.get(key, 0))
			for unit in range(amount):
				if _is_rare(state, x, y, offset + unit):
					state.herbs += 1
				else:
					post_food += 1
			offsets[key] = offset + amount
			post_taken += amount
		if post_food > 0:
			GoodsDelivery.send(state, "food", post_food, building)
		taken += post_taken
	return taken


## L'horloge du sol : chaque terrain sous son plafond gagne une unite sur le
## battement, deux fois plus lent en saison maigre ; un troupeau ne repousse
## que s'il en reste assez pour se reproduire.
static func regrow_food_grounds(state: GameState) -> int:
	var interval := (
		GatheringContent.FOOD_GROUND_WINTER_REGROWTH_TICKS
		if Season.is_lean_season(state.tick)
		else GatheringContent.FOOD_GROUND_REGROWTH_TICKS
	)
	if state.tick % interval != 0:
		return 0
	var grown := 0
	for deposit: Deposit in state.food_deposits.values():
		if deposit.remaining >= deposit.capacity:
			continue
		if FoodGrounds.ground_kind(deposit) == "game" and not _herd_reproduces(deposit):
			continue
		deposit.remaining += 1
		grown += 1
	return grown


static func _herd_reproduces(deposit: Deposit) -> bool:
	return deposit.remaining >= ceili(float(deposit.capacity) * GatheringContent.GAME_REPRODUCTION_MIN_SHARE)
