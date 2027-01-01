@tool
extends StaticBody2D

# Lebegő sziget. A node helye a füves tetejének bal sarka, így rácsra
# igazítva egy szintben van a talaj csempéivel.

enum Size { SMALL, MEDIUM, LARGE }

const PICTURES := [
	preload("res://assets/palya/elemek/sziget_kicsi.png"),
	preload("res://assets/palya/elemek/sziget_kozepes.png"),
	preload("res://assets/palya/elemek/sziget_nagy.png"),
]
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 0.25
# A rajz ennyivel kezdődik beljebb a képen.
const PICTURE_MARGIN := Vector2(24, 12)
# A szikla körvonala a tető jobb sarkától a bal sarkáig.
const SHAPES := [
	[
		Vector2(96, 14), Vector2(86, 30), Vector2(66, 40), Vector2(54, 62),
		Vector2(40, 50), Vector2(20, 38), Vector2(6, 24), Vector2(0, 12),
	],
	[
		Vector2(160, 16), Vector2(150, 36), Vector2(124, 48), Vector2(108, 78),
		Vector2(88, 104), Vector2(70, 82), Vector2(44, 62), Vector2(16, 42),
		Vector2(0, 18),
	],
	[
		Vector2(256, 18), Vector2(246, 42), Vector2(214, 58), Vector2(188, 96),
		Vector2(154, 120), Vector2(134, 156), Vector2(108, 124), Vector2(74, 100),
		Vector2(46, 66), Vector2(12, 46), Vector2(0, 20),
	],
]
# 3, 5 és 8 csempe széles.
const WIDTHS := [96.0, 160.0, 256.0]

@export var size := Size.SMALL:
	set(value):
		size = value
		update_shape()

@onready var collision_polygon: CollisionPolygon2D = $CollisionPolygon2D


func _ready() -> void:
	update_shape()


func update_shape() -> void:
	if not is_node_ready():
		return

	var points := PackedVector2Array([Vector2.ZERO, Vector2(WIDTHS[size], 0.0)])

	for point: Vector2 in SHAPES[size]:
		points.append(point)

	collision_polygon.polygon = points
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * PICTURE_SCALE)
	draw_texture(PICTURES[size], -PICTURE_MARGIN)
