extends RefCounted

# Az Options ablak kapcsolói. Kilépés után is megmaradnak.

const SAVE_PATH := "user://settings.cfg"
const SECTION := "display"

const AUDIO_SECTION := "audio"
const VOLUME := "volume"

const SHOW_FPS := "show_fps"
const SHOW_GHOST := "show_ghost"
const FULLSCREEN := "fullscreen"


# Ha még nincs elmentve, bekapcsoltnak számít.
static func is_on(key: String) -> bool:
	return load_file().get_value(SECTION, key, true) == true


static func set_on(key: String, on: bool) -> void:
	save_value(SECTION, key, on)


# Ablakban vagy teljes képernyőn fusson. Mentés nélkül ablakban indul.
static func is_fullscreen() -> bool:
	return load_file().get_value(SECTION, FULLSCREEN, false) == true


static func set_fullscreen(on: bool) -> void:
	save_value(SECTION, FULLSCREEN, on)


# A fő hangerő százalékban.
static func get_volume() -> float:
	var value = load_file().get_value(AUDIO_SECTION, VOLUME, 100.0)

	return clampf(value, 0.0, 100.0) if value is float or value is int else 100.0


static func set_volume(percent: float) -> void:
	save_value(AUDIO_SECTION, VOLUME, percent)


static func save_value(section: String, key: String, value: Variant) -> void:
	var file := load_file()
	file.set_value(section, key, value)

	var error := file.save(SAVE_PATH)

	if error != OK:
		push_error("Nem sikerült menteni a beállítást: " + error_string(error))


# Ha még nincs mentés, üres fájlt ad vissza.
static func load_file() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	return file
