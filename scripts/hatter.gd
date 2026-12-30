extends Node2D

# Rétegelt háttér: minél távolabbi egy réteg, annál lassabban mozog a
# kamerával. Saját CanvasLayeren van a pálya mögött, ezért mindig kitölti
# a képernyőt, akármekkora a pálya vagy az ablak.

const SKY := preload("res://assets/hatter/eg.png")
const CLOUDS := preload("res://assets/hatter/felhok.png")

# Kép, mozgás a kamerához képest, és a kép teteje a képernyő közepétől lefelé.
const LAYERS := [
	[preload("res://assets/hatter/hegy_tavoli.png"), 0.06, -70.0],
	[preload("res://assets/hatter/hegy_kozeli.png"), 0.12, -55.0],
	[preload("res://assets/hatter/erdo_tavoli.png"), 0.22, -45.0],
	[preload("res://assets/hatter/erdo_kozeli.png"), 0.35, -25.0],
]

# Ugyanakkora pixelek, mint a pályán (a kamera kétszeres nagyítású).
const PIXEL_SCALE := 2.0
# Függőlegesen kevésbé mozog, hogy magasan is látsszon a táj.
const VERTICAL_FACTOR := 0.5
const CLOUD_SCROLL := 0.03
const CLOUD_SPEED := 3.0

## A talaj magassága a pályán. Ha a kamera itt van, a táj az alaphelyén áll.
@export var ground_y := 750.0

var time := 0.0
var camera_position := Vector2.ZERO


func _ready() -> void:
	# A kamera után fusson, különben egy képkockával lemaradna.
	process_priority = 100


func _process(delta: float) -> void:
	time += delta

	# A ténylegesen kirajzolt nézet közepe, a lépések közti simítással együtt.
	if get_viewport().get_camera_2d() != null:
		camera_position = (
			get_viewport().get_canvas_transform().affine_inverse()
			* (get_viewport_rect().size / 2.0)
		)

	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size

	# Az ég nem mozog. Magasabb ablakban az alja nyúlik tovább.
	draw_layer(SKY, 0.0, 0.0)
	draw_layer(CLOUDS, camera_position.x * CLOUD_SCROLL - time * CLOUD_SPEED, 20.0)

	for layer in LAYERS:
		var texture: Texture2D = layer[0]
		var factor: float = layer[1]
		var rise := (ground_y - camera_position.y) * factor * VERTICAL_FACTOR
		var from_center: float = layer[2]
		var top := screen.y / 2.0 / PIXEL_SCALE + from_center + rise

		draw_layer(texture, camera_position.x * factor, top)


# Egymás mellé rakja a képet a teljes szélességben, alatta pedig
# az alsó sorával tölti ki a maradék helyet.
func draw_layer(texture: Texture2D, scroll: float, top: float) -> void:
	var screen := get_viewport_rect().size
	var size := texture.get_size() * PIXEL_SCALE
	var x := -fposmod(roundf(scroll * PIXEL_SCALE), size.x)
	var y := roundf(top * PIXEL_SCALE)
	var bottom := y + size.y

	while x < screen.x:
		draw_texture_rect(texture, Rect2(Vector2(x, y), size), false)

		if bottom < screen.y:
			draw_texture_rect_region(
				texture,
				Rect2(x, bottom, size.x, screen.y - bottom),
				Rect2(0, texture.get_height() - 1, texture.get_width(), 1)
			)

		x += size.x
