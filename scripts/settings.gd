extends RefCounted

# Az Options ablak kapcsolói. Kilépés után is megmaradnak.

const SAVE_PATH := "user://settings.cfg"
const SECTION := "display"

const SHOW_FPS := "show_fps"
const SHOW_GHOST := "show_ghost"


# Ha még nincs elmentve, bekapcsoltnak számít.
static func is_on(key: String) -> bool:
	return load_file().get_value(SECTION, key, true) == true


static func set_on(key: String, on: bool) -> void:
	var file := load_file()
	file.set_value(SECTION, key, on)

	var error := file.save(SAVE_PATH)

	if error != OK:
		push_error("Nem sikerült menteni a beállítást: " + error_string(error))


# Ha még nincs mentés, üres fájlt ad vissza.
static func load_file() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	return file
