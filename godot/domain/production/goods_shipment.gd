class_name GoodsShipment
extends RefCounted
## Une charge d'eau ou de nourriture en route vers le stock central : la
## quantite, la case du poste qui l'envoie (pour le rendu) et les ticks de
## trajet restants.

## "water" ou "food".
var kind := ""
var amount := 0
var x := 0
var y := 0
var ticks_left := 0
