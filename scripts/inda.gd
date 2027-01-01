@tool
extends Node2D

# Lengő inda: a levegőben a végén lévő virághoz érve a játékos gomb nélkül
# belekapaszkodik, és ugrással vagy dashsel engedi el. A lendülést a
# kampo.gd számolja. A node helye az a pont, ahonnan az inda lóg.

const FLOWER := preload("res://assets/palya/elemek/inda_virag.png")
const LEAF := preload("res://assets/palya/elemek/inda_level.png")
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 0.25

const OUTLINE_COLOR := Color("0a0b1a")
const VINE_COLOR := Color("3fc06a")
const GLOW_COLOR := Color(1.0, 0.85, 0.4, 0.12)
const LEAF_DISTANCE := 20.0

# Elengedés után így leng vissza a helyére (csak látvány).
const SWING_BACK := 40.0
const SWING_DAMPING := 3.0

## Az inda hossza (pixel).
@export_range(48.0, 400.0, 1.0) var length := 192.0:
	set(value):
		length = value
		queue_redraw()

# A kampo.gd ilyen hosszú kötéllel számol.
var rope_length: float:
	get:
		return length

var is_hooked := false
var hand_position := Vector2.ZERO
var angle := 0.0
var angle_speed := 0.0
var time := 0.0


func _ready() -> void:
	add_to_group("vine")
	# Hogy a szomszédos indák ne egyszerre ringjanak.
	time = global_position.x * 0.05


# Itt lehet elkapni. Lengés közben is a nyugalmi helye számít.
func get_grab_position() -> Vector2:
	return to_global(Vector2(0.0, length))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or is_hooked:
		return

	time += delta
	angle_speed += -angle * SWING_BACK * delta
	angle_speed *= exp(-SWING_DAMPING * delta)
	angle += angle_speed * delta
	queue_redraw()


# A kampó minden lépésnél hívja, amíg rajta lóg a játékos.
func show_rope(new_hand_position: Vector2, _delta: float) -> void:
	is_hooked = true
	hand_position = new_hand_position
	queue_redraw()


func hide_rope() -> void:
	is_hooked = false
	angle = Vector2.DOWN.angle_to(to_local(hand_position))
	angle_speed = 0.0


func _draw() -> void:
	var end := Vector2.DOWN.rotated(angle + 0.03 * sin(time * 1.7)) * length

	if is_hooked:
		end = to_local(hand_position)

	for i in 4:
		draw_circle(end, 14.0 + 5.0 * i, GLOW_COLOR)

	draw_line(Vector2.ZERO, end, OUTLINE_COLOR, 7.0, true)
	draw_line(Vector2.ZERO, end, VINE_COLOR, 3.5, true)
	draw_leaves(end)

	draw_set_transform(end, angle, Vector2.ONE * PICTURE_SCALE)
	draw_texture(FLOWER, -FLOWER.get_size() / 2.0)
	draw_set_transform(Vector2.ZERO)


func draw_leaves(end: Vector2) -> void:
	var count := int(end.length() / LEAF_DISTANCE) - 1
	var vine_angle := Vector2.DOWN.angle_to(end)

	for i in count:
		var side := 1.0 if i % 2 == 0 else -1.0
		draw_set_transform(
			end * (i + 1.0) / (count + 1.0),
			vine_angle + side * 0.95, Vector2.ONE * PICTURE_SCALE
		)
		draw_texture(LEAF, Vector2(-LEAF.get_width() / 2.0, 0.0))

	draw_set_transform(Vector2.ZERO)
