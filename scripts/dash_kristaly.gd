extends Area2D

# Dash-kristály: a levegőben felvéve azonnal visszatölti a dasht, majd
# egy idő után újra megjelenik. Ha a dash már töltve van, nem fogy el.

const COLOR := Color("5cf0b0")
const FLOAT_HEIGHT := 2.0
const FLOAT_SPEED := 3.0

## Ennyi másodperc múlva jelenik meg újra.
@export_range(0.1, 30.0, 0.1) var respawn_time: float = 2.5

var respawn_timer := 0.0
var float_time := 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	# A startig ez is áll, így előre nem lehet elhasználni.
	add_to_group("run_cycle")
	# A lebegést képkockánként számoljuk, nem kell a lépések között simítani.
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# Folyamatosan figyel, mert a játékos akkor is felveheti, ha már benne
# van, és csak ott használja el a dashét.
func _physics_process(delta: float) -> void:
	if respawn_timer > 0.0:
		respawn_timer -= delta

		if respawn_timer <= 0.0:
			sprite.frame = 0

		return

	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.refill_dash():
			pick_up(body)
			return


func pick_up(player: Node2D) -> void:
	respawn_timer = respawn_time
	# A kép második kockája az üres körvonal.
	sprite.frame = 1
	player.dust.puff(
		global_position, 14, Vector2.ZERO, COLOR, Vector2(5, 5), Vector2(110, 110)
	)


# Csak a kép lebeg, a hitbox a helyén marad.
func _process(delta: float) -> void:
	float_time += delta
	sprite.position.y = roundf(sin(float_time * FLOAT_SPEED) * FLOAT_HEIGHT)
