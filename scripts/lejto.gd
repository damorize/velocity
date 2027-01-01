@tool
extends StaticBody2D

# Lejtő a pálya földjéből és füvéből. A node helye a befoglaló téglalap
# bal felső sarka, így rácsra igazítva illik a csempékhez.

enum Direction { DOWN_RIGHT, DOWN_LEFT }

const Tema := preload("res://scripts/palya_tema.gd")
const TILE := 32
# A sík talaj csempéi, ezeket dönti meg a lejtő. Ekkora részük kell belőlük.
const SURFACE_TILES := [1, 48, 49, 50]
const SURFACE_HEIGHT := 24.0
# A föld belsejének csempéi, nagy lejtő alá.
const INSIDE_TILES := [0, 0, 0, 51, 52, 53, 54, 55, 56]

# A jégblokk képei, a jeges lejtő ezekből készül.
const ICE := preload("res://assets/palya/elemek/jeg_csempe.png")
const FROST := preload("res://assets/palya/elemek/jeg_dertakaro.png")
const FROST_HEIGHT := 13.0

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

## Csúszós jég borítja: lefelé egyre gyorsabban csúszik rajta a játékos.
@export var icy := false:
	set(value):
		icy = value
		queue_redraw()

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	add_to_group("ground_block")


func _ready() -> void:
	# A player.gd erről ismeri fel a jeget.
	if icy:
		add_to_group("ice")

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


# Melyik cellákba ér bele a föld, a bal felső sarokhoz képest (talaj.gd).
func get_ground_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var slope := float(size_in_tiles.y) / size_in_tiles.x

	for x in size_in_tiles.x:
		var from_top := x if direction == Direction.DOWN_RIGHT else size_in_tiles.x - 1 - x

		for y in range(floori(from_top * slope + 0.001), size_in_tiles.y):
			cells.append(Vector2i(x, y))

	return cells


# A sík talaj csempéi a lejtő mentén megdöntve, alattuk a föld belseje.
func _draw() -> void:
	var look := Tema.get_look(self)
	var size := Vector2(size_in_tiles * TILE)
	var is_right := direction == Direction.DOWN_RIGHT
	var start := 0.0 if is_right else size.y
	var steepness := size.y / size.x * (1.0 if is_right else -1.0)

	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0 if is_right else size.x, 0.0), size, Vector2(0.0, size.y)
	]), Tema.DEEP_COLORS[look])

	draw_inside(look)

	for i in size_in_tiles.x:
		var region := Tema.get_region(SURFACE_TILES[absi(hash(i)) % SURFACE_TILES.size()])
		region.size.y = SURFACE_HEIGHT * Tema.SHEET_TILE / TILE
		draw_set_transform_matrix(Transform2D(
			Vector2(1.0, steepness), Vector2(0.0, 1.0),
			Vector2(i * TILE, start + i * TILE * steepness)
		))

		if icy:
			draw_ice_piece()
			continue

		draw_texture_rect_region(
			Tema.SHEETS[look], Rect2(0, 0, TILE, SURFACE_HEIGHT), region,
			Color.WHITE, false, true
		)

	draw_set_transform_matrix(Transform2D.IDENTITY)

	if icy:
		# A jégréteg alja.
		var bottom := Vector2(0.0, SURFACE_HEIGHT)
		draw_line(
			Vector2(0.0, start) + bottom, Vector2(size.x, size.y - start) + bottom,
			Tema.INK, Tema.OUTLINE_WIDTH, true
		)

	# A döntés elvékonyítaná a körvonalat, ezért külön húzzuk meg.
	var inset := Vector2(steepness, -1.0).normalized() * -Tema.OUTLINE_WIDTH / 2.0
	draw_line(
		Vector2(0.0, start) + inset, Vector2(size.x, size.y - start) + inset,
		Tema.INK, Tema.OUTLINE_WIDTH, true
	)


# Egy csempényi jég, a tetején dérrel. A hívó már megdöntötte a rajzolást.
func draw_ice_piece() -> void:
	draw_texture_rect_region(
		ICE, Rect2(0, 0, TILE, SURFACE_HEIGHT),
		Rect2(0, 0, ICE.get_width(), ICE.get_height() * SURFACE_HEIGHT / TILE)
	)
	draw_texture_rect(FROST, Rect2(0, 0, TILE, FROST_HEIGHT), false)


# A teljes egészében a felszín alatt lévő csempék kőmintája.
func draw_inside(look: int) -> void:
	var slope := float(size_in_tiles.y) / size_in_tiles.x

	for x in size_in_tiles.x:
		var from_top := x if direction == Direction.DOWN_RIGHT else size_in_tiles.x - 1 - x
		# A felszín rétege alatt kezdődik, hogy ne lógjon ki alóla.
		var first := ceili((from_top + 1) * slope + 0.001)

		for y in range(first, size_in_tiles.y):
			var tile: int = INSIDE_TILES[
				absi(hash(Vector2i(x, y))) % INSIDE_TILES.size()
			]
			draw_texture_rect_region(
				Tema.SHEETS[look], Rect2(x * TILE, y * TILE, TILE, TILE),
				Tema.get_region(tile)
			)
