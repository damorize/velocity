@tool
extends StaticBody2D

# Ruganyos virág: ferdén lövi ki azt, aki ráugrik. A virág arra dől, amerre
# dob. A node helye a szár töve, így rácsra igazítva a talajon áll.

const FLOWER := preload("res://assets/palya/elemek/ruganyos_virag.png")
const STEM := preload("res://assets/palya/elemek/ruganyos_szar.png")
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 0.25
# A virág közepe a képen, és ilyen magasan van a talaj fölött.
const FLOWER_CENTER := Vector2(150, 92)
const FLOWER_HEIGHT := 28.0
const GLOW_COLOR := Color(1.0, 0.85, 0.4, 0.11)
const PATH_COLOR := Color(1, 0.9, 0.5, 0.9)

## Ilyen magasra dob, pixelben (egy csempe 32 pixel).
@export_range(32.0, 600.0, 1.0) var bounce_height := 160.0:
	set(value):
		bounce_height = value
		queue_redraw()

## Ekkora sebességgel lök oldalra. Negatív = balra, 0 = egyenesen fel.
## A játékos 300-zal fut.
@export_range(-700.0, 700.0, 10.0) var side_speed := 420.0:
	set(value):
		side_speed = value
		queue_redraw()

var stretch := 1.0:
	set(value):
		stretch = value
		queue_redraw()

var stretch_tween: Tween


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# A játékos hívja meg, amikor ráérkezik.
func bounce(player: CharacterBody2D) -> void:
	player.launch_sideways(bounce_height, side_speed)

	if stretch_tween:
		stretch_tween.kill()

	stretch = 0.45
	stretch_tween = create_tween()
	stretch_tween.tween_property(self, "stretch", 1.0, 0.7) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var center := Vector2(0.0, -FLOWER_HEIGHT * stretch)

	for i in 4:
		draw_circle(center, 22.0 + 7.0 * i, GLOW_COLOR)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, stretch) * PICTURE_SCALE)
	draw_texture(STEM, Vector2(-80.0, -120.0))
	draw_set_transform(
		center, clampf(side_speed / 700.0, -1.0, 1.0) * 0.5,
		Vector2.ONE * PICTURE_SCALE
	)
	draw_texture(FLOWER, -FLOWER_CENTER)
	draw_set_transform(Vector2.ZERO)

	if Engine.is_editor_hint():
		draw_path()


# A szerkesztőben látszik, merre repül, ha nem nyom semmit.
func draw_path() -> void:
	const GRAVITY := 2100.0
	# A levegőben lassan fogy a lendület.
	const FRICTION := 150.0
	var points := PackedVector2Array()
	var speed := Vector2(side_speed, -sqrt(2.0 * GRAVITY * bounce_height))

	for i in 31:
		var t := i * 0.032
		points.append(
			Vector2(0.0, -FLOWER_HEIGHT) + speed * t
			+ Vector2(-signf(side_speed) * FRICTION, GRAVITY) / 2.0 * t * t
		)

	draw_polyline(points, PATH_COLOR, 1.0)
