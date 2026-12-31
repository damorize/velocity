@tool
extends Area2D

# Slime: egy blokk felületére húzva ragacsossá teszi azt.
# Nincs saját teste, a játékos az alatta lévő blokkon áll. A lassítást a
# player.gd intézi, a "slime" csoportról ismeri fel.
# A node helye a felület bal széle: a blokk bal felső sarkára igazítsd.
# Falra 90 (jobb oldal) vagy -90 (bal oldal) fokkal elforgatva való.

const TILE := 32
const TEXTURE := preload("res://assets/palya/elemek/slime.png")
const CELL_SIZE := Vector2(32, 24)
# A kép négyszer olyan részletes, mint a pálya pixelei.
const TEXTURE_SCALE := 4.0
# A felület ennyivel van a kép teteje alatt.
const SURFACE_Y := 5.0
# Csak a blokkon belül érzékel, hogy a mellette állóra ne hasson.
const HITBOX_DEPTH := 6.0

const BUBBLE_TIME := 2.4
const BUBBLE_COLOR := Color("fbe6ff")

## Hány csempe hosszan fedje be a felületet.
@export_range(1, 100, 1, "or_greater") var length_in_tiles := 1:
	set(value):
		length_in_tiles = maxi(value, 1)

		if is_node_ready():
			update_size()

var time := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("slime")
	update_size()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	time += delta
	queue_redraw()


func update_size() -> void:
	# Saját alakzat, hogy a slime-ok ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(length_in_tiles * TILE, HITBOX_DEPTH)
	collision_shape.shape = rectangle
	collision_shape.position = rectangle.size / 2.0
	queue_redraw()


func _draw() -> void:
	for i in length_in_tiles:
		draw_texture_rect_region(
			TEXTURE,
			Rect2(Vector2(i * TILE, -SURFACE_Y), CELL_SIZE),
			Rect2(
				Vector2(get_cell(i) * TILE, 0) * TEXTURE_SCALE,
				CELL_SIZE * TEXTURE_SCALE
			)
		)
		draw_bubble(i)


# Bal vég, kétféle közép felváltva, jobb vég, vagy egyetlen csempe.
func get_cell(index: int) -> int:
	if length_in_tiles == 1:
		return 4
	if index == 0:
		return 0
	if index == length_in_tiles - 1:
		return 3
	return 1 + index % 2


# Csempénként egy buborék, ami megnő, majd kipukkad.
func draw_bubble(index: int) -> void:
	var phase := fposmod(time / BUBBLE_TIME + index * 0.37, 1.0)

	if phase < 0.6:
		return

	var radius := 1.0 + (phase - 0.6) * 1.8
	var x := index * TILE + 9.0 + (index * 7) % 14
	draw_circle(Vector2(x, 0.5), radius, BUBBLE_COLOR, true, -1.0, true)
