extends "res://scripts/menu_window.gd"

signal level_selected(scene_path: String)

const BestTimes := preload("res://scripts/best_times.gd")

## Az oktatópálya az első helyen, rekord nélkül. Üresen hagyva nem jelenik meg.
@export_file("*.tscn") var tutorial: String = ""
## A pályák sorrendben. Új pályához itt adj hozzá egy elemet az Inspectorban.
@export_file("*.tscn") var levels: Array[String] = []
## Ennyi hely látszik; a pálya nélküliek "Coming soon" feliratot kapnak.
@export var slot_count: int = 6

@onready var grid: GridContainer = $Box/Grid
@onready var back_button: Button = $Box/BackButton


func _ready() -> void:
	back_button.pressed.connect(close)

	var level_slots := slot_count

	if tutorial != "":
		add_button("Tutorial", tutorial)
		level_slots -= 1

	for index in maxi(level_slots, levels.size()):
		add_slot(index)


func add_slot(index: int) -> void:
	if index < levels.size():
		var best := get_best_text(levels[index])
		add_button("Level %d\nBest\n%s" % [index + 1, best], levels[index])
	else:
		add_button("Coming\nsoon", "")


# Pálya nélkül (üres útvonal) letiltott gomb lesz belőle.
func add_button(text: String, scene_path: String) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(160, 100)
	button.text = text

	if scene_path == "":
		button.disabled = true
		button.focus_mode = Control.FOCUS_NONE
	else:
		button.pressed.connect(level_selected.emit.bind(scene_path))

	grid.add_child(button)


# A pálya legjobb ideje, vagy vonalak, ha még senki sem ért célba.
func get_best_text(level_path: String) -> String:
	var best := BestTimes.get_best(level_path)

	return "--:--.--" if best == BestTimes.NO_TIME else BestTimes.format(best)


func get_first_focus() -> Control:
	var has_level := tutorial != "" or not levels.is_empty()

	return grid.get_child(0) if has_level else back_button
