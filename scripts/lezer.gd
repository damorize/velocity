extends Area2D

@export_group("Timing")
## Ennyi másodpercig van kikapcsolva két lövés között.
@export_range(0.1, 30.0, 0.05) var off_time: float = 1.5
## Ennyi másodpercig látszik a vékony célzófény a lövés előtt. Ilyenkor még nem öl.
@export_range(0.0, 5.0, 0.05) var warning_time: float = 0.5
## Ennyi másodpercig lő.
@export_range(0.1, 30.0, 0.05) var on_time: float = 1.0
## Ennyivel később kezdi az első kört. Több lézernél ezzel lehet eltolni az ütemet.
@export_range(0.0, 30.0, 0.05) var start_delay: float = 0.0

@export_group("Beam")
## Legfeljebb ennyi pixel messzire lő, ha nem ér falat.
@export_range(32.0, 5000.0, 1.0) var max_range: float = 2000.0

# Innen indul a sugár, a jelenet közepéhez képest. Alaphelyzetben felfelé lő.
const MUZZLE := Vector2(0.0, 5.0)
# A hitbox kicsit keskenyebb, mint a látható sugár.
const HITBOX_WIDTH := 6.0
const FLICKER_TIME := 0.05

const IMPACT := preload("res://assets/palya/elemek/lezer_becsapodas.png")
const IMPACT_SIZE := Vector2(32, 16)

const COLOR_GLOW := Color("e0406f38")
const COLOR_OUTER := Color("8f1f4d")
const COLOR_MIDDLE := Color("e0406f")
const COLOR_CORE := Color("ffe3ea")

enum State { OFF, WARNING, FIRING }

var state := State.OFF
var timer := 0.0
var beam_length := 0.0
var flicker := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	# A játékos dash közben erről a csoportról ismeri fel.
	add_to_group("thin_hazard")
	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	body_entered.connect(hit_body)

	# Saját példány, mert a hossza lézerenként változik.
	collision_shape.shape = collision_shape.shape.duplicate()
	collision_shape.disabled = true

	timer = off_time + start_delay


func _physics_process(delta: float) -> void:
	timer -= delta
	flicker += delta

	if timer <= 0.0:
		match state:
			State.OFF:
				change_state(State.WARNING, warning_time)
			State.WARNING:
				change_state(State.FIRING, on_time)
			State.FIRING:
				change_state(State.OFF, off_time)

	if state != State.OFF:
		beam_length = get_wall_distance()

	update_hitbox()
	queue_redraw()


func change_state(new_state: State, duration: float) -> void:
	state = new_state
	# A túllógó időt átvisszük, hogy a lézerek ne csússzanak el egymáshoz képest.
	timer += duration
	# A kép második kockáján világít a lencse.
	sprite.frame = 0 if state == State.OFF else 1


# Milyen messze van az első fal. A játékoson átmegy a sugár.
func get_wall_distance() -> float:
	var query := PhysicsRayQueryParameters2D.create(
		to_global(MUZZLE),
		to_global(MUZZLE + Vector2.UP * max_range)
	)

	for player in get_tree().get_nodes_in_group("player"):
		if player is CollisionObject2D:
			query.exclude += [player.get_rid()]

	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		return max_range

	return MUZZLE.distance_to(to_local(hit.position))


func update_hitbox() -> void:
	var is_deadly := state == State.FIRING and beam_length >= 1.0

	if is_deadly:
		collision_shape.shape.size = Vector2(HITBOX_WIDTH, beam_length)
		collision_shape.position = MUZZLE + Vector2.UP * beam_length / 2.0

	collision_shape.disabled = not is_deadly


func _draw() -> void:
	var is_bright := int(flicker / FLICKER_TIME) % 2 == 0

	match state:
		State.WARNING:
			# Villogó, szaggatott célzófény.
			if is_bright:
				draw_dashes()

		State.FIRING:
			draw_beam(13.0 if is_bright else 11.0, COLOR_GLOW)
			draw_beam(9.0 if is_bright else 8.0, COLOR_GLOW)
			draw_beam(6.0, COLOR_OUTER)
			draw_beam(4.4, COLOR_MIDDLE)
			draw_beam(2.0, COLOR_CORE)
			draw_impact(is_bright)


func draw_beam(width: float, color: Color) -> void:
	draw_rect(
		Rect2(-width / 2.0, MUZZLE.y - beam_length, width, beam_length),
		color
	)


func draw_dashes() -> void:
	var distance := 0.0

	while distance < beam_length:
		var dash := minf(4.0, beam_length - distance)
		draw_rect(
			Rect2(-1.0, MUZZLE.y - distance - dash, 2.0, dash),
			COLOR_MIDDLE
		)
		distance += 8.0


# Szikrák ott, ahol a sugár a falat éri.
func draw_impact(is_bright: bool) -> void:
	if beam_length >= max_range:
		return

	var size := IMPACT_SIZE * (1.0 if is_bright else 0.85)
	var end := MUZZLE.y - beam_length
	draw_texture_rect(IMPACT, Rect2(Vector2(-size.x / 2.0, end), size), false)


func hit_body(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
