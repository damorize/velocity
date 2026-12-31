@tool
extends StaticBody2D

# Futószalag: a rajta állót viszi magával. A játékos move_and_slide()-ja
# mozgó talajként kezeli, ezért a player.gd-ben nem kell róla tudni.
# A bal felső sarka a node helye, így rácsra igazítva illik a pályához.

enum Direction { LEFT, RIGHT }

const TILE := 32
const TEXTURE := preload("res://assets/palya/elemek/futoszalag.png")
const ROLLERS := preload("res://assets/palya/elemek/futoszalag_gorgo.png")
const ARROW := preload("res://assets/palya/elemek/futoszalag_nyil.png")

# A képek négyszer olyan részletesek, mint a pálya pixelei.
const TEXTURE_SCALE := 4.0
const ROLLER_SIZE := 15.0
const ROLLER_FRAMES := 4
const ARROW_SIZE := Vector2(10, 14)
# Ennyi pixelenként van egy bordája a szalagnak.
const RIB_DISTANCE := 8
const RIB_TOP_COLOR := Color("b3b9ea")
const RIB_BOTTOM_COLOR := Color("7a82bd")

## Merre viszi a játékost.
@export var direction := Direction.RIGHT:
	set(value):
		direction = value
		update_belt()

## Pixel másodpercenként. A játékos 300-zal fut: minél közelebb van hozzá,
## annál nehezebb szembe futni vele.
@export_range(0.0, 290.0, 5.0) var speed := 180.0:
	set(value):
		speed = value
		update_belt()

## A szalag hossza csempében.
@export_range(1, 100, 1, "or_greater") var length_in_tiles := 3:
	set(value):
		length_in_tiles = maxi(value, 1)
		update_belt()

var offset := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	add_to_group("ground_block")
	# A levágott sarkai mögé föld kell, ha a talajba van süllyesztve.
	add_to_group("ground_block_cut")


func _ready() -> void:
	update_belt()


func _process(delta: float) -> void:
	# A szerkesztőben áll, a nyilak mutatják az irányt.
	if Engine.is_editor_hint():
		return

	offset += (speed if direction == Direction.RIGHT else -speed) * delta
	queue_redraw()


func update_belt() -> void:
	if not is_node_ready():
		return

	var side := 1.0 if direction == Direction.RIGHT else -1.0
	# Megdöntve is a szalag mentén visz.
	constant_linear_velocity = Vector2(side * speed, 0.0).rotated(global_rotation)

	# Saját alakzat, hogy a szalagok ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(length_in_tiles * TILE, TILE)
	collision_shape.shape = rectangle
	collision_shape.position = rectangle.size / 2.0
	queue_redraw()


func _draw() -> void:
	for i in length_in_tiles:
		draw_texture_rect_region(
			TEXTURE,
			Rect2(i * TILE, 0, TILE, TILE),
			Rect2(
				get_cell(i) * TILE * TEXTURE_SCALE, 0,
				TILE * TEXTURE_SCALE, TILE * TEXTURE_SCALE
			)
		)

	draw_ribs()
	draw_rollers()
	draw_arrows()


# Melyik kép kell: bal vég, közép, jobb vég, vagy egyetlen csempe.
func get_cell(index: int) -> int:
	if length_in_tiles == 1:
		return 3
	if index == 0:
		return 0
	if index == length_in_tiles - 1:
		return 2
	return 1


# Melyik cellákat foglalja el, a bal felső sarokhoz képest (talaj.gd).
func get_ground_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []

	for x in length_in_tiles:
		cells.append(Vector2i(x, 0))

	return cells


# Felül a haladás irányába mennek, alul visszafelé.
func draw_ribs() -> void:
	var length := length_in_tiles * TILE
	var top := fposmod(offset, RIB_DISTANCE)
	var bottom := fposmod(-offset, RIB_DISTANCE)

	for x in range(0, length, RIB_DISTANCE):
		if x + top >= 7.0 and x + top <= length - 9.0:
			draw_rect(Rect2(x + top, 2.0, 2.0, 1.6), RIB_TOP_COLOR)
		if x + bottom >= 7.0 and x + bottom <= length - 9.0:
			draw_rect(Rect2(x + bottom, 28.4, 2.0, 1.6), RIB_BOTTOM_COLOR)


func draw_rollers() -> void:
	var frame := posmod(int(floor(offset / 3.0)), ROLLER_FRAMES)
	var margin := (TILE - ROLLER_SIZE) / 2.0
	var cell := ROLLER_SIZE * TEXTURE_SCALE

	for i in length_in_tiles:
		draw_texture_rect_region(
			ROLLERS,
			Rect2(i * TILE + margin, margin, ROLLER_SIZE, ROLLER_SIZE),
			Rect2(frame * cell, 0, cell, cell)
		)


# Arany nyilak a görgők között. Egy csempénél nincs köztük hely.
func draw_arrows() -> void:
	var side := 1.0 if direction == Direction.RIGHT else -1.0

	for i in range(1, length_in_tiles):
		draw_set_transform(Vector2(i * TILE, TILE / 2.0), 0.0, Vector2(side, 1.0))
		draw_texture_rect(ARROW, Rect2(-ARROW_SIZE / 2.0, ARROW_SIZE), false)

	draw_set_transform(Vector2.ZERO)
