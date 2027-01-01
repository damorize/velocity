extends StaticBody2D

@export_group("Disappearing")
## Ennyi másodperc telik el a rálépés és az eltűnés között.
@export_range(0.05, 10.0, 0.05) var disappear_delay: float = 0.5
## Ennyi másodpercig marad eltűnve.
@export_range(0.05, 30.0, 0.05) var respawn_time: float = 2.0
## Villogás és eltűnés helyett remeg, majd lezuhan (omladozó híd).
@export var crumbles := false

const BLINK_TIME := 0.1
const FADE_IN_TIME := 0.15
const SHAKE_DISTANCE := 1.2
const FALL_TIME := 0.45
const FALL_DISTANCE := 90.0

enum State { SOLID, WARNING, HIDDEN }

var state := State.SOLID
var timer := 0.0

var fall_tween: Tween

@onready var sprite: Sprite2D = $Sprite2D
@onready var sprite_position := sprite.position
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var player_detector: Area2D = $PlayerDetector


func _ready() -> void:
	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")


func _physics_process(delta: float) -> void:
	match state:
		State.SOLID:
			if is_player_standing_on():
				state = State.WARNING
				timer = disappear_delay

		State.WARNING:
			timer -= delta

			show_warning()

			if timer <= 0.0:
				disappear()

		State.HIDDEN:
			timer -= delta

			# Amíg a játékos a helyén van, nem jelenik meg benne.
			if timer <= 0.0 and not is_player_in_area():
				reappear()


# Villogás vagy remegés, hogy a játékos lássa, mi következik.
func show_warning() -> void:
	if crumbles:
		sprite.position = sprite_position + Vector2(
			randf_range(-SHAKE_DISTANCE, SHAKE_DISTANCE),
			randf_range(-SHAKE_DISTANCE, SHAKE_DISTANCE) * 0.5
		)
		return

	var dimmed := int(timer / BLINK_TIME) % 2 == 0
	sprite.modulate.a = 0.4 if dimmed else 1.0


func disappear() -> void:
	state = State.HIDDEN
	timer = respawn_time

	if crumbles:
		fall_down()
	else:
		sprite.visible = false

	collision_shape.set_deferred("disabled", true)


# Csak a kép zuhan, a platform a helyén marad kikapcsolva.
func fall_down() -> void:
	fall_tween = create_tween().set_parallel()
	fall_tween.tween_property(
		sprite, "position:y", sprite_position.y + FALL_DISTANCE, FALL_TIME
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.tween_property(
		sprite, "rotation", randf_range(-0.6, 0.6), FALL_TIME
	)
	fall_tween.tween_property(sprite, "modulate:a", 0.0, FALL_TIME)


func reappear() -> void:
	if fall_tween != null:
		fall_tween.kill()

	sprite.position = sprite_position
	sprite.rotation = 0.0
	state = State.SOLID
	collision_shape.set_deferred("disabled", false)
	sprite.visible = true
	sprite.modulate.a = 0.0
	create_tween().tween_property(sprite, "modulate:a", 1.0, FADE_IN_TIME)


func is_player_in_area() -> bool:
	for body in player_detector.get_overlapping_bodies():
		if body.is_in_group("player"):
			return true

	return false


# Csak akkor igaz, ha a játékos tényleg a platformon áll,
# nem pedig alulról ugrik át rajta.
func is_player_standing_on() -> bool:
	for body in player_detector.get_overlapping_bodies():
		if not body.is_in_group("player") or not body is CharacterBody2D:
			continue

		if not body.is_on_floor():
			continue

		var collision := KinematicCollision2D.new()

		if (
			body.test_move(body.global_transform, Vector2(0, 2), collision)
			and collision.get_collider() == self
		):
			return true

	return false
