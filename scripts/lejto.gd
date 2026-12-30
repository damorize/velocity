@tool
extends StaticBody2D

# Lejtő a pálya földjéből és füvéből. A node helye a befoglaló téglalap
# bal felső sarka, így rácsra igazítva illik a csempékhez.

enum Direction { DOWN_RIGHT, DOWN_LEFT }

const TILE := 32
const TEXTURE := preload("res://assets/fufold.png")
# A csempék helye a képen: fű a talaj fölött, füves teteje, kő, mély föld.
const GRASS := Vector2(72, 0)
const TOP := Vector2(36, 0)
const ROCK := Vector2(36, 36)
const DEEP := Vector2(36, 72)

## Merre lejt.
@export var direction := Direction.DOWN_RIGHT:
	set(value):
		direction = value
		update_shape()

## Szélesség és magasság csempében. 50 foknál meredekebbre nem lehet
## felsétálni, vagyis a magasság ne legyen nagyobb a szélességnél.
@export var size_in_tiles := Vector2i(4, 2):
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)
		update_shape()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	update_shape()


func update_shape() -> void:
	if not is_node_ready():
		return

	var size := Vector2(size_in_tiles * TILE)
	var top := 0.0 if direction == Direction.DOWN_RIGHT else size.x

	# Saját alakzat, hogy a lejtők ne egymás méretét állítsák.
	var triangle := ConvexPolygonShape2D.new()
	triangle.points = PackedVector2Array([
		Vector2(top, 0.0), Vector2(size.x, size.y), Vector2(0.0, size.y)
	])
	collision_shape.shape = triangle
	queue_redraw()


# Egy pixel széles oszlopokból áll, mindegyik a lejtő magasságába tolva.
func _draw() -> void:
	var size := size_in_tiles * TILE

	for x in size.x:
		var part := (x + 0.5) / size.x

		if direction == Direction.DOWN_LEFT:
			part = 1.0 - part

		var surface := roundi(part * size.y)

		draw_column(GRASS, x, surface - TILE, size.y)
		draw_column(TOP, x, surface, size.y)
		draw_column(ROCK, x, surface + TILE, size.y)

		for y in range(surface + 2 * TILE, size.y, TILE):
			draw_column(DEEP, x, y, size.y)


func draw_column(cell: Vector2, x: int, y: int, bottom: int) -> void:
	var height := mini(TILE, bottom - y)

	if height <= 0:
		return

	draw_texture_rect_region(
		TEXTURE,
		Rect2(x, y, 1, height),
		Rect2(cell + Vector2(x % TILE, 0), Vector2(1, height))
	)
