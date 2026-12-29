extends RefCounted

# A pályák legjobb idejei. A fájl kilépés után is megmarad.
# Az időket századmásodpercben tároljuk, hogy pontosan azt hasonlítsuk össze,
# amit a játékos lát.

const SAVE_PATH := "user://best_times.cfg"
const SECTION := "best_times"
const NO_TIME := -1


# A pálya legjobb ideje századmásodpercben, vagy NO_TIME, ha még nincs.
static func get_best(level_path: String) -> int:
	var value = load_file().get_value(SECTION, level_path, NO_TIME)

	return value if value is int and value >= 0 else NO_TIME


# Elmenti az időt, ha jobb az eddiginél.
static func submit(level_path: String, hundredths: int) -> void:
	var best := get_best(level_path)

	if best != NO_TIME and hundredths >= best:
		return

	var file := load_file()
	file.set_value(SECTION, level_path, hundredths)

	var error := file.save(SAVE_PATH)

	if error != OK:
		push_error("Nem sikerült elmenteni a legjobb időt: " + error_string(error))


# Perc:másodperc.század, például 01:23.45
static func format(hundredths: int) -> String:
	return "%02d:%02d.%02d" % [
		hundredths / 6000, (hundredths / 100) % 60, hundredths % 100
	]


# Ha még nincs mentés, üres fájlt ad vissza.
static func load_file() -> ConfigFile:
	var file := ConfigFile.new()
	file.load(SAVE_PATH)
	return file
