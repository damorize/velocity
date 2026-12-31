extends Area2D

# Ellenőrzőpont: ha a játékos elérte, halál után innen folytatja. A stopper
# közben megy tovább. Az R és a Restart továbbra is a startra visz vissza.
# Időmérős pályára való, az állást az Idomero viszi át a halálon.

const COLOR := Color("45dcfa")
# A játékos lába a talajra kerüljön, a teste pedig a zászló elé.
const SPAWN_OFFSET := Vector2(4.0, -22.1)

var is_raised := false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if is_raised or not body.is_in_group("player") or body.is_dead:
		return

	raise_flag()
	get_tree().call_group("idomero", "reach_checkpoint", self)
	body.dust.puff(
		global_position, 14, Vector2.ZERO, COLOR, Vector2(5, 8), Vector2(90, 90)
	)


func raise_flag() -> void:
	is_raised = true
	sprite.frame = 1


func get_spawn_position() -> Vector2:
	return global_position + SPAWN_OFFSET
