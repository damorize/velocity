@tool
extends Area2D

# Lávakitörés: bugyogással jelez, majd ütemesen halálos lángoszlop tör
# ki belőle. A node helye a láva felszíne. Elforgatva falból is lövellhet.

enum State { QUIET, WARNING, ERUPTING }

const TILE := 32.0
const BODY := preload("res://assets/palya/elemek/kitores_torzs.png")
const HEAD := preload("res://assets/palya/elemek/kitores_fej.png")
const FOOT := preload("res://assets/palya/elemek/kitores_lab.png")
# A képek négyszer olyan részletesek, mint a pálya.
const PICTURE_SCALE := 4.0
const WIDTH := 64.0
const HEAD_HEIGHT := 64.0
# A fej ennyivel lóg rá a törzsre.
const HEAD_OVERLAP := 10.0
const FOOT_SIZE := Vector2(100, 30)
# A látható oszlopnál keskenyebb, hogy csak a valódi érintés öljön.
const HITBOX_WIDTH := 38.0
const GROW_SPEED := 1500.0
const FLOW_SPEED := 420.0

const INK := Color("0a0b1a")
const BUBBLE_COLOR := Color("ffc13a")
const BUBBLE_SHINE := Color("fff6c8")
const WARNING_COLOR := Color(1.0, 0.35, 0.23, 0.9)

## A lángoszlop magassága csempében.
@export_range(1, 60) var height_in_tiles := 8:
	set(value):
		height_in_tiles = value
		queue_redraw()

@export_group("Timing")
## Ennyi ideig nyugodt két kitörés között.
@export_range(0.1, 30.0, 0.05) var quiet_time := 1.3
## Ennyi ideig bugyog a kitörés előtt. Ilyenkor még nem öl.
@export_range(0.0, 5.0, 0.05) var warning_time := 0.7
## Ennyi ideig tart a kitörés.
@export_range(0.1, 30.0, 0.05) var erupt_time := 0.9
## Ennyivel később kezdi az első kört. Több kitörés ezzel tolható el.
@export_range(0.0, 30.0, 0.05) var start_delay := 0.0

var state := State.QUIET
var timer := 0.0
# Az oszlop mostani magassága pixelben.
var height := 0.0
var time := 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	if Engine.is_editor_hint():
		set_physics_process(false)
		return

	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	body_entered.connect(_on_body_entered)

	# Saját alakzat, mert a magassága kitörésenként változik.
	collision_shape.shape = RectangleShape2D.new()
	collision_shape.disabled = true
	timer = quiet_time + start_delay


func _physics_process(delta: float) -> void:
	time += delta
	advance(delta)
	update_hitbox()
	queue_redraw()


# A kör léptetése. A túllógó idő átkerül a következő szakaszba, hogy a
# kitörések ne csússzanak el egymáshoz képest.
func advance(delta: float) -> void:
	timer -= delta

	if timer <= 0.0:
		match state:
			State.QUIET:
				state = State.WARNING
				timer += warning_time
			State.WARNING:
				state = State.ERUPTING
				timer += erupt_time
			State.ERUPTING:
				state = State.QUIET
				timer += quiet_time

	var target := height_in_tiles * TILE if state == State.ERUPTING else 0.0
	height = move_toward(height, target, GROW_SPEED * delta)


# A halálos rész, a node-hoz képest.
func get_deadly_rect() -> Rect2:
	return Rect2(-HITBOX_WIDTH / 2.0, -height, HITBOX_WIDTH, height)


func update_hitbox() -> void:
	var is_deadly := height > 1.0

	if is_deadly:
		var area := get_deadly_rect()
		collision_shape.shape.size = area.size
		collision_shape.position = area.get_center()

	collision_shape.disabled = not is_deadly


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_column(height_in_tiles * TILE, Color(1, 1, 1, 0.55))
		return

	if state == State.WARNING:
		draw_warning()

	if height > 1.0:
		draw_column(height, Color.WHITE)


func draw_column(tall: float, color: Color) -> void:
	# A láng hegye éppen a magasság fölé ér, a törzs a feje alatt kezdődik.
	var head_top := -tall - 12.0
	var body_top := head_top + HEAD_HEIGHT - HEAD_OVERLAP
	var body_height := maxf(FOOT_SIZE.y * 0.5 - body_top, 0.0)

	draw_texture_rect_region(
		BODY, Rect2(-WIDTH / 2.0, body_top, WIDTH, body_height),
		Rect2(
			0.0, (body_top + time * FLOW_SPEED) * PICTURE_SCALE,
			BODY.get_width(), body_height * PICTURE_SCALE
		),
		color
	)
	draw_texture_rect(
		HEAD, Rect2(-WIDTH / 2.0, head_top, WIDTH, HEAD_HEIGHT), false, color
	)
	draw_texture_rect(
		FOOT, Rect2(Vector2(-FOOT_SIZE.x / 2.0, 6.0 - FOOT_SIZE.y), FOOT_SIZE),
		false, color
	)


# Buborékok és a láng helyét mutató piros szaggatott vonalak.
func draw_warning() -> void:
	var tall := height_in_tiles * TILE

	if int(time * 12.0) % 3 != 0:
		for side: float in [-HITBOX_WIDTH / 2.0, HITBOX_WIDTH / 2.0]:
			draw_dashed_line(
				Vector2(side, -4.0), Vector2(side, -tall), WARNING_COLOR, 2.0, 9.0
			)

	for i in 6:
		var age := fposmod(time * 1.7 + i * 0.37, 1.0)
		var center := Vector2(sin(i * 2.4) * 20.0, -age * 34.0)
		var radius := (2.5 + i % 3 * 1.4) * (1.0 - age * 0.5)
		draw_circle(center, radius + 1.8, INK)
		draw_circle(center, radius, BUBBLE_COLOR)
		draw_circle(center - Vector2.ONE * radius * 0.3, radius * 0.35, BUBBLE_SHINE)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
