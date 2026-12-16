class_name ResourceStock
extends RefCounted
## Stocks de la colonie — debut du portage de `src/domain/resource/resource.ts`.
## Seuls les cinq stocks lus par `Storage` sont livres ici ; l'argent et l'or
## suivront avec leurs lots.


var food := 0
var water := 0
var wood := 0
var stone := 0
var planks := 0
