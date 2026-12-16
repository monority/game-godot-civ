class_name Deposits
extends RefCounted
## Gisements finis — portage de `src/domain/world/deposits.ts`.
## Un gisement par cle de case, capables additionnees sur une meme case.
## L'extraction et la repousse drainent les quatre voisines orthogonales dans
## l'ordre canonique (y puis x).

## Source d'extraction : une case et la part qu'elle peut prendre ce tick.
class Source:
	extends RefCounted

	var x := 0
	var y := 0
	var share := 0


## Normalise des semis en dictionnaire cle de case -> `Deposit` : les semis de
## la meme case s'additionnent ; un gibier recoit son aire d'origine (la cle).
## Rend {} avec une erreur sur un montant negatif (l'ancien code leve).
static func normalize(seeds: Array) -> Dictionary:
	var deposits := {}
	for seed in seeds:
		var amount := int(seed.get("amount", 0))
		if amount < 0:
			push_error("montant de gisement invalide : %d" % amount)
			return {}
		_merge_seed(deposits, seed, amount)
	return deposits


## Capacites par cellule (sommees comme `normalize`), pour la migration.
static func capacities(seeds: Array) -> Dictionary:
	var capacities := {}
	for seed in seeds:
		var key := Cells.cell_key(int(seed["x"]), int(seed["y"]))
		capacities[key] = int(capacities.get(key, 0)) + int(seed.get("amount", 0))
	return capacities


## Ajoute des semis a une carte existante (addition par case, nature
## conservee, aire d'origine d'un gibier posee a la cle).
static func add_seeds(deposits: Dictionary, seeds: Array) -> void:
	var normalized := normalize(seeds)
	for key in normalized:
		var seed: Deposit = normalized[key]
		var existing: Deposit = deposits.get(key)
		deposits[key] = _merged(existing, key, seed.kind, seed.remaining, seed.capacity)


## Repousse jusqu'a `amount` sur les gisements adjacents a (x, y), cle
## canonique la plus basse d'abord ; ceux au plafond sont sautes.
static func regrow_adjacent(deposits: Dictionary, x: int, y: int, amount: int) -> int:
	var keys := _adjacent_keys(deposits, x, y, func(deposit: Deposit) -> bool:
		return deposit.remaining < deposit.capacity)
	var grown := 0
	for key in keys:
		if grown >= amount:
			break
		var deposit: Deposit = deposits[key]
		var room := mini(deposit.capacity - deposit.remaining, amount - grown)
		deposit.remaining += room
		grown += room
	return grown


## Vrai quand la case porte un gisement avec du stock.
static func has_deposit_at(deposits: Dictionary, x: int, y: int) -> bool:
	var deposit: Deposit = deposits.get(Cells.cell_key(x, y))
	return deposit != null and deposit.remaining > 0


## Draine chaque source dans l'ordre donne, plafonnee par ce qu'elle atteint.
static func extract_from_sources(deposits: Dictionary, sources: Array) -> int:
	var taken := 0
	for source: Source in sources:
		taken += extract_adjacent(deposits, source.x, source.y, source.share)
	return taken


## Draine jusqu'a `amount` sur les gisements adjacents a (x, y), cle
## canonique la plus basse d'abord. Rend ce qui a ete extrait.
static func extract_adjacent(deposits: Dictionary, x: int, y: int, amount: int) -> int:
	var keys := _adjacent_keys(deposits, x, y, func(deposit: Deposit) -> bool:
		return deposit.remaining > 0)
	var taken := 0
	for key in keys:
		if taken >= amount:
			break
		var deposit: Deposit = deposits[key]
		var drain := mini(deposit.remaining, amount - taken)
		deposit.remaining -= drain
		taken += drain
	return taken


## Les voisines orthogonales qui portent un gisement accepte par `wanted`,
## dans l'ordre canonique.
static func _adjacent_keys(
	deposits: Dictionary,
	x: int,
	y: int,
	wanted: Callable,
) -> Array[String]:
	var keys: Array[String] = []
	for cell in Cells.orthogonal_neighbors(x, y):
		var key := Cells.cell_key(cell.x, cell.y)
		var deposit: Deposit = deposits.get(key)
		if deposit != null and wanted.call(deposit):
			keys.append(key)
	return Cells.sorted_cell_keys(keys)


static func _merge_seed(deposits: Dictionary, seed: Dictionary, amount: int) -> void:
	var key := Cells.cell_key(int(seed["x"]), int(seed["y"]))
	var existing: Deposit = deposits.get(key)
	deposits[key] = _merged(existing, key, str(seed.get("kind", "")), amount, amount)


## Fusionne un apport dans une case : les stocks s'additionnent, la nature
## deja posee l'emporte, et un gibier garde ou recoit son aire d'origine.
static func _merged(
	existing: Deposit,
	key: String,
	kind: String,
	remaining: int,
	capacity: int,
) -> Deposit:
	var merged := Deposit.new()
	if existing != null:
		merged.remaining = existing.remaining + remaining
		merged.capacity = existing.capacity + capacity
		if existing.kind != "":
			kind = existing.kind
		if existing.home != "":
			merged.home = existing.home
	else:
		merged.remaining = remaining
		merged.capacity = capacity
	merged.kind = kind
	if kind == "game" and merged.home == "":
		merged.home = key
	return merged
