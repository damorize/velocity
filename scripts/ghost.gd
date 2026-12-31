extends AnimatedSprite2D

# A legjobb felvett futás áttetsző visszajátszása. Az Idomero hozza létre
# és lépteti, ezért pontosan a stopperrel együtt indul és áll meg.
# Csak kép: nem ütközik semmivel, és nem hat a játékosra.

const BestTimes := preload("res://scripts/best_times.gd")
const Settings := preload("res://scripts/settings.gd")

const SAVE_FOLDER := "user://ghosts"
const SHADER := preload("res://scripts/ghost.gdshader")

var player: CharacterBody2D
var player_sprite: AnimatedSprite2D
var level_path := ""

# Visszajátszás: üres, ha ehhez a pályához nincs használható felvétel.
var playback := {}
var step := 0

# Felvétel a mostani futásról, fizikai képkockánként egy elem.
var positions := PackedVector2Array()
var animations := PackedStringArray()
var frames := PackedInt32Array()
var flips := PackedByteArray()


func setup(new_player: CharacterBody2D, new_level_path: String) -> void:
	player = new_player
	player_sprite = player.sprite
	level_path = new_level_path
	playback = load_playback()


func _ready() -> void:
	add_to_group("ghost")

	sprite_frames = player_sprite.sprite_frames
	scale = player_sprite.global_scale
	offset = player_sprite.offset
	texture_filter = player_sprite.texture_filter
	z_index = player.z_index - 1
	material = ShaderMaterial.new()
	material.shader = SHADER

	update_shown()


# Az Options ablak is ezt hívja, így szünet közben is azonnal kapcsol.
func update_shown() -> void:
	visible = (
		not playback.is_empty()
		and step > 0
		and Settings.is_on(Settings.SHOW_GHOST)
	)


# A felvétel és a visszajátszás állása, hogy a halál után folytatódhasson.
func get_progress() -> Dictionary:
	return {
		"step": step,
		"positions": positions,
		"animations": animations,
		"frames": frames,
		"flips": flips,
	}


func set_progress(progress: Dictionary) -> void:
	step = progress.step
	positions = progress.positions
	animations = progress.animations
	frames = progress.frames
	flips = progress.flips
	show_step(step - 1)
	update_shown()


# A stopper minden lépésénél: felveszi a játékost, és lépteti a szellemet.
func advance() -> void:
	record()

	if playback.is_empty():
		return

	show_step(step)
	step += 1

	if step == 1:
		update_shown()


func show_step(index: int) -> void:
	if playback.is_empty() or index < 0:
		return

	# A felvétel végén a célban marad.
	index = mini(index, playback.positions.size() - 1)
	global_position = playback.positions[index]
	flip_h = playback.flips[index] == 1

	if sprite_frames.has_animation(playback.animations[index]):
		animation = playback.animations[index]
		frame = playback.frames[index]


func record() -> void:
	positions.append(player_sprite.global_position)
	animations.append(player_sprite.animation)
	frames.append(player_sprite.frame)
	flips.append(1 if player_sprite.flip_h else 0)


# Célba éréskor: elmenti a futást, ha jobb az eddigi felvételnél,
# vagy ha még nem volt használható felvétel.
func save_if_better(hundredths: int) -> void:
	if positions.is_empty():
		return

	if not playback.is_empty() and hundredths >= playback.time:
		return

	DirAccess.make_dir_recursive_absolute(SAVE_FOLDER)
	var file := FileAccess.open_compressed(
		get_save_path(), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD
	)

	if file == null:
		push_error("Nem sikerült elmenteni a szellemet: " + error_string(
			FileAccess.get_open_error()
		))
		return

	file.store_var({
		"time": hundredths,
		"positions": positions,
		"animations": animations,
		"frames": frames,
		"flips": flips,
	})


# Üres szótárat ad vissza, ha nincs felvétel, sérült, vagy a rekordot
# időközben törölték.
func load_playback() -> Dictionary:
	if not FileAccess.file_exists(get_save_path()):
		return {}

	var file := FileAccess.open_compressed(
		get_save_path(), FileAccess.READ, FileAccess.COMPRESSION_ZSTD
	)

	if file == null or file.get_length() < 8:
		return {}

	var data = file.get_var()

	if not is_valid(data):
		return {}

	var best := BestTimes.get_best(level_path)

	if best == BestTimes.NO_TIME or data.time < best:
		return {}

	return data


func is_valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false

	if not (
		data.get("time") is int
		and data.get("positions") is PackedVector2Array
		and data.get("animations") is PackedStringArray
		and data.get("frames") is PackedInt32Array
		and data.get("flips") is PackedByteArray
	):
		return false

	var count: int = data.positions.size()

	return (
		count > 0
		and data.animations.size() == count
		and data.frames.size() == count
		and data.flips.size() == count
	)


# Pályánként külön fájl, a pálya útvonalából képzett névvel.
func get_save_path() -> String:
	return "%s/%s_%s.ghost" % [
		SAVE_FOLDER,
		level_path.get_file().get_basename(),
		level_path.md5_text().left(8),
	]
