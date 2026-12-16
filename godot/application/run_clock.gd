class_name RunClock
extends RefCounted
## Horloge de la partie : vitesse (0 = pause, 1, 2, 4), accumulateur en ticks.
## `advance` fait avancer l'etat du nombre de ticks ecoules ; elle ne touche
## ni l'interface ni le decor.

## Ticks de simulation par seconde a la vitesse 1× : 0,5 tick/s, soit un tick
## toutes les 2 s (Step215 : rythme lent demande par le proprietaire).
const TICKS_PER_SECOND := 0.5

var speed := 1
var resume_speed := 1
var accumulator := 0.0


## Regle la vitesse ; une valeur negative revient a 1×. La pause garde la
## derniere vitesse pour la reprise.
func set_speed(value: int) -> void:
	speed = value if value >= 0 else 1
	if speed > 0:
		resume_speed = speed
	accumulator = 0.0


## Bascule pause/reprise et rend la vitesse appliquee.
func toggle_pause() -> int:
	set_speed(0 if speed > 0 else resume_speed)
	return speed


## Avance la simulation ; rend vrai si au moins un tick est passe.
func advance(state: GameState, delta: float) -> bool:
	if speed <= 0:
		return false
	accumulator += delta * TICKS_PER_SECOND * float(speed)
	var advanced := false
	while accumulator >= 1.0:
		accumulator -= 1.0
		Simulation.step_simulation(state)
		advanced = true
	return advanced
