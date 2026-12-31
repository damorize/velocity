extends Area2D

@export_group("Timing")
## Ennyi másodpercig van elrejtve a falban.
@export_range(0.1, 30.0, 0.05) var hidden_time: float = 1.5
## Ennyi másodpercig látszik csak a hegye, mielőtt kiugrik. Ilyenkor még nem öl.
@export_range(0.0, 5.0, 0.05) var warning_time: float = 0.4
## Ennyi másodpercig marad kint.
@export_range(0.1, 30.0, 0.05) var out_time: float = 1.0
## Ennyivel később kezdi az első kört. Több tüskénél ezzel lehet eltolni az ütemet.
@export_range(0.0, 30.0, 0.05) var start_delay: float = 0.0

# A tüske helye a képen: a felső 14 pixelsor üres.
const SPIKE_TOP := 14.0
const SPIKE_HEIGHT := 18.0
# A kép négyszer olyan részletes, mint a pálya pixelei.
const TEXTURE_SCALE := 4.0
const TEXTURE_WIDTH := 32.0
# A fal síkja a jelenet közepéhez képest (fél csempe).
const WALL_Y := 16.0

const WARNING_HEIGHT := 7.0
const HITBOX_WIDTH := 22.0
# A hegyek felett ennyi pixel még nem öl.
const HITBOX_MARGIN := 7.0

const EXTEND_SPEED := 260.0
const RETRACT_SPEED := 70.0

enum State { HIDDEN, WARNING, OUT, RETRACTING }

var state := State.HIDDEN
var timer := 0.0
# Ennyi pixel látszik ki a falból.
var height := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	# Az Idomero megállítja a startig, hogy minden futás üteme azonos legyen.
	add_to_group("run_cycle")
	body_entered.connect(_on_body_entered)

	# Saját példány, mert a mérete tüskénként változik.
	collision_shape.shape = collision_shape.shape.duplicate()

	timer = hidden_time + start_delay
	apply_height()


func _physics_process(delta: float) -> void:
	timer -= delta

	match state:
		State.HIDDEN:
			if timer <= 0.0:
				change_state(State.WARNING, warning_time)

		State.WARNING:
			height = move_toward(height, WARNING_HEIGHT, RETRACT_SPEED * delta)

			if timer <= 0.0:
				change_state(State.OUT, out_time)

		State.OUT:
			height = move_toward(height, SPIKE_HEIGHT, EXTEND_SPEED * delta)

			if timer <= 0.0:
				change_state(State.RETRACTING, 0.0)

		State.RETRACTING:
			height = move_toward(height, 0.0, RETRACT_SPEED * delta)

			if height <= 0.0:
				change_state(State.HIDDEN, hidden_time)

	apply_height()


func change_state(new_state: State, duration: float) -> void:
	state = new_state
	# A túllógó időt átvisszük, hogy az egymás melletti tüskék ne csússzanak el.
	timer = duration + minf(timer, 0.0) if new_state != State.HIDDEN else duration


# Csak a falból kiálló részt rajzolja ki, és a hitbox is akkora.
func apply_height() -> void:
	var visible_height := height

	sprite.visible = visible_height > 0.0
	sprite.region_rect = Rect2(
		0.0, SPIKE_TOP * TEXTURE_SCALE,
		TEXTURE_WIDTH * TEXTURE_SCALE, visible_height * TEXTURE_SCALE
	)
	sprite.position = Vector2(-TEXTURE_WIDTH / 2.0, WALL_Y - visible_height)

	var hitbox_height := visible_height - HITBOX_MARGIN
	var is_deadly := (
		(state == State.OUT or state == State.RETRACTING)
		and visible_height > WARNING_HEIGHT
	)

	if is_deadly:
		collision_shape.shape.size = Vector2(HITBOX_WIDTH, hitbox_height)
		collision_shape.position = Vector2(0.0, WALL_Y - hitbox_height / 2.0)

	collision_shape.disabled = not is_deadly


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
