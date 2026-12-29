
extends Control

const GAME_SCENE = "res://Scenes/level.tscn"

@onready var start_button: TextureButton = $StartButton
@onready var options_button: TextureButton = $OptionsButton
@onready var exit_button: TextureButton = $ExitButton

@onready var options_panel: PanelContainer = $OptionsPanel
@onready var volume_slider: HSlider = $OptionsPanel/OptionsBox/VolumeSlider
@onready var back_button: Button = $OptionsPanel/OptionsBox/BackButton


func _ready():
	# A gombok összekötése
	start_button.pressed.connect(_on_start_pressed)
	options_button.pressed.connect(_on_options_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	back_button.pressed.connect(_on_back_pressed)

	# A háttér kitöltése
	$Background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Options panel
	options_panel.hide()

	# Hangerő
	volume_slider.min_value = 0
	volume_slider.max_value = 100
	volume_slider.step = 1

	var master_bus = AudioServer.get_bus_index("Master")
	volume_slider.value = (
		db_to_linear(AudioServer.get_bus_volume_db(master_bus)) * 100.0
	)

	volume_slider.value_changed.connect(_on_volume_changed)

func _on_start_pressed():
	var error = get_tree().change_scene_to_file(GAME_SCENE)

	if error != OK:
		push_error("Nem sikerült betölteni a pályát: " + GAME_SCENE)


func _on_options_pressed():
	options_panel.show()
	start_button.disabled=true
	options_button.disabled=true
	exit_button.disabled=true


func _on_back_pressed():
	options_panel.hide()
	start_button.disabled=false
	options_button.disabled=false
	exit_button.disabled=false


func _on_exit_pressed():
	get_tree().quit()


func _on_volume_changed(value: float):
	var master_bus = AudioServer.get_bus_index("Master")

	if value <= 0:
		AudioServer.set_bus_volume_db(master_bus, -80.0)
	else:
		AudioServer.set_bus_volume_db(
			master_bus,
			linear_to_db(value / 100.0)
		)
