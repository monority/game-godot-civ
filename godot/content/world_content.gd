class_name WorldContent
extends RefCounted
## La carte Godot — choisie par le proprietaire (2026-12-16) a la place de la
## carte livree TS : 24 x 24, trois massifs bloquants (nord-est, ouest,
## sud-est), la pierre a leur pied, des bois, des cueillettes et du gibier.
##
## `blocked_cells` : cases des massifs ; les obstacles tires par la graine
## s'ajoutent a la creation du monde (`World.create`).
## Un gisement : { x, y, amount } ; le gibier ajoute `kind = "game"`.

const WORLD_CONFIG: Dictionary = {
	seed = "nova-default",
	width = 24,
	height = 24,
	blocked_cells = [
		"20,0", "21,0", "22,0", "19,1", "20,1", "21,1", "20,2", "21,2", "22,2",
		"21,3", "22,3", "23,3",
		"0,9", "1,9", "0,10", "1,10", "2,10", "0,11", "1,11", "0,12", "1,12",
		"2,12",
		"16,19", "17,19", "18,19", "16,20", "17,20", "18,20", "17,21", "18,21",
		"19,21", "20,21", "18,22", "19,22", "20,22",
	],
	wood_deposits = [
		{x = 4, y = 2, amount = 400}, {x = 5, y = 2, amount = 400},
		{x = 4, y = 3, amount = 400}, {x = 17, y = 7, amount = 400},
		{x = 18, y = 8, amount = 400}, {x = 4, y = 17, amount = 400},
		{x = 14, y = 22, amount = 400}, {x = 15, y = 22, amount = 400},
	],
	stone_deposits = [
		{x = 18, y = 1, amount = 300}, {x = 19, y = 2, amount = 300},
		{x = 2, y = 9, amount = 300}, {x = 1, y = 13, amount = 300},
		{x = 15, y = 20, amount = 300}, {x = 16, y = 21, amount = 300},
	],
	food_deposits = [
		{x = 8, y = 5, amount = 2000}, {x = 11, y = 6, amount = 2000},
		{x = 14, y = 7, amount = 2000}, {x = 7, y = 9, amount = 2000},
		{x = 8, y = 11, amount = 2000}, {x = 13, y = 12, amount = 2000},
		{x = 11, y = 14, amount = 2000}, {x = 14, y = 15, amount = 2000},
		{x = 8, y = 16, amount = 2000}, {x = 12, y = 17, amount = 2000},
		{x = 9, y = 19, amount = 2000}, {x = 12, y = 20, amount = 2000},
		{x = 6, y = 14, amount = 2000}, {x = 15, y = 9, amount = 2000},
		{x = 18, y = 12, amount = 2000}, {x = 20, y = 7, amount = 2000},
		{x = 3, y = 4, amount = 800, kind = "game"},
		{x = 19, y = 8, amount = 800, kind = "game"},
		{x = 6, y = 11, amount = 800, kind = "game"},
		{x = 16, y = 13, amount = 800, kind = "game"},
		{x = 10, y = 18, amount = 800, kind = "game"},
		{x = 21, y = 15, amount = 800, kind = "game"},
	],
	## Zones de foret libre (ellipses en unites de case, arbres hors grille) :
	## le decor vegetal, sans role de logique ; les cellules de bois restent les
	## gisements de `wood_deposits`.
	forests = [
		{x = 5.0, y = 3.0, radius_x = 2.4, radius_y = 2.0, trees = 16},
		{x = 18.0, y = 8.0, radius_x = 2.0, radius_y = 2.0, trees = 12},
		{x = 4.5, y = 17.5, radius_x = 2.2, radius_y = 2.2, trees = 10},
		{x = 15.0, y = 22.0, radius_x = 2.4, radius_y = 1.4, trees = 12},
	],
}
