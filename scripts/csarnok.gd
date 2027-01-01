@tool
extends Node2D

# A romok termeinek hátfala. Az ablakokon át a pálya háttere látszik.
# A node helye a fal bal felső sarka. Csak kép, nincs ütközése.

const TILE := 32
# Egy falrész ennyi csempe széles és magas.
const PART_TILES := 8

const WALL := preload("res://assets/palya/csarnok_fal.png")
const WINDOW := preload("res://assets/palya/csarnok_ablak.png")

@export var size_in_tiles := Vector2i(16, 8):
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)
		queue_redraw()

## Hányadik sorba kerüljön ablak (0 a legfelső, -1: sehova).
@export var window_row := 0:
	set(value):
		window_row = value
		queue_redraw()


func _draw() -> void:
	var end := Vector2(size_in_tiles * TILE)
	var part := float(PART_TILES * TILE)

	for row in ceili(end.y / part):
		for column in ceili(end.x / part):
			var place := Vector2(column, row) * part
			var shown := (end - place).min(Vector2.ONE * part)
			# Csak egész ablak látsszon, levágott ne.
			var has_window := row == window_row and column % 2 == 0 and shown.x == part

			draw_texture_rect_region(
				WINDOW if has_window else WALL,
				Rect2(place, shown),
				Rect2(Vector2.ZERO, shown * WALL.get_size() / part)
			)
