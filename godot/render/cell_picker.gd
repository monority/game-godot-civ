class_name CellPicker
extends RefCounted
## Selection de case a la souris : un rayon part de la camera, touche le sol
## y = 0, puis la case est verifiee dans les bornes du monde. Calcul pur : la
## taille de vue est passee en parametre, sans viewport. La camera n'est pas
## portee par un parent deplace (la scene principale est a l'origine).

const NO_CELL := Vector2i(-1, -1)


## Case sous le point d'ecran, ou `NO_CELL` si le rayon ne touche pas la
## carte (au-dela du sol, hors bornes, au-dessus de l'horizon).
static func pick_cell(
	camera: Camera3D,
	screen_pos: Vector2,
	view_size: Vector2,
	world: World,
) -> Vector2i:
	if camera == null or world == null or view_size.x <= 0.0 or view_size.y <= 0.0:
		return NO_CELL
	var ndc := Vector2(
		screen_pos.x / view_size.x * 2.0 - 1.0,
		1.0 - screen_pos.y / view_size.y * 2.0,
	)
	var half_fov := deg_to_rad(camera.fov) * 0.5
	var aspect := view_size.x / view_size.y
	var local_dir := Vector3(
		ndc.x * tan(half_fov) * aspect,
		ndc.y * tan(half_fov),
		-1.0,
	).normalized()
	var origin := camera.transform.origin
	var direction := (camera.transform.basis * local_dir).normalized()
	if direction.y >= -0.0001:
		return NO_CELL
	var t := -origin.y / direction.y
	if t <= 0.0:
		return NO_CELL
	var hit := origin + direction * t
	var x := floori(hit.x)
	var y := floori(hit.z)
	if not world.in_bounds(x, y):
		return NO_CELL
	return Vector2i(x, y)


## Point d'ecran d'un point du sol, pour les tests (inverse du rayon).
static func project_point(
	camera: Camera3D,
	point: Vector3,
	view_size: Vector2,
) -> Vector2:
	var local := camera.transform.affine_inverse() * point
	var half_fov := deg_to_rad(camera.fov) * 0.5
	var aspect := view_size.x / view_size.y
	var factor := tan(half_fov)
	var ndc_x := local.x / -local.z / (factor * aspect)
	var ndc_y := local.y / -local.z / factor
	return Vector2(
		(ndc_x * 0.5 + 0.5) * view_size.x,
		(0.5 - ndc_y * 0.5) * view_size.y,
	)
