extends "res://scripts/menu_window.gd"

const Settings := preload("res://scripts/settings.gd")

@onready var volume_value: Label = $Box/VolumeRow/VolumeValue
@onready var volume_slider: HSlider = $Box/VolumeSlider
@onready var fps_check_box: CheckBox = $Box/FpsCheckBox
@onready var ghost_check_box: CheckBox = $Box/GhostCheckBox
@onready var fps_label: Label = $FpsCounter/FpsLabel
@onready var back_button: Button = $Box/BackButton

@onready var master_bus := AudioServer.get_bus_index("Master")


func _ready() -> void:
	volume_slider.value_changed.connect(_on_volume_changed)
	fps_check_box.toggled.connect(fps_label.set_shown)
	ghost_check_box.toggled.connect(_on_ghost_toggled)
	back_button.pressed.connect(close)


func open() -> void:
	volume_slider.value = (
		db_to_linear(AudioServer.get_bus_volume_db(master_bus)) * 100.0
	)
	update_volume_label()
	fps_check_box.set_pressed_no_signal(fps_label.visible)
	ghost_check_box.set_pressed_no_signal(Settings.is_on(Settings.SHOW_GHOST))
	super()


func get_first_focus() -> Control:
	return volume_slider


func _on_volume_changed(value: float) -> void:
	var volume_db := linear_to_db(value / 100.0) if value > 0.0 else -80.0

	AudioServer.set_bus_volume_db(master_bus, volume_db)
	update_volume_label()


func update_volume_label() -> void:
	volume_value.text = "%d%%" % volume_slider.value


func _on_ghost_toggled(shown: bool) -> void:
	Settings.set_on(Settings.SHOW_GHOST, shown)
	get_tree().call_group("ghost", "update_shown")
