@tool
extends StaticBody2D

# Leszakadt kőhíd fél íve. A node helye a híd felső sarka a falnál, így a
# talaj tetejére igazítva egy szintben van vele. A vége a levegőben törik le.

enum Size { LONG, SHORT }
enum Side { RIGHT, LEFT }

const PICTURES := [
	preload("res://assets/palya/elemek/hid_hosszu.png"),
	preload("res://assets/palya/elemek/hid_rovid.png"),
]
# A járható hossz. A képek négyszer olyan részletesek, mint a pálya.
const LENGTHS := [125.0, 79.5]
const PICTURE_SCALE := 0.25
# A rajz ennyivel kezdődik beljebb a képen.
const PICTURE_MARGIN := Vector2(24, 12)
# Az ív alja: hol (a hossz arányában) és milyen mélyen van.
const ARCH := [
	Vector2(1.0, 19.0), Vector2(0.72, 23.0), Vector2(0.48, 35.0),
	Vector2(0.28, 55.0), Vector2(0.15, 76.0), Vector2(0.1, 97.0),
]
const PILLAR_BOTTOM := 117.0

@export var size := Size.LONG:
	set(value):
		size = value
		update_shape()
## Merre nyúlik ki a faltól.
@export var side := Side.RIGHT:
	set(value):
		side = value
		update_shape()

@onready var collision_polygon: CollisionPolygon2D = $CollisionPolygon2D


func _ready() -> void:
	update_shape()


func update_shape() -> void:
	if not is_node_ready():
		return

	var length: float = LENGTHS[size]
	var direction := 1.0 if side == Side.RIGHT else -1.0
	var points := PackedVector2Array([Vector2.ZERO, Vector2(length * direction, 0.0)])

	for point: Vector2 in ARCH:
		points.append(Vector2(point.x * length * direction, point.y))

	points.append(Vector2(ARCH[-1].x * length * direction, PILLAR_BOTTOM))
	points.append(Vector2(0.0, PILLAR_BOTTOM))
	collision_polygon.polygon = points
	queue_redraw()


func _draw() -> void:
	var direction := 1.0 if side == Side.RIGHT else -1.0

	draw_set_transform(
		Vector2.ZERO, 0.0, Vector2(PICTURE_SCALE * direction, PICTURE_SCALE)
	)
	draw_texture(PICTURES[size], -PICTURE_MARGIN)
