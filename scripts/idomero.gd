extends CanvasLayer

# Stopper és eredmény. Az óra akkor indul, amikor a játékos kilép a
# startmezőből, és halál után is fut tovább. Csak a Restart, a Retry és
# a menübe kilépés nullázza.

const BestTimes := preload("res://scripts/best_times.gd")
const Ghost := preload("res://scripts/ghost.gd")
const MAIN_MENU_SCENE = "res://Scenes/main_menu.tscn"

# Aki ugrálva ér célba, ne nyomja meg azonnal véletlenül a gombot.
const BUTTON_DELAY := 0.6

const COLOR_BETTER := Color("6fe05a")
const COLOR_WORSE := Color("ff6b5e")

enum State { WAITING, RUNNING, FINISHED }

# A halál utáni újratöltésen ez viszi át a futó órát és a szellemet.
static var carried_run := {}

var state := State.WAITING
var time := 0.0
# A legjobb futás visszajátszása, és a mostani felvétele.
var ghost: Ghost = null
# Az utoljára elért ellenőrzőpont, a pályához képesti útvonallal.
var checkpoint_path := NodePath()

@onready var time_label: Label = $Time
@onready var result: Control = $Result
@onready var result_time: Label = $Result/Center/Panel/Box/ResultTime
@onready var difference_label: Label = $Result/Center/Panel/Box/Difference
@onready var best_label: Label = $Result/Center/Panel/Box/Best
@onready var retry_button: Button = $Result/Center/Panel/Box/RetryButton
@onready var main_menu_button: Button = $Result/Center/Panel/Box/MainMenuButton


func _ready() -> void:
	add_to_group("idomero")
	add_to_group("level_progress")
	retry_button.pressed.connect(_on_retry_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	result.hide()
	time_label.text = BestTimes.format(0)
	# A pálya ilyenkor még épül, ezért csak utána folytatjuk.
	set_up_run.call_deferred()


func _exit_tree() -> void:
	# A szünet ne maradjon bekapcsolva, ha a pálya bezárul.
	get_tree().paused = false

	# Halálkor tölt újra a pálya: a futás megy tovább.
	if state == State.RUNNING and ghost != null and ghost.player.is_dead:
		carried_run = {
			"level_path": ghost.level_path,
			"time": time,
			"ghost": ghost.get_progress(),
			"checkpoint": checkpoint_path,
		}


func _physics_process(delta: float) -> void:
	# A szünetmenü alatt a stopper is áll.
	if state != State.RUNNING or get_tree().paused:
		return

	time += delta

	if ghost != null:
		ghost.advance()

	time_label.text = BestTimes.format(get_hundredths())


# Halál után folytatja a futást, különben a startmezőre vár.
func set_up_run() -> void:
	create_ghost()

	var run := carried_run
	carried_run = {}

	if ghost != null and run.get("level_path") == ghost.level_path:
		time = run.time
		ghost.set_progress(run.ghost)
		time_label.text = BestTimes.format(get_hundredths())
		return_to_checkpoint(run.get("checkpoint", NodePath()))
		start_run()
	elif get_tree().get_first_node_in_group("start") == null:
		push_warning("Nincs Start mező a pályán, az óra azonnal indul.")
		start_run()
	else:
		set_hazards_running(false)


# Az ellenőrzőpont hívja, amikor a játékos eléri.
func reach_checkpoint(checkpoint: Node2D) -> void:
	checkpoint_path = get_parent().get_path_to(checkpoint)


# Halál után a legutóbbi ellenőrzőponthoz teszi a játékost, ha volt ilyen.
func return_to_checkpoint(path: NodePath) -> void:
	var checkpoint := get_parent().get_node_or_null(path)

	if path.is_empty() or checkpoint == null or ghost == null:
		return

	checkpoint_path = path
	checkpoint.raise_flag()
	ghost.player.global_position = checkpoint.get_spawn_position()
	ghost.player.reset_physics_interpolation()


# A startmező hívja. Ha már fut az óra, nem csinál semmit.
func start_run() -> void:
	if state != State.WAITING:
		return

	state = State.RUNNING
	get_tree().call_group("start", "mark_used")
	set_hazards_running(true)


# A csapdák és mozgó elemek a startig állnak, így minden futás ugyanazzal
# az ütemmel indul, és nem lehet kivárni a jó pillanatot.
func set_hazards_running(is_running: bool) -> void:
	get_tree().call_group("run_cycle", "set_physics_process", is_running)


# Újrakezdés vagy kilépés: a következő betöltés nulláról indul.
func cancel_run() -> void:
	state = State.WAITING


func create_ghost() -> void:
	var player := get_tree().get_first_node_in_group("player")

	if not player is CharacterBody2D:
		return

	ghost = Ghost.new()
	ghost.setup(player, get_tree().current_scene.scene_file_path)
	get_parent().add_child(ghost)


# A cél hívja meg, amikor a játékos beleér.
func finish() -> void:
	if state != State.RUNNING:
		return

	state = State.FINISHED
	get_tree().paused = true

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

	if ghost != null:
		ghost.save_if_better(hundredths)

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
