extends StaticBody2D

@export_group("Disappearing")
## Ennyi másodperc telik el a rálépés és az eltűnés között.
@export_range(0.05, 10.0, 0.05) var disappear_delay: float = 0.5
## Ennyi másodpercig marad eltűnve.
@export_range(0.05, 30.0, 0.05) var respawn_time: float = 2.0

const BLINK_TIME := 0.1
const FADE_IN_TIME := 0.15

enum State { SOLID, WARNING, HIDDEN }

var state := State.SOLID
var timer := 0.0

@onready var sprite: Sprite2D = $Sprite2D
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

			# Villogás, hogy a játékos lássa, mi következik.
			var dimmed := int(timer / BLINK_TIME) % 2 == 0
			sprite.modulate.a = 0.4 if dimmed else 1.0

			if timer <= 0.0:
				disappear()

		State.HIDDEN:
			timer -= delta

			# Amíg a játékos a helyén van, nem jelenik meg benne.
			if timer <= 0.0 and not is_player_in_area():
				reappear()


func disappear() -> void:
	state = State.HIDDEN
	timer = respawn_time
	sprite.visible = false
	collision_shape.set_deferred("disabled", true)


func reappear() -> void:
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
