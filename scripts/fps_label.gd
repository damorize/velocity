extends Label

# FPS számláló. Az Options ablak része, ezért mindenhol ott van, ahol az:
# a főmenüben és a pályák szünetmenüjében. Külön CanvasLayeren van,
# így zárt ablaknál is látszik.

const SAVE_PATH := "user://settings.cfg"
const SECTION := "display"
const KEY := "show_fps"


func _ready() -> void:
	visible = load_file().get_value(SECTION, KEY, true) == true


func _process(_delta: float) -> void:
	text = "FPS: %d" % Engine.get_frames_per_second()


# Be- vagy kikapcsolja, és megjegyzi a következő indításra is.
func set_shown(shown: bool) -> void:
	visible = shown

	var file := load_file()
	file.set_value(SECTION, KEY, shown)

	var error := file.save(SAVE_PATH)

	if error != OK:
		push_error("Nem sikerült menteni a beállítást: " + error_string(error))


# Ha még nincs mentés, üres fájlt ad vissza.
func load_file() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	return file
