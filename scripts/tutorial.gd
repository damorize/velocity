extends Node2D

# Oktatópálya: nincs stopper és rekord. Halál után a legutóbb elért
# ellenőrzőponttól folytatódik. Az ellenőrzőpontok a Checkpoints alatti
# jelölők, balról jobbra sorban.

const MAIN_MENU_SCENE = "res://Scenes/main_menu.tscn"
const FIRST_LEVEL_SCENE = "res://Scenes/level.tscn"
# Aki ugrálva ér célba, ne nyomja meg azonnal véletlenül a gombot.
const BUTTON_DELAY := 0.6

# Statikus, hogy a halál utáni újratöltést túlélje.
static var checkpoint_index := 0

var is_cancelled := false

@onready var player: CharacterBody2D = $player
@onready var checkpoints: Array[Node] = $Checkpoints.get_children()
@onready var end_window: CanvasLayer = $EndWindow
@onready var play_button: Button = $EndWindow/Center/Panel/Box/PlayButton
@onready var main_menu_button: Button = $EndWindow/Center/Panel/Box/MainMenuButton


func _ready() -> void:
	add_to_group("level_progress")
	$Cel.reached.connect(finish)
	play_button.pressed.connect(load_scene.bind(FIRST_LEVEL_SCENE))
	main_menu_button.pressed.connect(load_scene.bind(MAIN_MENU_SCENE))
	end_window.hide()

	player.global_position = checkpoints[checkpoint_index].global_position
	player.reset_physics_interpolation()


func _exit_tree() -> void:
	get_tree().paused = false

	# Kilépéskor a következő tutorial elölről indul, halálkor nem.
	if not player.is_dead or is_cancelled:
		checkpoint_index = 0


func _physics_process(_delta: float) -> void:
	if player.is_dead or not player.is_on_floor():
		return

	while (
		checkpoint_index + 1 < checkpoints.size()
		and player.global_position.x >= checkpoints[checkpoint_index + 1].global_position.x
	):
		checkpoint_index += 1


# A szünetmenü hívja újrakezdéskor és kilépéskor.
func cancel_run() -> void:
	is_cancelled = true


func finish() -> void:
	get_tree().paused = true
	end_window.show()

	play_button.disabled = true
	main_menu_button.disabled = true
	await get_tree().create_timer(BUTTON_DELAY).timeout
	play_button.disabled = false
	main_menu_button.disabled = false
	play_button.grab_focus()


func load_scene(scene_path: String) -> void:
	var error = get_tree().change_scene_to_file(scene_path)

	if error != OK:
		push_error("Nem sikerült betölteni: " + scene_path)
