
extends Control

const GAME_SCENE = "res://Scenes/level.tscn"

@onready var start_button: TextureButton = $Buttons/StartButton
@onready var levels_button: TextureButton = $Buttons/LevelsButton
@onready var options_button: TextureButton = $Buttons/OptionsButton
@onready var exit_button: TextureButton = $Buttons/ExitButton

@onready var windows: Control = $Windows
@onready var options_panel: PanelContainer = $Windows/Center/OptionsPanel
@onready var level_select: PanelContainer = $Windows/Center/LevelSelect

@onready var menu_buttons: Array[TextureButton] = [
	start_button, levels_button, options_button, exit_button
]


func _ready():
	# A gombok összekötése
	start_button.pressed.connect(load_level.bind(GAME_SCENE))
	levels_button.pressed.connect(open_window.bind(level_select))
	options_button.pressed.connect(open_window.bind(options_panel))
	exit_button.pressed.connect(_on_exit_pressed)

	level_select.level_selected.connect(load_level)
	level_select.closed.connect(_on_window_closed.bind(levels_button))
	options_panel.closed.connect(_on_window_closed.bind(options_button))

	windows.hide()

	# Kontroller és billentyűzet: mindig legyen kijelölt gomb.
	for button in menu_buttons:
		button.mouse_entered.connect(button.grab_focus)

	start_button.grab_focus()


func load_level(scene_path: String):
	var error = get_tree().change_scene_to_file(scene_path)

	if error != OK:
		push_error("Nem sikerült betölteni a pályát: " + scene_path)


func open_window(window: PanelContainer):
	# Amíg ablak van nyitva, a mögötte lévő gombokra ne lehessen rálépni.
	set_menu_focusable(false)
	windows.show()
	window.open()


func _on_window_closed(return_button: TextureButton):
	windows.hide()
	set_menu_focusable(true)
	return_button.grab_focus()


func set_menu_focusable(focusable: bool):
	for button in menu_buttons:
		button.focus_mode = (
			Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
		)


func _on_exit_pressed():
	get_tree().quit()
