extends PathFollow2D

@export_group("Movement")
@export var movement_speed: float = 100.0
@export var ping_pong: bool = true

var direction: float = 1.0


func _ready():
	loop = false
	rotates = false
	progress = 0.0


func _physics_process(delta):
	var path = get_parent() as Path2D

	if path == null or path.curve == null:
		return

	var path_length = path.curve.get_baked_length()

	if path_length <= 0.0:
		return

	progress += movement_speed * delta * direction

	if progress >= path_length:
		progress = path_length

		if ping_pong:
			direction = -1.0
		else:
			progress = 0.0

	elif progress <= 0.0:
		progress = 0.0

		if ping_pong:
			direction = 1.0
