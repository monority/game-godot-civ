class_name CameraRig
extends RefCounted
## Pose d'une camera d'orbite autour de la carte : cible au sol, lacet,
## pente et distance. Calcul pur, sans entree ni nœud : `apply(camera)` ecrit
## la pose dans une Camera3D. La cible reste bornee a la carte.

const MIN_PITCH := 0.15
const MAX_PITCH := PI / 2.05
const MIN_DISTANCE := 6.0
const MAX_DISTANCE := 70.0
const ROTATE_SPEED := 0.005
const ZOOM_STEP := 0.1
const PAN_SCALE := 0.0016
const MOVE_SPEED := 0.9
## Cadrage initial (meme vue que la scene precedente : 27 au-dessus, 21
## devant le centre).
const HEIGHT := 27.0
const DEPTH := 21.0

var target := Vector3.ZERO
var yaw := 0.0
var pitch := atan2(DEPTH, HEIGHT)
var distance := sqrt(HEIGHT * HEIGHT + DEPTH * DEPTH)
var world_width := 0.0
var world_height := 0.0


## Pose de depart, cadree sur la carte : cible au centre du plateau.
static func for_world(world: World) -> CameraRig:
	var rig := CameraRig.new()
	rig.world_width = float(world.width)
	rig.world_height = float(world.height)
	rig.reset()
	return rig


## Revient au cadrage de depart sur la carte courante.
func reset() -> void:
	target = Vector3(world_width * 0.5, 0.0, world_height * 0.5)
	yaw = 0.0
	pitch = atan2(DEPTH, HEIGHT)
	distance = sqrt(HEIGHT * HEIGHT + DEPTH * DEPTH)
	_clamp_target()


## Transform de la camera : position autour de la cible et regard vers elle.
func transform() -> Transform3D:
	var horizontal := distance * sin(pitch)
	var origin := target + Vector3(
		horizontal * sin(yaw),
		distance * cos(pitch),
		horizontal * cos(yaw),
	)
	var forward := (target - origin).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	return Transform3D(Basis(right, up, -forward), origin)


func apply(camera: Camera3D) -> void:
	camera.transform = transform()


## Glisser pour tourner : lacet libre, pente bornee.
func orbit(drag_x: float, drag_y: float) -> void:
	yaw -= drag_x * ROTATE_SPEED
	pitch = clampf(pitch - drag_y * ROTATE_SPEED, MIN_PITCH, MAX_PITCH)


## Molette : un cran positif rapproche de 10 %, un cran negatif eloigne ;
## la distance reste bornee.
func zoom(steps: int) -> void:
	var direction := -1.0 if steps > 0 else 1.0
	for _index in range(absi(steps)):
		distance = clampf(distance * (1.0 + direction * ZOOM_STEP), MIN_DISTANCE, MAX_DISTANCE)


## Deplacement au sol (touches) : `right` et `forward` dans le repere de
## l'ecran, proportionnel a la distance pour garder le meme rythme.
func move_ground(right: float, forward: float, delta: float) -> void:
	var amount := distance * MOVE_SPEED * delta
	var right_axis := Vector3(cos(yaw), 0.0, -sin(yaw))
	var forward_axis := Vector3(-sin(yaw), 0.0, -cos(yaw))
	target += (right_axis * right + forward_axis * forward) * amount
	_clamp_target()


## Glisser avec le bouton du milieu : meme geste que `orbit.ts`.
func pan_drag(drag_x: float, drag_y: float) -> void:
	var scale := distance * PAN_SCALE
	var sin_yaw := sin(yaw)
	var cos_yaw := cos(yaw)
	target.x -= (drag_x * cos_yaw - drag_y * sin_yaw) * scale
	target.z -= (-drag_x * sin_yaw - drag_y * cos_yaw) * scale
	_clamp_target()


func _clamp_target() -> void:
	target.x = clampf(target.x, 0.0, world_width)
	target.z = clampf(target.z, 0.0, world_height)
	target.y = 0.0
