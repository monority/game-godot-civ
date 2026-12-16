class_name Deposit
extends RefCounted
## Un gisement fini sur une case — un bois, une pierre, une cueillette ou un
## troupeau. Il ne disparait jamais : l'epuisement met `remaining` a 0 et
## l'entree reste.

var remaining := 0
## Plafond de repousse : le montant seme a l'origine.
var capacity := 0
## Nature d'un terrain de nourriture : "" (absence = cueillette), "forage" ou
## "game". Le bois et la pierre ne portent jamais de nature.
var kind := ""
## Aire d'origine d'un troupeau mobile ; "" = la case courante.
var home := ""


## Forme comparable a l'oracle : les champs optionnels vides sont omis.
func to_dict() -> Dictionary:
	var data := {"remaining": remaining, "capacity": capacity}
	if kind != "":
		data["kind"] = kind
	if home != "":
		data["home"] = home
	return data
