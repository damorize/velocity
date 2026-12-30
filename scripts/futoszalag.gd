@tool
extends StaticBody2D

# Futószalag: a rajta állót viszi magával. A játékos move_and_slide()-ja
# mozgó talajként kezeli, ezért a player.gd-ben nem kell róla tudni.
# A bal felső sarka a node helye, így rácsra igazítva illik a pályához.

enum Direction { LEFT, RIGHT }

const TILE := 32
const TEXTURE := preload("res://assets/futoszalag.png")

const ROLLER_SIZE := 14
const ROLLER_FRAMES := 4
# Ennyi pixelenként van egy bordája a szalagnak.
const RIB_DISTANCE := 8
const RIB_COLOR := Color("8a8a98")
const ARROW_COLOR := Color("f5dc3c")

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
			Rect2(get_cell(i) * TILE, 0, TILE, TILE)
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


# Felül a haladás irányába mennek, alul visszafelé.
func draw_ribs() -> void:
	var length := length_in_tiles * TILE
	var top := posmod(int(floor(offset)), RIB_DISTANCE)
	var bottom := posmod(-int(floor(offset)), RIB_DISTANCE)

	for x in range(0, length, RIB_DISTANCE):
		if x + top >= 4 and x + top <= length - 6:
			draw_rect(Rect2(x + top, 1, 2, 4), RIB_COLOR)
		if x + bottom >= 4 and x + bottom <= length - 6:
			draw_rect(Rect2(x + bottom, 27, 2, 4), RIB_COLOR)


func draw_rollers() -> void:
	var frame := posmod(int(floor(offset / 3.0)), ROLLER_FRAMES)
	var margin := (TILE - ROLLER_SIZE) / 2.0

	for i in length_in_tiles:
		draw_texture_rect_region(
			TEXTURE,
			Rect2(i * TILE + margin, margin, ROLLER_SIZE, ROLLER_SIZE),
			Rect2(frame * ROLLER_SIZE, TILE, ROLLER_SIZE, ROLLER_SIZE)
		)


# Sárga nyilak a görgők között. Egy csempénél nincs köztük hely.
func draw_arrows() -> void:
	for i in range(1, length_in_tiles):
		for row in 7:
			var tip := 3 - absi(row - 3)
			var x := tip if direction == Direction.RIGHT else 3 - tip
			draw_rect(
				Rect2(i * TILE - 3 + x, 12.5 + row - 0.5, 3, 1), ARROW_COLOR
			)
