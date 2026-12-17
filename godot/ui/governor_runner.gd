class_name GovernorRunner
extends RefCounted
## Branchement du gouverneur sur la partie : allume / eteint, joue un tour
## apres chaque tick et rend la ligne a afficher. Separe de `main.gd` pour
## garder la scene sous 300 lignes.

var governor := Governor.new()
var enabled := false
var last_result: Dictionary = {}


## Bascule marche / arret ; rend le message joueur a afficher. Un etat malade
## refuse l'allumage et laisse le gouverneur eteint.
func toggle(state: GameState) -> String:
	enabled = not enabled
	if not enabled:
		return ActionCopy.governor_off_line()
	var problems := GameAudit.check(state)
	if not problems.is_empty():
		enabled = false
		return ActionCopy.governor_audit_line(problems[0])
	return ActionCopy.governor_on_line()


## Joue un tour quand le gouverneur est actif ; rend la ligne de l'action
## posee, ou "" si rien n'a change (inactif, aucun manque).
func step(state: GameState) -> String:
	if not enabled:
		return ""
	var result := governor.play_turn(state)
	last_result = result
	if not bool(result["ok"]):
		enabled = false
		return ActionCopy.governor_audit_line(str(result["reason"]))
	if str(result["action"]) == "idle":
		return ""
	return ActionCopy.governor_action_line(result)
