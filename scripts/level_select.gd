extends "res://scripts/menu_window.gd"

signal level_selected(scene_path: String)

## A pályák sorrendben. Új pályához itt adj hozzá egy elemet az Inspectorban.
@export_file("*.tscn") var levels: Array[String] = []
## Ennyi hely látszik; a pálya nélküliek "Coming soon" feliratot kapnak.
@export var slot_count: int = 6

@onready var grid: GridContainer = $Box/Grid
@onready var back_button: Button = $Box/BackButton


func _ready() -> void:
	back_button.pressed.connect(close)

	for index in maxi(slot_count, levels.size()):
		add_slot(index)


func add_slot(index: int) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(160, 100)

	if index < levels.size():
		button.text = "Level %d" % (index + 1)
		button.pressed.connect(level_selected.emit.bind(levels[index]))
	else:
		button.text = "Coming\nsoon"
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE

	grid.add_child(button)


func get_first_focus() -> Control:
	return back_button if levels.is_empty() else grid.get_child(0)
