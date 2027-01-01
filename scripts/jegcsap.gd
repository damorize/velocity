@tool
extends Area2D

# Zuhanó jégcsap: ha a játékos alá ér, megremeg, leesik, a földön
# összetörik, majd kis idő múlva visszanő. A hegye lógás közben is öl.
# A node helye a plafon alja, innen lóg lefelé.

enum Size { SMALL, MEDIUM, LARGE }
enum State { HANGING, SHAKING, FALLING, BROKEN }

const PICTURES := [
	preload("res://assets/palya/elemek/jegcsap_kicsi.png"),
	preload("res://assets/palya/elemek/jegcsap_kozepes.png"),
	preload("res://assets/palya/elemek/jegcsap_nagy.png"),
]
# Szélesség és hossz a pályán.
const SIZES := [Vector2(18, 40), Vector2(24, 60), Vector2(32, 88)]
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 0.25
# A rajznál kisebb, hogy csak a valódi érintés öljön.
const HITBOX_PART := Vector2(0.5, 0.88)

const GRAVITY := 1800.0
const MAX_SPEED := 640.0
const MAX_FALL := 2000.0
const SHAKE_DISTANCE := 1.5
const GROW_TIME := 0.35

const SHARD_COUNT := 9
const SHARD_TIME := 0.45
const SHARD_COLORS := [Color("bdefff"), Color("6fbdf0"), Color("ff4f78")]

@export var size := Size.MEDIUM:
	set(value):
		size = value
		update_shape()

## Ennyire oldalról indul el, ha a játékos alatta van (pixel, mindkét irányba).
@export_range(0.0, 300.0, 1.0) var trigger_distance := 44.0:
	set(value):
		trigger_distance = value
		queue_redraw()
## Ennyi ideig remeg, mielőtt leesik.
@export_range(0.05, 3.0, 0.05) var shake_time := 0.35
## Ennyi idő múlva nő vissza.
@export_range(0.4, 30.0, 0.1) var respawn_time := 2.0

var state := State.HANGING
var timer := 0.0
var fall_speed := 0.0
# Ennyit esett már, és ennyit eshet a földig.
var fallen := 0.0
var fall_limit := MAX_FALL
var shards: Array[Dictionary] = []

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	update_shape()

	if Engine.is_editor_hint():
		set_physics_process(false)
		return

	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	match state:
		State.HANGING:
			if is_player_below():
				state = State.SHAKING
				timer = shake_time

		State.SHAKING:
			timer -= delta
			queue_redraw()

			if timer <= 0.0:
				state = State.FALLING
				fall_speed = 0.0
				fall_limit = get_fall_limit()

		State.FALLING:
			fall_speed = minf(fall_speed + GRAVITY * delta, MAX_SPEED)
			fallen += fall_speed * delta
			place_hitbox()

			if fallen + SIZES[size].y >= fall_limit:
				break_apart()

		State.BROKEN:
			timer -= delta
			queue_redraw()

			if timer <= 0.0:
				state = State.HANGING
				collision_shape.set_deferred("disabled", false)


func is_player_below() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D

	if player == null or player.is_dead:
		return false

	var offset := player.global_position - global_position

	return (
		absf(offset.x) <= trigger_distance
		and offset.y > 0.0
		and offset.y < get_fall_limit()
	)


# A plafon és az alatta lévő talaj távolsága.
func get_fall_limit() -> float:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var query := PhysicsRayQueryParameters2D.create(
		global_position + Vector2(0, 4), global_position + Vector2(0, MAX_FALL),
		player.collision_mask, [player.get_rid()]
	)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	return hit.position.y - global_position.y if hit else MAX_FALL


func break_apart() -> void:
	state = State.BROKEN
	timer = respawn_time
	collision_shape.set_deferred("disabled", true)
	shards.clear()

	for i in SHARD_COUNT:
		shards.append({
			"position": Vector2(
				randf_range(-8, 8), fall_limit - randf_range(2, SIZES[size].y * 0.5)
			),
			"velocity": Vector2(randf_range(-130, 130), randf_range(-210, -50)),
			"size": randf_range(2.5, 5.0),
			"angle": randf_range(0.0, TAU),
			"color": SHARD_COLORS[i % SHARD_COLORS.size()],
		})

	fallen = 0.0
	place_hitbox()


func update_shape() -> void:
	if not is_node_ready():
		return

	# Saját alakzat, hogy a jégcsapok ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = SIZES[size] * HITBOX_PART
	collision_shape.shape = rectangle
	place_hitbox()


func place_hitbox() -> void:
	collision_shape.position = Vector2(
		0.0, fallen + SIZES[size].y * HITBOX_PART.y / 2.0
	)
	queue_redraw()


func _draw() -> void:
	if state == State.BROKEN:
		draw_shards(respawn_time - timer)

		# Az utolsó pillanatokban visszanő.
		if timer < GROW_TIME:
			draw_icicle(Vector2.ZERO, 1.0 - timer / GROW_TIME)

		return

	var offset := Vector2(0.0, fallen)

	if state == State.SHAKING:
		offset.x = sin(timer * 90.0) * SHAKE_DISTANCE

	draw_icicle(offset, 1.0)

	if Engine.is_editor_hint():
		# Ebben a sávban indul el.
		draw_line(
			Vector2(-trigger_distance, 2), Vector2(trigger_distance, 2),
			Color(1, 0.4, 0.5, 0.9), 2.0
		)


func draw_icicle(offset: Vector2, grown: float) -> void:
	var texture: Texture2D = PICTURES[size]
	draw_set_transform(offset, 0.0, Vector2.ONE * PICTURE_SCALE * grown)
	draw_texture(texture, Vector2(-texture.get_width() / 2.0, 0.0))
	draw_set_transform(Vector2.ZERO)


func draw_shards(time: float) -> void:
	if time > SHARD_TIME:
		return

	for shard in shards:
		var place: Vector2 = (
			shard.position + shard.velocity * time + Vector2(0.0, 450.0 * time * time)
		)
		var radius: float = shard.size * (1.0 - time / SHARD_TIME * 0.6)
		var points := PackedVector2Array()

		for i in 3:
			points.append(
				place + Vector2.from_angle(shard.angle + time * 9.0 + i * TAU / 3.0) * radius
			)

		draw_colored_polygon(points, shard.color)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
