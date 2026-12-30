extends Path2D

# A "mover" node-ot végigvezeti a Path2D pontjain.
# Használat: a pályán jelöld ki ezt a node-ot, és a szerkesztő felső sávjának
# pontrajzoló eszközeivel vedd fel az útvonal pontjait.

@export_group("Movement")
@export var movement_speed: float = 100.0
## Be: a végére érve visszafordul. Ki: a végéről az elejére ugrik,
## ezért kikapcsolva zárt útvonalat rajzolj (az utolsó pont az elsőn legyen).
@export var ping_pong: bool = true

@export_group("Internal")
@export var mover: Node2D

var progress := 0.0
var direction := 1.0


func _ready() -> void:
	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	move_along_path(0.0)


func _physics_process(delta: float) -> void:
	move_along_path(movement_speed * delta)


func move_along_path(distance: float) -> void:
	# Legalább két pont kell, különben egy helyben marad.
	if curve == null or curve.point_count < 2:
		return

	var path_length := curve.get_baked_length()

	if path_length <= 0.0:
		return

	progress += distance * direction

	if ping_pong:
		if progress >= path_length:
			direction = -1.0
		elif progress <= 0.0:
			direction = 1.0

		progress = clampf(progress, 0.0, path_length)
	else:
		progress = fposmod(progress, path_length)

	mover.position = curve.sample_baked(progress)
