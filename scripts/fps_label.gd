extends Label

# FPS számláló. Az Options ablak része, ezért mindenhol ott van, ahol az:
# a főmenüben és a pályák szünetmenüjében. Külön CanvasLayeren van,
# így zárt ablaknál is látszik.

const Settings := preload("res://scripts/settings.gd")


func _ready() -> void:
	visible = Settings.is_on(Settings.SHOW_FPS)


func _process(_delta: float) -> void:
	text = "FPS: %d" % Engine.get_frames_per_second()


# Be- vagy kikapcsolja, és megjegyzi a következő indításra is.
func set_shown(shown: bool) -> void:
	visible = shown
	Settings.set_on(Settings.SHOW_FPS, shown)
