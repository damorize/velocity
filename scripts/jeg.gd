@tool
extends StaticBody2D

# Jégblokk: a játékos megcsúszik rajta, a falán pedig gyorsan lecsúszik.
# A csúszást a player.gd intézi, az "ice" csoportról ismeri fel a jeget.
# A blokk bal felső sarka a node helye, így rácsra igazítva illik a pályához.

const TILE := 32
const TEXTURE := preload("res://assets/palya/elemek/jeg_csempe.png")
const FROST := preload("res://assets/palya/elemek/jeg_dertakaro.png")
const FROST_HEIGHT := 13.0
const OUTLINE := Color("0a0b1a")
const OUTLINE_WIDTH := 2.0

## A blokk mérete csempében (szélesség, magasság).
@export var size_in_tiles := Vector2i.ONE:
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)

		if is_node_ready():
			update_size()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	add_to_group("ground_block")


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


# Melyik cellákat foglalja el, a bal felső sarokhoz képest (talaj.gd).
func get_ground_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []

	for y in size_in_tiles.y:
		for x in size_in_tiles.x:
			cells.append(Vector2i(x, y))

	return cells


func _draw() -> void:
	var tile_size := Vector2(TILE, TILE)

	for cell in get_ground_cells():
		draw_texture_rect(TEXTURE, Rect2(Vector2(cell) * TILE, tile_size), false)

	# Havas felső perem.
	for x in size_in_tiles.x:
		draw_texture_rect(FROST, Rect2(x * TILE, 0, TILE, FROST_HEIGHT), false)

	var full := Rect2(Vector2.ZERO, size_in_tiles * TILE)
	draw_rect(full.grow(-OUTLINE_WIDTH / 2.0), OUTLINE, false, OUTLINE_WIDTH)
