extends CanvasLayer

const MAIN_MENU_SCENE = "res://Scenes/main_menu.tscn"

@onready var main_panel: PanelContainer = $Center/Panel
@onready var resume_button: Button = $Center/Panel/Box/ResumeButton
@onready var options_button: Button = $Center/Panel/Box/OptionsButton
@onready var main_menu_button: Button = $Center/Panel/Box/MainMenuButton
@onready var options_panel: PanelContainer = $Center/OptionsPanel


func _ready() -> void:
	hide()
	resume_button.pressed.connect(set_paused.bind(false))
	options_button.pressed.connect(_on_options_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	options_panel.closed.connect(_on_options_closed)


# A szünet ne maradjon bekapcsolva, ha a pálya bezárul.
func _exit_tree() -> void:
	get_tree().paused = false


# Nyitott Options ablaknál az ablak kezeli le előbb a visszalépést.
func _input(event: InputEvent) -> void:
	# Visszaszámláláskor és az eredménynél más állította meg a játékot.
	if get_tree().paused and not visible:
		return

	if is_pause_event(event):
		get_viewport().set_input_as_handled()
		set_paused(not visible)


# Esc a billentyűzeten, Start/Menu a kontrolleren.
func is_pause_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_ESCAPE

	if event is InputEventJoypadButton:
		return event.pressed and event.button_index == JOY_BUTTON_START

	return false


func set_paused(paused: bool) -> void:
	visible = paused
	get_tree().paused = paused

	if paused:
		resume_button.grab_focus()


func _on_options_pressed() -> void:
	main_panel.hide()
	options_panel.open()


func _on_options_closed() -> void:
	main_panel.show()
	options_button.grab_focus()


func _on_main_menu_pressed() -> void:
	set_paused(false)

	var error = get_tree().change_scene_to_file(MAIN_MENU_SCENE)

	if error != OK:
		push_error("Nem sikerült betölteni a főmenüt: " + MAIN_MENU_SCENE)
