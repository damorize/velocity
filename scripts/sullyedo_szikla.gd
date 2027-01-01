extends AnimatableBody2D

# Süllyedő szikla: amíg a játékos rajta áll, egyre mélyebbre merül, ha
# lelép róla, visszaemelkedik a helyére. A node helye a szikla teteje.

const TILE := 32.0
# Az ütköző fél szélessége, és ennyire lehet a talp a szikla tetejétől.
const HALF_WIDTH := 46.0
const TOP_TOLERANCE := 5.0

## Süllyedés a játékos alatt (pixel / másodperc).
@export_range(5.0, 400.0, 5.0) var sink_speed := 55.0
## Visszaemelkedés (pixel / másodperc).
@export_range(5.0, 400.0, 5.0) var rise_speed := 80.0
## Legfeljebb ennyi csempét süllyed.
@export_range(1, 40) var max_depth_in_tiles := 8

var start_position := Vector2.ZERO
var depth := 0.0


func _ready() -> void:
	start_position = position


func _physics_process(delta: float) -> void:
	advance(delta)
	position = start_position + Vector2(0.0, depth)


func advance(delta: float) -> void:
	if is_player_on_top():
		depth = minf(depth + sink_speed * delta, max_depth_in_tiles * TILE)
	else:
		depth = maxf(depth - rise_speed * delta, 0.0)


func is_player_on_top() -> bool:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D

	if player == null or not player.is_on_floor():
		return false

	var shape: CollisionShape2D = player.collision_shape
	var half: Vector2 = shape.shape.size / 2.0
	var center := shape.global_position
	var top: float = get_parent().to_global(start_position).y + depth

	return (
		absf(center.y + half.y - top) < TOP_TOLERANCE
		and absf(center.x - global_position.x) < HALF_WIDTH + half.x
	)
