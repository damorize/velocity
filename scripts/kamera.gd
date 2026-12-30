extends Camera2D

# Előrenéző kamera: a haladás irányába tolódik, gyorsabb mozgásnál jobban,
# hogy több látsszon abból, ami jön. Függőlegesen szándékosan nem tolódik,
# mert ugrálásnál zavaró lenne. A halál rázkódása az offsetet használja,
# ez a position.x-et, így nem zavarják egymást.

const RUN_SPEED := 300.0
# Ennél nagyobb ugrás egy lépésben már nem mozgás, hanem áthelyezés.
const TELEPORT_DISTANCE := 100.0

## Ennyivel lát előrébb sima futásnál (pixel).
@export_range(0.0, 200.0, 1.0) var run_distance := 45.0
## Ennyivel lát előrébb a leggyorsabb kombóknál (pixel).
@export_range(0.0, 250.0, 1.0) var fast_distance := 120.0
## Ennél a sebességnél éri el a legnagyobb távolságot.
@export_range(301.0, 1500.0, 1.0) var fast_speed := 650.0
## Milyen gyorsan követi az irányváltást. Kisebb szám: lágyabb.
@export_range(1.0, 15.0, 0.1) var follow_speed := 5.0
## Kötélen lendülve ennyiszeres, hogy ne himbálózzon a játékossal.
@export_range(0.0, 1.0, 0.05) var swing_factor := 0.4

var look_ahead := 0.0
var look_ahead_velocity := 0.0

@onready var player: CharacterBody2D = get_parent()
@onready var base_x := position.x
@onready var last_player_x := player.global_position.x


func _physics_process(delta: float) -> void:
	# A tényleges elmozdulás számít: falnak futva nem néz előre.
	var speed := (player.global_position.x - last_player_x) / delta
	last_player_x = player.global_position.x

	if absf(speed * delta) > TELEPORT_DISTANCE:
		return

	if player.is_dead:
		return

	var target := get_wanted_distance(absf(speed)) * signf(speed)

	if player.grapple.hooked != null:
		target *= swing_factor

	# Rugós követés: lágyan indul és áll meg, a rövid dash nem rántja meg.
	look_ahead_velocity += (
		(target - look_ahead) * follow_speed * follow_speed
		- look_ahead_velocity * 2.0 * follow_speed
	) * delta
	look_ahead += look_ahead_velocity * delta

	# Fél pályapixel egy képernyőpixel, így nem remeg a játékos képe.
	position.x = base_x + snappedf(look_ahead, 0.5)


func get_wanted_distance(speed: float) -> float:
	if speed <= RUN_SPEED:
		return run_distance * speed / RUN_SPEED

	var extra := clampf((speed - RUN_SPEED) / (fast_speed - RUN_SPEED), 0.0, 1.0)

	return lerpf(run_distance, fast_distance, extra)
