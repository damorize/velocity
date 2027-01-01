@tool
extends "res://scripts/death_block.gd"

# Tüskés inda: egybefüggő, halálos sáv. A node helye a bal alsó sarka, így
# rácsra igazítva a talajon fekszik. Elforgatva falra, plafonra is jó.

const TEXTURE := preload("res://assets/palya/elemek/tuskes_inda.png")
const TILE := 32.0
# A rajznál kicsit alacsonyabb, hogy a tüskék hegye ne öljön.
const HITBOX_HEIGHT := 16.0
const HITBOX_MARGIN := 5.0

## A sáv hossza csempében.
@export_range(1, 100) var length_in_tiles := 4:
	set(value):
		length_in_tiles = value
		update_size()


func _enter_tree() -> void:
	update_size()


func update_size() -> void:
	if not is_inside_tree():
		return

	# Saját alakzat, hogy a sávok ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(
		length_in_tiles * TILE - HITBOX_MARGIN * 2.0, HITBOX_HEIGHT
	)
	var collision_shape: CollisionShape2D = $CollisionShape2D
	collision_shape.shape = rectangle
	collision_shape.position = Vector2(
		length_in_tiles * TILE / 2.0, -HITBOX_HEIGHT / 2.0
	)
	queue_redraw()


func _draw() -> void:
	for i in length_in_tiles:
		draw_texture_rect(
			TEXTURE, Rect2(i * TILE, -TILE + 3.0, TILE, TILE), false
		)
