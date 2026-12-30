@tool
extends Node2D

# Kampópont: erre akaszkodik rá a játékos kampója. A lendülést a kampo.gd
# számolja, ez csak a helyét, a méreteit és a kinézetét adja.

const TEXTURE := preload("res://assets/kampo_pont.png")
const FRAME_SIZE := Vector2(24, 24)

const ROPE_DARK := Color("4a2a16")
const ROPE_LIGHT := Color("c98a4b")
const LINK_LENGTH := 4.0
# Ennyi idő alatt ér ki a kötél a játékostól a pontig (csak látvány).
const SHOOT_TIME := 0.07

## Ilyen messziről lehet ráakaszkodni (pixel).
@export_range(32.0, 600.0, 1.0) var reach := 200.0:
	set(value):
		reach = value
		queue_redraw()

## Ilyen hosszú kötélen lendül a játékos. Messzebbről idáig húzza be a kampó.
@export_range(32.0, 400.0, 1.0) var rope_length := 96.0:
	set(value):
		rope_length = value
		queue_redraw()

# A játékos kampója ezt jelöli ki, ha most erre akaszkodna.
var is_targeted := false:
	set(value):
		if is_targeted != value:
			is_targeted = value
			queue_redraw()

var is_hooked := false
var hand_position := Vector2.ZERO
var shoot_progress := 0.0


func _ready() -> void:
	add_to_group("grapple_point")


# A kampó minden lépésnél hívja, amíg rajta lóg a játékos.
func show_rope(new_hand_position: Vector2, delta: float) -> void:
	if not is_hooked:
		is_hooked = true
		shoot_progress = 0.0

	hand_position = new_hand_position
	shoot_progress = minf(shoot_progress + delta / SHOOT_TIME, 1.0)
	queue_redraw()


func hide_rope() -> void:
	is_hooked = false
	queue_redraw()


func _draw() -> void:
	if is_hooked:
		draw_rope()

	var frame := 1 if is_targeted or is_hooked else 0
	draw_texture_rect_region(
		TEXTURE,
		Rect2(-FRAME_SIZE / 2.0, FRAME_SIZE),
		Rect2(Vector2(frame * FRAME_SIZE.x, 0.0), FRAME_SIZE)
	)

	# A szerkesztőben látszik, honnan érhető el, és mekkorát lendül.
	if Engine.is_editor_hint():
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 64, Color(1, 0.9, 0.5, 0.35), 1.0)
		draw_arc(Vector2.ZERO, rope_length, 0.0, PI, 32, Color(1, 0.9, 0.5, 0.9), 1.0)


# Pixeles kötél: kis szemekből, felváltva világos és sötét.
func draw_rope() -> void:
	var hand := to_local(hand_position)
	var end := hand.lerp(Vector2.ZERO, shoot_progress)
	var count := ceili(hand.distance_to(end) / LINK_LENGTH)

	for i in count:
		var link := hand.move_toward(end, i * LINK_LENGTH).round()
		draw_rect(Rect2(link - Vector2(2, 2), Vector2(4, 4)), ROPE_DARK)

	for i in range(0, count, 2):
		var link := hand.move_toward(end, i * LINK_LENGTH).round()
		draw_rect(Rect2(link - Vector2(1, 1), Vector2(2, 2)), ROPE_LIGHT)
