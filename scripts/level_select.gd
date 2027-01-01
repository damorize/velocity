extends "res://scripts/menu_window.gd"

# Pályaválasztó: 3D térkép, amin a karakter pályáról pályára fut.
# A pályákat a Scenes/terkep.tscn "Helyek" node-jai adják, nem ez a szkript.

signal level_selected(scene_path: String)

const BestTimes := preload("res://scripts/best_times.gd")

const KEYBOARD_HINT := "ARROWS  MOVE        ENTER  PLAY        ESC  BACK"
const CONTROLLER_HINT := "D-PAD  MOVE        A  PLAY        B  BACK"
# Ennyire közel (képpont) kell kattintani egy helyhez.
const CLICK_DISTANCE := 60.0

## A feliratok kerete a térképen.
@export var label_style: StyleBox
@export var selected_label_style: StyleBox

@onready var viewport: SubViewport = $Viewport
@onready var map: Node3D = $Viewport/Terkep
@onready var picture: TextureRect = $Kep
@onready var hud: Control = $Hud
@onready var labels: Control = $Hud/Labels
@onready var title_label: Label = $Hud/Info/Box/Title
@onready var subtitle_label: Label = $Hud/Info/Box/Subtitle
@onready var level_picture: TextureRect = $Hud/Info/Box/Picture
@onready var best_box: Control = $Hud/Info/Box/Best
@onready var best_label: Label = $Hud/Info/Box/Best/Time
@onready var play_button: Button = $Hud/Info/Box/PlayButton
@onready var back_button: Button = $Hud/BackButton
@onready var hint: Label = $Hud/Hint

# A kilépés után is megmarad, így pályáról visszatérve ott áll a karakter.
static var last_level := ""

var spot_labels: Array[PanelContainer] = []
var selected := 0


func _ready() -> void:
	picture.texture = viewport.get_texture()
	play_button.pressed.connect(play)
	back_button.pressed.connect(close)
	hud.gui_input.connect(_on_hud_input)
	get_window().size_changed.connect(update_resolution)

	for spot in map.spots:
		add_label(spot)

	set_running(false)
	# Egyetlen kép előre: így az első megnyitás nem akad meg.
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func open() -> void:
	update_resolution()
	select(find_start())
	map.start_at(selected)
	set_running(true)
	super()


func close() -> void:
	set_running(false)
	super()


func get_first_focus() -> Control:
	return play_button


# Zárt ablaknál a 3D kép nem dolgozik, így a menüt nem lassítja.
func set_running(running: bool) -> void:
	map.process_mode = (
		Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED
	)
	viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if running else SubViewport.UPDATE_DISABLED
	)
	set_process(running)


# A 3D kép mindig az ablak valódi felbontásában készül.
func update_resolution() -> void:
	viewport.size = get_window().size.max(Vector2i(2, 2))


# Az utoljára választott pálya, vagy az első játszható.
func find_start() -> int:
	var first := -1

	for i in map.spots.size():
		if not map.spots[i].is_playable():
			continue

		if map.spots[i].level == last_level:
			return i

		if first == -1:
			first = i

	return maxi(first, 0)


func _process(_delta: float) -> void:
	# Lenyomásonként egyet lép, a kontroller karjával is.
	if Input.is_action_just_pressed("ui_right"):
		step(1)
	elif Input.is_action_just_pressed("ui_left"):
		step(-1)

	place_labels()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	update_hint(event)

	# A balra-jobbra a térképé, ne a gombok között ugráljon.
	if event.is_action("ui_left") or event.is_action("ui_right"):
		get_viewport().set_input_as_handled()
		return

	super(event)


func update_hint(event: InputEvent) -> void:
	if event is InputEventKey:
		hint.text = KEYBOARD_HINT
	elif event is InputEventJoypadButton:
		hint.text = CONTROLLER_HINT


# A következő játszható hely az adott irányban.
func step(direction: int) -> void:
	var index := selected + direction

	while index >= 0 and index < map.spots.size():
		if map.spots[index].is_playable():
			select(index)
			play_button.grab_focus()
			return

		index += direction


func select(index: int) -> void:
	selected = index
	map.select(index)

	var spot: Node3D = map.spots[index]
	last_level = spot.level
	title_label.text = spot.title
	subtitle_label.text = spot.subtitle
	level_picture.texture = spot.picture
	best_box.visible = spot.has_best_time

	if spot.has_best_time:
		best_label.text = get_best_text(spot.level)

	for i in spot_labels.size():
		update_label(i)


func play() -> void:
	if map.spots[selected].is_playable():
		level_selected.emit(map.spots[selected].level)


# A pálya legjobb ideje, vagy vonalak, ha még senki sem ért célba.
func get_best_text(level_path: String) -> String:
	var best := BestTimes.get_best(level_path)

	return "--:--.--" if best == BestTimes.NO_TIME else BestTimes.format(best)


# --- Feliratok a helyek alatt ---

func add_label(spot: Node3D) -> void:
	var panel := PanelContainer.new()
	var label := Label.new()
	label.text = spot.title
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	labels.add_child(panel)
	spot_labels.append(panel)


func update_label(index: int) -> void:
	var is_chosen := index == selected
	var label: Label = spot_labels[index].get_child(0)
	spot_labels[index].add_theme_stylebox_override(
		"panel", selected_label_style if is_chosen else label_style
	)
	label.add_theme_font_size_override("font_size", 20 if is_chosen else 17)
	label.add_theme_color_override(
		"font_color", Color.WHITE if is_chosen else Color("c5bfee")
	)
	spot_labels[index].reset_size()


func place_labels() -> void:
	for i in spot_labels.size():
		var panel := spot_labels[i]
		var spot: Node3D = map.spots[i]
		panel.position = (
			map.get_screen_position(spot) * labels.size
			+ Vector2(-panel.size.x / 2.0, spot.label_offset)
		)


# --- Egér ---

func _on_hud_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var is_over := find_spot(event.position) != -1
		hud.mouse_default_cursor_shape = (
			Control.CURSOR_POINTING_HAND if is_over else Control.CURSOR_ARROW
		)
	elif (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		var index := find_spot(event.position)

		if index != -1:
			select(index)
			play_button.grab_focus()

			if event.double_click:
				play()


# A kattintott játszható hely, vagy -1. A felirata is hozzá tartozik.
func find_spot(point: Vector2) -> int:
	var nearest := -1
	var nearest_distance := CLICK_DISTANCE

	for i in map.spots.size():
		if not map.spots[i].is_playable():
			continue

		if spot_labels[i].get_rect().has_point(point):
			return i

		var distance := point.distance_to(
			map.get_screen_position(map.spots[i]) * hud.size
		)

		if distance < nearest_distance:
			nearest = i
			nearest_distance = distance

	return nearest
