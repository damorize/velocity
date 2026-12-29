@tool
extends StaticBody2D

# Jégblokk: a játékos megcsúszik rajta, a falán pedig gyorsan lecsúszik.
# A csúszást a player.gd intézi, az "ice" csoportról ismeri fel a jeget.
# A blokk bal felső sarka a node helye, így rácsra igazítva illik a pályához.

const TILE := 32
const TEXTURE := preload("res://assets/jeg.png")
const FROST_HEIGHT := 10
const OUTLINE := Color("2f6f9e")

## A blokk mérete csempében (szélesség, magasság).
@export var size_in_tiles := Vector2i.ONE:
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)

		if is_node_ready():
			update_size()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("ice")
	update_size()


func update_size() -> void:
	# Saját alakzat, hogy a blokkok ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_in_tiles * TILE
	collision_shape.shape = rectangle
	collision_shape.position = rectangle.size / 2.0
	queue_redraw()


func _draw() -> void:
	var tile_size := Vector2(TILE, TILE)

	for y in size_in_tiles.y:
		for x in size_in_tiles.x:
			draw_texture_rect_region(
				TEXTURE,
				Rect2(Vector2(x, y) * TILE, tile_size),
				Rect2(Vector2.ZERO, tile_size)
			)

	var full := Vector2(size_in_tiles * TILE)
	draw_rect(Rect2(0, 0, 1, full.y), OUTLINE)
	draw_rect(Rect2(full.x - 1, 0, 1, full.y), OUTLINE)
	draw_rect(Rect2(0, full.y - 1, full.x, 1), OUTLINE)

	# Havas felső perem.
	for x in size_in_tiles.x:
		draw_texture_rect_region(
			TEXTURE,
			Rect2(x * TILE, 0, TILE, FROST_HEIGHT),
			Rect2(0, TILE, TILE, FROST_HEIGHT)
		)
