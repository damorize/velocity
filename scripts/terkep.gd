@tool
extends Node3D

# A pályaválasztó 3D térképe: az út, a rajta járó karakter és a kamera.
# A táj részei (Taj), a helyek (Helyek) és az út (Ut) külön node-ok, így
# egymástól függetlenül mozgathatók és cserélhetők.

## Ilyen messze vannak egymástól az út kövei.
@export var stone_spacing := 0.27:
	set(value):
		stone_spacing = maxf(value, 0.05)
		queue_stones()
## A helyek körül ennyi marad szabadon.
@export var spot_gap := 0.5
@export var open_stone: Mesh
@export var closed_stone: Mesh

@export_group("Karakter és kamera")
@export var walk_speed := 4.2
## A kamera helye és a nézett pont a karakterhez képest.
@export var camera_offset := Vector3(2.9, 12.5, 10.95)
@export var look_offset := Vector3(2.9, -0.3, -0.6)
## Ennyi idő alatt közelít rá megnyitáskor a teljes térképről.
@export var zoom_time := 1.1

@onready var road: Path3D = $Ut
@onready var spots_root: Node3D = $Helyek
@onready var walker: AnimatedSprite3D = $Karakter
@onready var camera: Camera3D = $Kamera
@onready var open_stones: MultiMeshInstance3D = $KovekNyitva
@onready var closed_stones: MultiMeshInstance3D = $KovekZarva

# Az út szerinti sorrendben.
var spots: Array[Node3D] = []
var target := 0
var walked := 0.0
var zoom := 0.0
var focus := Vector3.ZERO

@onready var overview := camera.transform

var are_stones_queued := false


func _ready() -> void:
	sort_spots()
	build_stones()

	if Engine.is_editor_hint():
		road.curve_changed.connect(queue_stones)
		set_process(false)


# Az úton elfoglalt helyük dönti el a sorrendet, nem a node-ok sorrendje.
func sort_spots() -> void:
	spots.assign(spots_root.get_children())
	spots.sort_custom(
		func(a: Node3D, b: Node3D) -> bool: return get_offset(a) < get_offset(b)
	)


func get_offset(spot: Node3D) -> float:
	return road.curve.get_closest_offset(road.to_local(spot.global_position))


func queue_stones() -> void:
	if not is_node_ready() or are_stones_queued:
		return

	are_stones_queued = true
	await get_tree().process_frame
	are_stones_queued = false
	sort_spots()
	build_stones()


# Az utolsó játszható pályáig világít az út, utána még halvány.
func build_stones() -> void:
	var open: Array[Vector3] = []
	var closed: Array[Vector3] = []
	var open_until := 0.0

	for spot in spots:
		if spot.is_playable():
			open_until = maxf(open_until, get_offset(spot))

	var length := road.curve.get_baked_length()
	var count := int(length / stone_spacing)

	for i in count:
		var offset := (i + 0.5) * length / count
		var point := road.transform * road.curve.sample_baked(offset)

		if is_near_spot(point):
			continue

		if offset < open_until:
			open.append(point)
		else:
			closed.append(point)

	fill_stones(open_stones, open, open_stone)
	fill_stones(closed_stones, closed, closed_stone)


func is_near_spot(point: Vector3) -> bool:
	for spot in spots:
		var spot_point := spots_root.transform * spot.position

		if Vector2(point.x, point.z).distance_to(Vector2(spot_point.x, spot_point.z)) < spot_gap:
			return true

	return false


func fill_stones(
	stones: MultiMeshInstance3D, points: Array[Vector3], stone: Mesh
) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = stone
	multimesh.instance_count = points.size()

	for i in points.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))

	stones.multimesh = multimesh


# Odateszi a karaktert, séta nélkül, és a teljes térképről indítja a kamerát.
func start_at(index: int) -> void:
	select(index)
	walked = get_offset(spots[target])
	zoom = 0.0
	update_walker(0.0)
	focus = walker.position
	update_camera()


func select(index: int) -> void:
	target = index

	for i in spots.size():
		spots[i].is_selected = i == target


func _process(delta: float) -> void:
	var goal := get_offset(spots[target])
	var before := walked
	# Messzebbre gyorsabban fut, hogy sose kelljen sokat várni rá.
	var speed := walk_speed * maxf(1.0, absf(goal - walked) / 3.0)
	walked = move_toward(walked, goal, speed * delta)
	update_walker(walked - before)

	zoom = move_toward(zoom, 1.0, delta / zoom_time)
	focus = focus.lerp(walker.position, 1.0 - exp(-6.0 * delta))
	update_camera()


func update_walker(step: float) -> void:
	walker.position = road.transform * road.curve.sample_baked(walked)
	walker.play("idle" if is_zero_approx(step) else "run")

	if not is_zero_approx(step):
		var ahead := road.transform * road.curve.sample_baked(walked + signf(step) * 0.1)
		var side := ahead.x - walker.position.x

		if absf(side) > 0.01:
			walker.flip_h = side < 0.0


func update_camera() -> void:
	var close := Transform3D(Basis.IDENTITY, focus + camera_offset).looking_at(
		focus + look_offset
	)
	camera.transform = overview.interpolate_with(close, smoothstep(0.0, 1.0, zoom))


# A térképet mutató kép melyik pontján látszik a hely (0-1 között).
func get_screen_position(spot: Node3D) -> Vector2:
	var size := Vector2(get_viewport().size)

	return camera.unproject_position(spot.global_position) / size
