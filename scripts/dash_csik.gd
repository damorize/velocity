extends Node2D

# Kis csík a játékos felett: dash után mutatja, mikor lehet újra dashelni.
# Töltés közben telik. Ha tele van, de a levegőben már elhasználta a dasht,
# szürke marad, amíg földet nem ér. Amikor használható, felvillan és eltűnik.

const SIZE := Vector2(20, 3)
# A láb fölött ennyivel, hogy guggolásnál se ugráljon.
const HEIGHT_ABOVE_FEET := 47.0
const FLASH_TIME := 0.25

const COLOR_BORDER := Color("1a1420")
const COLOR_EMPTY := Color("463c50")
const COLOR_CHARGING := Color("5cf0b0")
const COLOR_WAITING := Color("7d7788")
const COLOR_READY := Color("ffffff")

var player: CharacterBody2D
var was_ready := true
var flash_timer := 0.0


func _init(new_player: CharacterBody2D) -> void:
	player = new_player
	z_index = 5


func _physics_process(delta: float) -> void:
	var is_ready: bool = player.can_dash_again()

	if is_ready and not was_ready:
		flash_timer = FLASH_TIME

	was_ready = is_ready
	flash_timer = maxf(flash_timer - delta, 0.0)
	visible = not player.is_dead and (not is_ready or flash_timer > 0.0)

	if visible:
		global_position = (
			player.get_feet_position() + Vector2(0.0, -HEIGHT_ABOVE_FEET)
		)
		queue_redraw()


func _draw() -> void:
	var box := Rect2(-SIZE / 2.0, SIZE)

	if was_ready:
		var alpha := minf(2.0 * flash_timer / FLASH_TIME, 1.0)
		draw_rect(box.grow(1.0), Color(COLOR_BORDER, alpha))
		draw_rect(box, Color(COLOR_READY, alpha))
		return

	var charge: float = player.get_dash_charge()
	var color := COLOR_CHARGING if charge < 1.0 else COLOR_WAITING

	draw_rect(box.grow(1.0), COLOR_BORDER)
	draw_rect(box, COLOR_EMPTY)
	draw_rect(Rect2(box.position, Vector2(roundf(SIZE.x * charge), SIZE.y)), color)
