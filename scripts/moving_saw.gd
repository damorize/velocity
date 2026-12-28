
extends Area2D

@export_group("Movement")
@export var movement_direction: Vector2 = Vector2.RIGHT
@export var movement_distance: float = 200.0
@export var movement_speed: float = 120.0

@export_group("Visual")
@export var rotation_speed: float = 5.0

var start_position: Vector2
var target_position: Vector2
var direction_sign: float = 1.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready():
	start_position = global_position

	if movement_direction.length() == 0:
		movement_direction = Vector2.RIGHT

	movement_direction = movement_direction.normalized()

	target_position = start_position + movement_direction * movement_distance

	body_entered.connect(_on_body_entered)


func _physics_process(delta):
	# Mozgás oda-vissza
	global_position = global_position.move_toward(
		target_position,
		movement_speed * delta
	)

	if global_position.distance_to(target_position) < 1.0:
		direction_sign *= -1.0

		target_position = (
			start_position
			+ movement_direction * movement_distance * direction_sign
		)

	# Fűrész forgatása
	if sprite.texture != null:
		sprite.rotation += rotation_speed * delta


func _on_body_entered(body: Node2D):
	if body.has_method("die"):
		body.call("die")
