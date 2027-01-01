extends "res://scripts/menu_window.gd"

const Settings := preload("res://scripts/settings.gd")

@onready var volume_value: Label = $Box/VolumeRow/VolumeValue
@onready var volume_slider: HSlider = $Box/VolumeSlider
@onready var windowed_button: Button = $Box/WindowModeRow/WindowedButton
@onready var fullscreen_button: Button = $Box/WindowModeRow/FullscreenButton
@onready var fps_check_box: CheckBox = $Box/FpsCheckBox
@onready var ghost_check_box: CheckBox = $Box/GhostCheckBox
@onready var fps_label: Label = $FpsCounter/FpsLabel
@onready var back_button: Button = $Box/BackButton

@onready var master_bus := AudioServer.get_bus_index("Master")

# Csak bezáráskor mentünk, ne húzás közben másodpercenként sokszor.
var is_volume_unsaved := false


func _ready() -> void:
	# A mentett hangerő már az ablak megnyitása előtt is érvényes.
	apply_volume(Settings.get_volume())
	apply_window_mode(Settings.is_fullscreen())

	volume_slider.value_changed.connect(_on_volume_changed)
	# A benyomott gomb világít, a kijelölt keretet kap: így nem keverhetők.
	for button: Button in [windowed_button, fullscreen_button]:
		button.add_theme_stylebox_override(
			"focus", get_theme_stylebox("focus", "CheckBox")
		)

	windowed_button.pressed.connect(_on_window_mode_pressed.bind(false))
	fullscreen_button.pressed.connect(_on_window_mode_pressed.bind(true))
	fps_check_box.toggled.connect(fps_label.set_shown)
	ghost_check_box.toggled.connect(_on_ghost_toggled)
	back_button.pressed.connect(close)


func open() -> void:
	volume_slider.set_value_no_signal(Settings.get_volume())
	update_volume_label()
	update_window_mode_buttons()
	fps_check_box.set_pressed_no_signal(fps_label.visible)
	ghost_check_box.set_pressed_no_signal(Settings.is_on(Settings.SHOW_GHOST))
	super()


func close() -> void:
	save_volume()
	super()


# Ha nyitott ablakkal lépnek ki a játékból, akkor se vesszen el.
func _exit_tree() -> void:
	save_volume()


func get_first_focus() -> Control:
	return volume_slider


func _on_volume_changed(value: float) -> void:
	apply_volume(value)
	is_volume_unsaved = true
	update_volume_label()


func apply_volume(percent: float) -> void:
	var volume_db := linear_to_db(percent / 100.0) if percent > 0.0 else -80.0

	AudioServer.set_bus_volume_db(master_bus, volume_db)


func save_volume() -> void:
	if is_volume_unsaved:
		Settings.set_volume(volume_slider.value)
		is_volume_unsaved = false


func update_volume_label() -> void:
	volume_value.text = "%d%%" % volume_slider.value


func _on_window_mode_pressed(fullscreen: bool) -> void:
	Settings.set_fullscreen(fullscreen)
	apply_window_mode(fullscreen)
	update_window_mode_buttons()


# Az ablak minden pályán újra betöltődik, ezért csak akkor váltunk,
# ha tényleg más a mód. Így a nagyra húzott ablak is nagy marad.
func apply_window_mode(fullscreen: bool) -> void:
	# A szerkesztő beágyazott Game fülén nem lehet módot váltani.
	if Engine.is_embedded_in_editor():
		return

	var window := get_tree().root
	var is_now_fullscreen := window.mode in [
		Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN
	]

	if fullscreen != is_now_fullscreen:
		window.mode = (
			Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		)


# A kiválasztott mód gombja marad benyomva.
func update_window_mode_buttons() -> void:
	var fullscreen := Settings.is_fullscreen()

	windowed_button.set_pressed_no_signal(not fullscreen)
	fullscreen_button.set_pressed_no_signal(fullscreen)


func _on_ghost_toggled(shown: bool) -> void:
	Settings.set_on(Settings.SHOW_GHOST, shown)
	get_tree().call_group("ghost", "update_shown")
