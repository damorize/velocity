@tool
extends Area2D

# Szélzóna: amíg a játékos benne van, a szél tolja, a levegőben is.
# A mozgást a player.gd intézi, innen csak a szél irányát és erejét kapja.
# A node helye a zóna bal felső sarka, így rácsra igazítva illik a pályához.

enum Direction { LEFT, RIGHT, UP, DOWN }

const TILE := 32
const VECTORS := {
	Direction.LEFT: Vector2.LEFT,
	Direction.RIGHT: Vector2.RIGHT,
	Direction.UP: Vector2.UP,
	Direction.DOWN: Vector2.DOWN,
}

const FILL_COLOR := Color(0.85, 0.95, 1.0, 0.07)
const STREAK_COLOR := Color(0.92, 0.98, 1.0, 0.45)
const STREAK_HEAD_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const EDITOR_COLOR := Color(0.92, 0.98, 1.0, 0.8)
# Ennyi csempénként van egy szélcsík, és ennyivel gyorsabb a szélnél.
const TILES_PER_STREAK := 1.2
const STREAK_SPEED := 1.6
const THICKNESS := 2.0
const HEAD_LENGTH := 6.0

## Merre fúj a szél. Felfelé liftként emel, lefelé lenyomja az ugrást.
@export var direction := Direction.RIGHT:
	set(value):
		direction = value
		queue_redraw()

## A szél sebessége (pixel / másodperc). A játékos 300-zal fut, ennél
## erősebb oldalszéllel szemben már nem tud haladni.
@export_range(20.0, 800.0, 10.0) var strength := 150.0

## A zóna mérete csempében (szélesség, magasság).
@export var size_in_tiles := Vector2i(4, 4):
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)

		if is_node_ready():
			update_size()

var time := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	update_size()

	if Engine.is_editor_hint():
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	time += delta
	queue_redraw()


func get_wind() -> Vector2:
	return VECTORS[direction] * strength


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.wind_zones.append(self)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.wind_zones.erase(self)


func update_size() -> void:
	# Saját alakzat, hogy a zónák ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = size_in_tiles * TILE
	collision_shape.shape = rectangle
	collision_shape.position = rectangle.size / 2.0
	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size_in_tiles * TILE)
	draw_rect(area, FILL_COLOR)

	if Engine.is_editor_hint():
		draw_editor_help(area)
	else:
		draw_streaks(area)


# Fényes végű csíkok, amik a széllel együtt végigfutnak a zónán.
func draw_streaks(area: Rect2) -> void:
	var is_horizontal: bool = VECTORS[direction].y == 0.0
	var is_reversed := direction in [Direction.LEFT, Direction.UP]
	var length := area.size.x if is_horizontal else area.size.y
	var width := area.size.y if is_horizontal else area.size.x
	var count := ceili(size_in_tiles.x * size_in_tiles.y / TILES_PER_STREAK)

	for i in count:
		# Mindig ugyanazok a "véletlen" számok, hogy a csíkok ne ugráljanak.
		var streak_length := 14.0 + 22.0 * get_noise(i, 1)
		var speed := strength * STREAK_SPEED * (0.75 + 0.5 * get_noise(i, 2))
		var travel := length + streak_length
		var start := fposmod(get_noise(i, 3) * travel + time * speed, travel)
		var along := start - streak_length

		if is_reversed:
			along = length - start

		var across := 2.0 + (i + get_noise(i, 4)) / count * (width - 5.0)
		var head := along if is_reversed else along + streak_length - HEAD_LENGTH

		draw_streak(area, is_horizontal, along, across, streak_length, STREAK_COLOR)
		draw_streak(area, is_horizontal, head, across, HEAD_LENGTH, STREAK_HEAD_COLOR)


# Egy csík, a zóna szélén levágva.
func draw_streak(
	area: Rect2, is_horizontal: bool, along: float, across: float,
	length: float, color: Color
) -> void:
	var streak := Rect2(along, across, length, THICKNESS)

	if not is_horizontal:
		streak = Rect2(across, along, THICKNESS, length)

	streak = Rect2(streak.position.round(), streak.size.round())
	draw_rect(streak.intersection(area), color)


# 0 és 1 közötti, de mindig ugyanaz a szám.
func get_noise(index: int, salt: int) -> float:
	return fposmod(sin(index * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


# A szerkesztőben keret és nyíl mutatja a zónát.
func draw_editor_help(area: Rect2) -> void:
	var center := area.get_center()
	var tip: Vector2 = center + VECTORS[direction] * 12.0
	var side: Vector2 = VECTORS[direction].orthogonal() * 7.0
	var back: Vector2 = center + VECTORS[direction] * 3.0

	draw_rect(area, EDITOR_COLOR, false, 1.0)
	draw_line(center - VECTORS[direction] * 12.0, tip, EDITOR_COLOR, 2.0)
	draw_line(tip, back + side, EDITOR_COLOR, 2.0)
	draw_line(tip, back - side, EDITOR_COLOR, 2.0)
