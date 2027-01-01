@tool
extends Area2D

# Láva: ami beleér, meghal. A node helye a felszín bal széle, innen tölti
# ki a megadott méretet lefelé. Emelkedő láva is lehet belőle: akkor indul
# el, amikor a játékos fölé ér.

const TILE := 32
# A hullámzó felszín rétegei: kép, eltolás lefelé, sebesség oldalra.
const LAYERS := [
	[preload("res://assets/palya/elemek/lava_1.png"), -7.5, 9.0],
	[preload("res://assets/palya/elemek/lava_2.png"), 5.0, -14.0],
	[preload("res://assets/palya/elemek/lava_3.png"), 17.0, 20.0],
]
const DEEP_COLOR := Color("f2541b")
const BOTTOM_COLOR := Color("9c2418")
# Ennyi pixelen sötétedik lefelé.
const FADE := 260.0
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 4.0
# A hullámok teteje még nem öl.
const SAFE_TOP := 5.0

## A láva mérete csempében (szélesség, mélység).
@export var size_in_tiles := Vector2i(8, 8):
	set(value):
		size_in_tiles = value.max(Vector2i.ONE)
		update_shape()

@export_group("Rising")
## Ennyi csempét emelkedik. Nullánál egy helyben marad.
@export_range(0, 200) var rise_in_tiles := 0:
	set(value):
		rise_in_tiles = value
		queue_redraw()
## Az emelkedés sebessége (pixel / másodperc).
@export_range(5.0, 400.0, 5.0) var rise_speed := 60.0
## Ennyi idővel azután indul, hogy a játékos fölé ért.
@export_range(0.0, 10.0, 0.1) var rise_delay := 1.0

var is_rising := false
var delay := 0.0
# Ennyi pixelt emelkedett már.
var risen := 0.0
var time := 0.0
var screen_notifier: VisibleOnScreenNotifier2D

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	# A rétegek képe végtelenül ismétlődik oldalra.
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_physics_process(false)

	if Engine.is_editor_hint():
		update_shape()
		set_process(false)
		return

	screen_notifier = VisibleOnScreenNotifier2D.new()
	add_child(screen_notifier)
	update_shape()
	delay = rise_delay
	body_entered.connect(_on_body_entered)

	if rise_in_tiles > 0:
		set_physics_process(true)
		# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
		add_to_group("run_cycle")


func _process(delta: float) -> void:
	time += delta

	# A képen kívüli lávát felesleges újrarajzolni.
	if screen_notifier.is_on_screen():
		queue_redraw()


func _physics_process(delta: float) -> void:
	if not is_rising:
		is_rising = is_player_above()
		return

	delay -= delta

	if delay <= 0.0 and risen < rise_in_tiles * TILE:
		risen = minf(risen + rise_speed * delta, rise_in_tiles * TILE)
		update_shape()


func is_player_above() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D

	if player == null:
		return false

	var x := player.global_position.x - global_position.x

	return x > 0.0 and x < size_in_tiles.x * TILE


func update_shape() -> void:
	if not is_node_ready() and collision_shape == null:
		return

	var size := Vector2(size_in_tiles * TILE) + Vector2(0.0, risen)

	# Saját alakzat, hogy a lávák ne egymás méretét állítsák.
	if not collision_shape.shape is RectangleShape2D:
		collision_shape.shape = RectangleShape2D.new()

	collision_shape.shape.size = size - Vector2(0.0, SAFE_TOP)
	collision_shape.position = Vector2(size.x / 2.0, (size.y + SAFE_TOP) / 2.0 - risen)

	if screen_notifier != null:
		screen_notifier.rect = Rect2(0.0, -risen - 10.0, size.x, size.y + 10.0)

	queue_redraw()


func _draw() -> void:
	var width := size_in_tiles.x * TILE
	var bottom := size_in_tiles.y * TILE

	for layer: Array in LAYERS:
		var picture: Texture2D = layer[0]
		var height := picture.get_height() / PICTURE_SCALE
		var top: float = layer[1] - risen + sin(time * 1.6 + layer[2]) * 1.2
		height = minf(height, bottom - top)

		draw_texture_rect_region(
			picture, Rect2(0.0, top, width, height),
			Rect2(
				# A pálya szerinti hely: a szomszédos lávák hulláma összeér.
				(global_position.x + time * layer[2]) * PICTURE_SCALE, 0.0,
				width * PICTURE_SCALE, height * PICTURE_SCALE
			)
		)

	var deep: float = LAYERS[2][1] + 38.0 - risen

	if deep < bottom:
		var fade_end := minf(deep + FADE, bottom)
		draw_polygon(
			PackedVector2Array([
				Vector2(0, deep), Vector2(width, deep),
				Vector2(width, fade_end), Vector2(0, fade_end)
			]),
			PackedColorArray([DEEP_COLOR, DEEP_COLOR, BOTTOM_COLOR, BOTTOM_COLOR])
		)
		draw_rect(Rect2(0.0, fade_end, width, bottom - fade_end), BOTTOM_COLOR)

	if Engine.is_editor_hint() and rise_in_tiles > 0:
		# Eddig emelkedik.
		var top := -rise_in_tiles * TILE
		draw_dashed_line(Vector2(0, top), Vector2(width, top), Color("ffcf4a"), 3.0, 12.0)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
