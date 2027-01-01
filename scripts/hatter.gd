extends Node2D

# Rétegelt háttér: minél távolabbi egy réteg, annál lassabban mozog a
# kamerával. Saját CanvasLayeren van a pálya mögött, ezért mindig kitölti
# a képernyőt, akármekkora a pálya vagy az ablak. A pálya témája
# (talaj.gd) dönti el, hogy melyik táj látszik.

const Tema := preload("res://scripts/palya_tema.gd")

# Témánként: kép, vízszintes és függőleges mozgás a kamerához képest.
const LAYERS := {
	Tema.Look.GRASS: [
		["res://assets/palya/hatter_fuves_1_eg.png", 0.0, 0.0],
		["res://assets/palya/hatter_fuves_2_tavoli.png", 0.08, 0.04],
		["res://assets/palya/hatter_fuves_3_erdo.png", 0.25, 0.12],
	],
	# A barlang rétegei a képernyő tetejétől az aljáig érnek, ezért csak
	# oldalra mozognak.
	Tema.Look.CAVE: [
		["res://assets/palya/hatter_barlang_1_melyseg.png", 0.0, 0.0],
		["res://assets/palya/hatter_barlang_2_oszlopok.png", 0.12, 0.0],
		["res://assets/palya/hatter_barlang_3_kozeli.png", 0.3, 0.0],
	],
	Tema.Look.RUINS: [
		["res://assets/palya/hatter_romok_1_eg.png", 0.0, 0.0],
		["res://assets/palya/hatter_romok_2_varos.png", 0.08, 0.04],
		["res://assets/palya/hatter_romok_3_oszlopok.png", 0.25, 0.1],
	],
}

## A talaj magassága a pályán. Ha a kamera itt van, a táj az alaphelyén áll.
@export var ground_y := 750.0

var layers: Array = []
var camera_position := Vector2.ZERO


func _ready() -> void:
	# A kamera után fusson, különben egy képkockával lemaradna.
	process_priority = 100

	# Csak a szükséges téma képeit tölti be.
	for layer: Array in LAYERS[Tema.get_look(self)]:
		layers.append([load(layer[0]), layer[1], layer[2]])


func _process(_delta: float) -> void:
	# A ténylegesen kirajzolt nézet közepe, a lépések közti simítással együtt.
	if get_viewport().get_camera_2d() != null:
		camera_position = (
			get_viewport().get_canvas_transform().affine_inverse()
			* (get_viewport_rect().size / 2.0)
		)

	queue_redraw()


func _draw() -> void:
	for layer: Array in layers:
		draw_layer(
			layer[0],
			camera_position.x * layer[1],
			(ground_y - camera_position.y) * layer[2]
		)


# Egymás mellé rakja a képet a teljes szélességben. Minden második tükrözve
# van, így az illesztés nem látszik. Alatta az alsó sora tölti ki a helyet.
func draw_layer(texture: Texture2D, scroll: float, rise: float) -> void:
	var screen := get_viewport_rect().size
	var image := texture.get_size()
	# Kitölti a képernyőt, az aránya megmarad.
	var size := image * maxf(screen.x / image.x, screen.y / image.y)
	# A pálya kétszeres nagyítással látszik, a mozgás is ahhoz igazodik.
	var shift := scroll * 2.0
	var index := floori(shift / size.x)
	var x := index * size.x - shift
	var y := screen.y - size.y + rise * 2.0
	var bottom := y + size.y

	while x < screen.x:
		var is_mirrored := posmod(index, 2) == 1
		draw_set_transform(
			Vector2(x + (size.x if is_mirrored else 0.0), 0.0), 0.0,
			Vector2(-1.0 if is_mirrored else 1.0, 1.0)
		)
		draw_texture_rect(texture, Rect2(0.0, y, size.x, size.y), false)

		if bottom < screen.y:
			draw_texture_rect_region(
				texture,
				Rect2(0.0, bottom - 1.0, size.x, screen.y - bottom + 1.0),
				Rect2(0.0, image.y - 1.0, image.x, 1.0)
			)

		x += size.x
		index += 1

	draw_set_transform(Vector2.ZERO)
