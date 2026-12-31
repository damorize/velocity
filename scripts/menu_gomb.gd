@tool
extends TextureButton

# A főmenü gombja. Kijelölve megnő és világít; a többi gombot a
# VBoxContainer csúsztatja arrébb, mert a gomb magassága változik.

const NORMAL_HEIGHT = 60.0
const SELECTED_HEIGHT = 94.0
const CHANGE_TIME = 0.12

@export var normal_image: Texture2D:
	set(value):
		normal_image = value
		update_images()

@export var selected_image: Texture2D:
	set(value):
		selected_image = value
		update_images()

@onready var normal: TextureRect = $Normal
@onready var selected: TextureRect = $Selected

var tween: Tween


func _ready() -> void:
	update_images()
	set_amount(0.0)

	if not Engine.is_editor_hint():
		focus_entered.connect(change_to.bind(1.0))
		focus_exited.connect(change_to.bind(0.0))


func update_images() -> void:
	if is_node_ready():
		normal.texture = normal_image
		selected.texture = selected_image


func change_to(amount: float) -> void:
	if tween:
		tween.kill()

	# Szünetnél vagy kilépéskor már nincs mit mozgatni.
	if not is_inside_tree():
		return

	tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(set_amount, selected.modulate.a, amount, CHANGE_TIME)


# 0: sima gomb, 1: teljesen kijelölt.
func set_amount(amount: float) -> void:
	custom_minimum_size.y = lerpf(NORMAL_HEIGHT, SELECTED_HEIGHT, amount)
	selected.modulate.a = amount
	normal.modulate.a = 1.0 - amount
