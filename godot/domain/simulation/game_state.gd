class_name GameState
extends RefCounted
## Etat minimal de la partie — l'age 1 pour l'instant. Il grandit avec les
## lots : chaque module y ajoute le champ qu'il possede reellement (stocks,
## population, technologies...). Les fonctions lisent ce que ce type expose.

## Horloge de simulation, en ticks.
var tick := 0
var world: World
## Population de la colonie (habitants).
var population := 0
## Stocks de la colonie (`ResourceStock`).
var resources := ResourceStock.new()
## Batiments par identifiant (`Building`).
var buildings := {}
## Routes par identifiant (`Road`).
var roads := {}
## Gisements finis par cle de case (`Deposit`).
var wood_deposits := {}
var stone_deposits := {}
var food_deposits := {}
