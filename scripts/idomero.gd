extends CanvasLayer

# Visszaszámlálás a pálya elején, stopper játék közben, eredmény a célban.
# A visszaszámlálás és az eredmény alatt az egész pálya szünetel.

const BestTimes := preload("res://scripts/best_times.gd")
const MAIN_MENU_SCENE = "res://Scenes/main_menu.tscn"

## Innen számol vissza a pálya elején.
@export_range(1, 10) var countdown_from: int = 3

const GO_TIME := 0.6
# Aki ugrálva ér célba, ne nyomja meg azonnal véletlenül a gombot.
const BUTTON_DELAY := 0.6

const COLOR_BETTER := Color("6fe05a")
const COLOR_WORSE := Color("ff6b5e")

enum State { COUNTDOWN, RUNNING, FINISHED }

var state := State.COUNTDOWN
var countdown_left := 0.0
var time := 0.0

@onready var countdown_label: Label = $Countdown
@onready var time_label: Label = $Time
@onready var result: Control = $Result
@onready var result_time: Label = $Result/Center/Panel/Box/ResultTime
@onready var difference_label: Label = $Result/Center/Panel/Box/Difference
@onready var best_label: Label = $Result/Center/Panel/Box/Best
@onready var retry_button: Button = $Result/Center/Panel/Box/RetryButton
@onready var main_menu_button: Button = $Result/Center/Panel/Box/MainMenuButton


func _ready() -> void:
	add_to_group("idomero")
	retry_button.pressed.connect(_on_retry_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	result.hide()
	time_label.text = BestTimes.format(0)
	countdown_left = countdown_from
	show_countdown_text(str(countdown_from))
	get_tree().paused = true


# A szünet ne maradjon bekapcsolva, ha a pálya bezárul.
func _exit_tree() -> void:
	get_tree().paused = false


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			update_countdown(delta)

		State.RUNNING:
			# A szünetmenü alatt a stopper is áll.
			if not get_tree().paused:
				time += delta
				time_label.text = BestTimes.format(get_hundredths())


func update_countdown(delta: float) -> void:
	countdown_left -= delta

	if countdown_left <= 0.0:
		start_race()
		return

	var number := str(ceili(countdown_left))

	if countdown_label.text != number:
		show_countdown_text(number)


func start_race() -> void:
	state = State.RUNNING
	get_tree().paused = false
	show_countdown_text("GO!")

	var tween := create_tween()
	tween.tween_property(countdown_label, "modulate:a", 0.0, GO_TIME)
	tween.tween_callback(countdown_label.hide)


# Minden szám nagyban ugrik be, aztán a helyére zsugorodik.
func show_countdown_text(text: String) -> void:
	countdown_label.text = text
	countdown_label.pivot_offset = countdown_label.size / 2.0
	countdown_label.scale = Vector2.ONE * 1.5
	create_tween().tween_property(countdown_label, "scale", Vector2.ONE, 0.2)


# A cél hívja meg, amikor a játékos beleér.
func finish() -> void:
	if state != State.RUNNING:
		return

	state = State.FINISHED
	get_tree().paused = true

	countdown_label.hide()
	time_label.hide()
	show_result()
	result.show()

	retry_button.disabled = true
	main_menu_button.disabled = true
	await get_tree().create_timer(BUTTON_DELAY).timeout
	retry_button.disabled = false
	main_menu_button.disabled = false
	retry_button.grab_focus()


# Kiírja az időt és a különbséget az eddigi legjobbhoz képest, majd elmenti.
func show_result() -> void:
	var level_path := get_tree().current_scene.scene_file_path
	var hundredths := get_hundredths()
	var best := BestTimes.get_best(level_path)

	result_time.text = BestTimes.format(hundredths)

	if best == BestTimes.NO_TIME:
		set_difference("First time!", COLOR_BETTER)
	elif hundredths < best:
		set_difference(
			"New best! -" + BestTimes.format(best - hundredths), COLOR_BETTER
		)
	elif hundredths == best:
		set_difference("Same as best!", COLOR_BETTER)
	else:
		set_difference("+" + BestTimes.format(hundredths - best), COLOR_WORSE)

	BestTimes.submit(level_path, hundredths)
	best_label.text = "Best " + BestTimes.format(BestTimes.get_best(level_path))


func set_difference(text: String, color: Color) -> void:
	difference_label.text = text
	difference_label.add_theme_color_override("font_color", color)


func get_hundredths() -> int:
	return int(time * 100.0 + 0.001)


func _on_retry_pressed() -> void:
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	var error = get_tree().change_scene_to_file(MAIN_MENU_SCENE)

	if error != OK:
		push_error("Nem sikerült betölteni a főmenüt: " + MAIN_MENU_SCENE)
