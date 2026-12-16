class_name WorldContent
extends RefCounted
## La carte livree — portage de `src/content/world.ts`.
##
## `SHIPPED_WORLD_CONFIG` : 24 x 24, 8 piles de bois (400), 6 de pierre (300),
## 16 terrains de cueillette (2 000) et 6 cellules de gibier (800, `kind`).
## Un gisement : { x, y, amount } ; le gibier ajoute `kind = "game"`.

const SHIPPED_WORLD_CONFIG: Dictionary = {
	seed = "nova-default",
	width = 24,
	height = 24,
	wood_deposits = [
		{x = 4, y = 4, amount = 400}, {x = 18, y = 6, amount = 400},
		{x = 12, y = 2, amount = 400}, {x = 20, y = 20, amount = 400},
		{x = 2, y = 9, amount = 400}, {x = 21, y = 4, amount = 400},
		{x = 9, y = 3, amount = 400}, {x = 22, y = 12, amount = 400},
	],
	stone_deposits = [
		{x = 7, y = 18, amount = 300}, {x = 17, y = 17, amount = 300},
		{x = 4, y = 15, amount = 300}, {x = 20, y = 10, amount = 300},
		{x = 14, y = 20, amount = 300}, {x = 1, y = 13, amount = 300},
	],
	food_deposits = [
		{x = 6, y = 6, amount = 2000}, {x = 10, y = 6, amount = 2000},
		{x = 14, y = 8, amount = 2000}, {x = 8, y = 10, amount = 2000},
		{x = 16, y = 10, amount = 2000}, {x = 12, y = 12, amount = 2000},
		{x = 6, y = 12, amount = 2000}, {x = 18, y = 14, amount = 2000},
		{x = 10, y = 16, amount = 2000}, {x = 14, y = 16, amount = 2000},
		{x = 12, y = 18, amount = 2000}, {x = 8, y = 20, amount = 2000},
		{x = 2, y = 20, amount = 2000}, {x = 22, y = 8, amount = 2000},
		{x = 2, y = 2, amount = 2000}, {x = 22, y = 22, amount = 2000},
		{x = 16, y = 4, amount = 800, kind = "game"},
		{x = 3, y = 6, amount = 800, kind = "game"},
		{x = 13, y = 6, amount = 800, kind = "game"},
		{x = 19, y = 15, amount = 800, kind = "game"},
		{x = 6, y = 17, amount = 800, kind = "game"},
		{x = 21, y = 17, amount = 800, kind = "game"},
	],
}
