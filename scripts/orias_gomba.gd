@tool
extends StaticBody2D

# Óriásgomba: a kalapja feldobja a játékost. A node helye a kalap tetejének
# közepe, a szára innen lóg lefelé. Alulról át lehet ugrani rajta.

enum Size { SMALL, MEDIUM, LARGE }

const CAPS := [
	preload("res://assets/palya/elemek/orias_gomba_kicsi.png"),
	preload("res://assets/palya/elemek/orias_gomba_kozepes.png"),
	preload("res://assets/palya/elemek/orias_gomba_nagy.png"),
]
const STEMS := [
	preload("res://assets/palya/elemek/orias_gomba_szar_kicsi.png"),
	preload("res://assets/palya/elemek/orias_gomba_szar_kozepes.png"),
	preload("res://assets/palya/elemek/orias_gomba_szar_nagy.png"),
]
# A kalap szélessége és magassága a pályán.
const CAP_SIZES := [Vector2(80, 28), Vector2(120, 36), Vector2(176, 47)]
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 0.25
# A rajz ennyivel kezdődik beljebb a képen.
const PICTURE_MARGIN := Vector2(24, 12)
const GLOW_COLOR := Color(1.0, 0.78, 0.35, 0.1)

@export var size := Size.MEDIUM:
	set(value):
		size = value
		update_shape()

## Ilyen magasra dobja a játékost, pixelben (egy csempe 32 pixel).
@export_range(32.0, 1000.0, 1.0) var bounce_height := 230.0:
	set(value):
		bounce_height = value
		queue_redraw()

## A kalap tetejétől ilyen mélyre ér le a szára (pixel).
@export_range(32.0, 2000.0, 1.0) var stem_length := 160.0:
	set(value):
		stem_length = value
		queue_redraw()

var squash := Vector2.ONE:
	set(value):
		squash = value
		queue_redraw()

var squash_tween: Tween

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	update_shape()


# A játékos hívja meg, amikor ráérkezik a kalapra.
func bounce(player: CharacterBody2D) -> void:
	player.launch(bounce_height)

	if squash_tween:
		squash_tween.kill()

	squash = Vector2(1.14, 0.55)
	squash_tween = create_tween()
	squash_tween.tween_property(self, "squash", Vector2.ONE, 0.6) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func update_shape() -> void:
	if not is_node_ready():
		return

	# Saját alakzat, hogy a gombák ne egymás méretét állítsák.
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(CAP_SIZES[size].x * 0.9, 10.0)
	collision_shape.shape = rectangle
	collision_shape.position = Vector2(0.0, 5.0)
	queue_redraw()


func _draw() -> void:
	var cap: Vector2 = CAP_SIZES[size]

	# Meleg fény: ez jelzi, hogy használható.
	for i in 4:
		draw_circle(Vector2(0.0, cap.y * 0.5), cap.x * (0.45 + 0.1 * i), GLOW_COLOR)

	draw_stem(cap.y * 0.6)

	# A kalap az aljához képest nyomódik össze.
	draw_set_transform(
		Vector2(0.0, cap.y * (1.0 - squash.y)), 0.0, squash * PICTURE_SCALE
	)
	draw_texture(CAPS[size], Vector2(-cap.x / 2.0 / PICTURE_SCALE, 0.0) - PICTURE_MARGIN)
	draw_set_transform(Vector2.ZERO)

	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, Vector2(0.0, -bounce_height), Color(1, 0.9, 0.5, 0.8), 1.0)
		draw_line(
			Vector2(-12.0, -bounce_height), Vector2(12.0, -bounce_height),
			Color(1, 0.9, 0.5, 0.8), 2.0
		)


# Egymás alá rajzolt darabokból áll, az utolsót levágja.
func draw_stem(top: float) -> void:
	var texture: Texture2D = STEMS[size]
	var piece := texture.get_size()
	var y := top

	while y < stem_length:
		var height := minf(piece.y * PICTURE_SCALE, stem_length - y)
		draw_texture_rect_region(
			texture,
			Rect2(-piece.x * PICTURE_SCALE / 2.0, y, piece.x * PICTURE_SCALE, height),
			Rect2(0.0, 0.0, piece.x, height / PICTURE_SCALE)
		)
		y += height
