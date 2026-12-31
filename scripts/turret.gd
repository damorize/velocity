extends Node2D

const BULLET := preload("res://Scenes/turret_lovedek.tscn")

@export_group("Vision")
## Ilyen messzire lát el (pixel).
@export_range(32.0, 3000.0, 1.0) var view_distance: float = 320.0
## A látószöge fokban, a talapzattal ellentétes irányba nézve. 360 = körbe lát.
@export_range(10.0, 360.0, 1.0) var view_angle: float = 360.0

@export_group("Shooting")
## Ennyi másodpercig céloz (kijelöli a játékost), mielőtt először lő.
@export_range(0.05, 10.0, 0.05) var lock_time: float = 0.7
## Ennyi másodperc telik el két lövés között.
@export_range(0.1, 30.0, 0.05) var fire_interval: float = 1.2
## A lövedék sebessége (pixel / másodperc).
@export_range(50.0, 2000.0, 10.0) var bullet_speed: float = 350.0

const BARREL_LENGTH := 13.0
const TURN_SPEED := 10.0
const RECOIL := 3.0
const RECOIL_SPEED := 20.0

const COLOR_LOCKING := Color("ffc45a")
const COLOR_LOCKED := Color("e0406f")

enum State { IDLE, LOCKING, SHOOTING }

var state := State.IDLE
var timer := 0.0
var target: CharacterBody2D = null
var recoil := 0.0

@onready var head: Node2D = $Head
@onready var head_sprite: Sprite2D = $Head/Sprite2D
# Külön csomópont, hogy a kijelölés ne forduljon el a toronnyal együtt.
@onready var marker: Node2D = $Marker


func _ready() -> void:
	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	marker.top_level = true
	marker.global_transform = Transform2D.IDENTITY
	marker.draw.connect(draw_marker)
	head.rotation = -PI / 2.0


func _physics_process(delta: float) -> void:
	var aim_point = find_visible_point()

	if aim_point == null:
		lose_target(delta)
	else:
		track_target(aim_point, delta)

	recoil = move_toward(recoil, 0.0, RECOIL_SPEED * delta)
	head_sprite.position.x = -recoil
	# Balra célozva se legyen fejjel lefelé.
	head_sprite.flip_v = cos(head.global_rotation) < 0.0
	# Célzás közben világít a lencse.
	head_sprite.frame = 0 if state == State.IDLE else 1

	marker.queue_redraw()


func lose_target(delta: float) -> void:
	state = State.IDLE
	target = null
	head.rotation = rotate_toward(head.rotation, -PI / 2.0, TURN_SPEED * 0.3 * delta)


func track_target(aim_point: Vector2, delta: float) -> void:
	var wanted := (aim_point - head.global_position).angle()
	head.global_rotation = rotate_toward(
		head.global_rotation, wanted, TURN_SPEED * delta
	)

	if state == State.IDLE:
		state = State.LOCKING
		timer = lock_time

	timer -= delta

	# Csak akkor lő, ha már tényleg a játékos felé néz.
	if timer <= 0.0 and absf(angle_difference(head.global_rotation, wanted)) < 0.05:
		state = State.SHOOTING
		timer = fire_interval
		shoot(head.global_position.distance_to(aim_point))


func shoot(distance: float) -> void:
	var direction := Vector2.from_angle(head.global_rotation)
	var bullet := BULLET.instantiate()

	bullet.velocity = direction * bullet_speed
	get_parent().add_child(bullet)
	bullet.global_position = (
		head.global_position + direction * minf(BARREL_LENGTH, distance)
	)
	bullet.reset_physics_interpolation()

	recoil = RECOIL


# A játékos egy olyan pontja, amit fal nem takar, vagy null, ha nem látja.
func find_visible_point() -> Variant:
	for player in get_tree().get_nodes_in_group("player"):
		if not player is CharacterBody2D or player.is_dead:
			continue

		var hitbox := get_hitbox(player)
		var center := hitbox.get_center()

		# Közép, fej, láb: elég, ha az egyik kilátszik a fal mögül.
		for point: Vector2 in [
			center,
			Vector2(center.x, hitbox.position.y + 2.0),
			Vector2(center.x, hitbox.end.y - 2.0),
		]:
			if can_see(point, player):
				target = player
				return point

	return null


func can_see(point: Vector2, player: CharacterBody2D) -> bool:
	var to_point := point - head.global_position

	if to_point.length() > view_distance:
		return false

	var forward := Vector2.UP.rotated(global_rotation)

	if absf(forward.angle_to(to_point)) > deg_to_rad(view_angle) / 2.0:
		return false

	var query := PhysicsRayQueryParameters2D.create(head.global_position, point)
	query.exclude = [player.get_rid()]

	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func get_hitbox(player: CharacterBody2D) -> Rect2:
	var shape: CollisionShape2D = player.collision_shape
	var size: Vector2 = shape.shape.get_rect().size

	return Rect2(shape.global_position - size / 2.0, size)


# Célkereszt sarkok a játékos körül. Célzás közben rászűkülnek.
func draw_marker() -> void:
	if state == State.IDLE or not is_instance_valid(target):
		return

	var is_locked := state == State.SHOOTING
	var progress := 1.0 if is_locked else 1.0 - clampf(timer / lock_time, 0.0, 1.0)
	var color := COLOR_LOCKED if is_locked else COLOR_LOCKING
	var center := get_hitbox(target).get_center().round()
	var half := (Vector2(14.0, 22.0) + Vector2.ONE * 14.0 * (1.0 - progress)).round()

	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := center + half * Vector2(x, y)
			marker.draw_rect(
				Rect2(corner, Vector2(-x * 6.0, -y * 2.0)).abs(), color
			)
			marker.draw_rect(
				Rect2(corner, Vector2(-x * 2.0, -y * 6.0)).abs(), color
			)
