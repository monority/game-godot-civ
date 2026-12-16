extends "res://tests/test_case.gd"
## Garde du rythme (Step215) : l'horloge, la saison et les pentes des jauges
## sont chiffrees en secondes reelles a 1×. Un changement de tick, de vitesse
## ou de pente doit dire combien de temps le joueur attend.

const SECONDS_PER_SEASON := 60.0
const SECONDS_PER_YEAR := 240.0


func test_clock_and_seasons_are_slow_at_one_x() -> void:
	check(is_equal_approx(RunClock.TICKS_PER_SECOND, 0.5), "0,5 tick/s a 1x")
	var season_seconds := float(SeasonContent.SEASON_LENGTH_TICKS) / RunClock.TICKS_PER_SECOND
	var year_seconds := season_seconds * float(SeasonContent.SEASONS.size())
	check(is_equal_approx(season_seconds, SECONDS_PER_SEASON), "saison de 60 s a 1x")
	check(is_equal_approx(year_seconds, SECONDS_PER_YEAR), "annee de 240 s a 1x")
	var state := GameOpening.build(
		OpeningContent.DEFAULT_CENTER_CELL.x, OpeningContent.DEFAULT_CENTER_CELL.y
	)
	var clock := RunClock.new()
	check(not clock.advance(state, 1.5), "moins de 2 s : aucun tick")
	check(clock.advance(state, 0.5), "2 s : un tick")
	equal(state.tick, 1, "un tick apres 2 s a 1x")


func test_gauges_move_slowly_at_one_x() -> void:
	var rules := Rules.resolve()
	check(rules != null, "regles resolues")
	if rules == null:
		return
	var tick_seconds := 1.0 / RunClock.TICKS_PER_SECOND
	var satisfaction_seconds := (
		float(100 - rules.satisfaction.discontent_threshold)
		/ float(rules.satisfaction.decay_per_tick)
		* tick_seconds
	)
	check(is_equal_approx(satisfaction_seconds, 100.0), "satisfaction 100 -> 50 en 100 s")
	var departure_seconds := float(rules.satisfaction.departure_ticks) * tick_seconds
	check(is_equal_approx(departure_seconds, 180.0), "depart apres 180 s sous 50")
	var crisis_seconds := (
		float(rules.water.pressure_max)
		/ float(rules.water.pressure_gain_at_blackout)
		* tick_seconds
	)
	check(is_equal_approx(crisis_seconds, 200.0), "pression 0 -> 100 en 200 s")
	var satisfaction_rate := float(rules.satisfaction.decay_per_tick) * RunClock.TICKS_PER_SECOND
	var pressure_rate := float(rules.water.pressure_gain_at_blackout) * RunClock.TICKS_PER_SECOND
	check(is_equal_approx(satisfaction_rate, 0.5), "0,5 point de satisfaction par seconde")
	check(is_equal_approx(pressure_rate, 0.5), "0,5 point de pression par seconde")
