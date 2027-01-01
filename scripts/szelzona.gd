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

const FILL_COLOR := Color(0.55, 0.86, 1.0, 0.08)
const STREAK_COLOR := Color(0.65, 0.92, 1.0, 0.4)
const STREAK_HEAD_COLOR := Color(1.0, 1.0, 1.0, 0.85)
# A forró levegő színei, rácsa és nyilai.
const HOT_FILL_COLOR := Color(1.0, 0.84, 0.42, 0.16)
const HOT_STREAK_COLOR := Color(1.0, 0.9, 0.6, 0.5)
const HOT_ARROW_COLOR := Color("ffcf4a")
const INK := Color("0a0b1a")
const GRATE := preload("res://assets/palya/elemek/ho_racs.png")
const GRATE_SIZE := Vector2(96, 15)
const TILES_PER_ARROW := 4.0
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

## Forró levegő: arany színű, és alul rács látszik. A hatása ugyanaz.
@export var hot := false:
	set(value):
		hot = value
		queue_redraw()

var time := 0.0
var screen_notifier: VisibleOnScreenNotifier2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if not Engine.is_editor_hint():
		screen_notifier = VisibleOnScreenNotifier2D.new()
		add_child(screen_notifier)

	update_size()

	if Engine.is_editor_hint():
		return

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	time += delta

	# A képen kívüli zónát felesleges újrarajzolni.
	if screen_notifier.is_on_screen():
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

	if screen_notifier != null:
		screen_notifier.rect = Rect2(Vector2.ZERO, rectangle.size)

	queue_redraw()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size_in_tiles * TILE)
	draw_rect(area, HOT_FILL_COLOR if hot else FILL_COLOR)

	if Engine.is_editor_hint():
		draw_editor_help(area)
	else:
		draw_streaks(area)

	if hot and direction == Direction.UP:
		draw_vent(area)


# Fényes végű csíkok, amik a széllel együtt végigfutnak a zónán.
func draw_streaks(area: Rect2) -> void:
	var is_horizontal: bool = VECTORS[direction].y == 0.0
	var is_reversed := direction in [Direction.LEFT, Direction.UP]
	var length := area.size.x if is_horizontal else area.size.y
	var width := area.size.y if is_horizontal else area.size.x
	var count := ceili(size_in_tiles.x * size_in_tiles.y / TILES_PER_STREAK)
	var color := HOT_STREAK_COLOR if hot else STREAK_COLOR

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

		draw_streak(area, is_horizontal, along, across, streak_length, color)
		draw_streak(area, is_horizontal, head, across, HEAD_LENGTH, STREAK_HEAD_COLOR)


# A rács alul, fölötte a felfelé úszó nyilak.
func draw_vent(area: Rect2) -> void:
	var center := area.get_center().x
	var spacing := TILES_PER_ARROW * TILE

	for i in floori(area.size.y / spacing):
		var y := area.size.y - fposmod(i * spacing + time * 45.0, area.size.y - 24.0) - 12.0
		var points := PackedVector2Array([
			Vector2(center - 11, y), Vector2(center, y - 9), Vector2(center + 11, y)
		])
		draw_polyline(points, INK, 6.5)
		draw_polyline(points, HOT_ARROW_COLOR, 3.0)

	draw_texture_rect(
		GRATE,
		Rect2(Vector2(center - GRATE_SIZE.x / 2.0, area.end.y - GRATE_SIZE.y + 1.0), GRATE_SIZE),
		false
	)


# Egy csík, a zóna szélén levágva.
func draw_streak(
	area: Rect2, is_horizontal: bool, along: float, across: float,
	length: float, color: Color
) -> void:
	var streak := Rect2(along, across, length, THICKNESS)

	if not is_horizontal:
		streak = Rect2(across, along, THICKNESS, length)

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
