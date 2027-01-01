extends RefCounted

# A játékos kampója: kiválasztja a legjobb kampópontot, és amíg a gomb
# le van nyomva, a játékos ingaként lendül rajta.
# Az indákon (inda.gd) ugyanígy lendül, de azokba gomb nélkül kapaszkodik,
# és ugrással vagy dashsel engedi el őket.

const ACTION := "grapple"

# Ha kicsit korán nyomja meg a gombot, ennyi ideig még ráakad a pontra.
const BUFFER_TIME := 0.15
# Elengedés után ennyi ideig nem ugyanarra a pontra céloz.
const SAME_POINT_DELAY := 0.5
# A mögötte lévő pontok ennyiszer távolabbinak számítanak.
const BEHIND_PENALTY := 1.8

const REEL_SPEED := 350.0
const SWING_ACCELERATION := 550.0
# A nyilakkal eddig lehet felgyorsulni, dashből ráakadva ennél gyorsabb.
const PUMP_SPEED := 480.0
const MAX_SPEED := 560.0
# Iránnyal akaszkodva legalább ekkora sebességgel indul a lendülés.
const START_SPEED := 220.0
const WIND_FACTOR := 2.0

# Az inda virágát ilyen közelről kapja el (pixel).
const VINE_GRAB_RADIUS := 26.0

const RELEASE_BOOST := 1.1
const JUMP_BOOST := 330.0

# A kötél a játékos keze magasságából indul.
const HAND_OFFSET := Vector2(0.0, -12.0)
# A rajzon itt van a keze jobbra nézve. A kötelet innen húzzuk, a fizika a
# fentivel számol.
const DRAWN_HAND_OFFSET := Vector2(9.0, -5.0)

var player: CharacterBody2D
var target: Node2D = null
var hooked: Node2D = null
var rope_length := 0.0

var last_point: Node2D = null
var same_point_timer := 0.0
var buffer_timer := 0.0


func _init(new_player: CharacterBody2D) -> void:
	player = new_player
	add_input_action()


# Alapgombok: E a billentyűzeten, Y vagy RB a kontrolleren. Ha a Project
# Settings > Input Map alatt van "grapple" művelet, akkor az számít.
static func add_input_action() -> void:
	if InputMap.has_action(ACTION):
		return

	InputMap.add_action(ACTION, 0.5)

	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	InputMap.action_add_event(ACTION, key)

	for index: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_RIGHT_SHOULDER]:
		var button := InputEventJoypadButton.new()
		button.button_index = index
		button.device = -1
		InputMap.action_add_event(ACTION, button)


# Igaz, ha ebben a lépésben a kampó mozgatta a játékost.
func update(direction: float, delta: float) -> bool:
	buffer_timer = maxf(buffer_timer - delta, 0.0)
	same_point_timer = maxf(same_point_timer - delta, 0.0)

	if hooked == null:
		var vine := find_vine()

		if vine != null:
			attach(vine, direction)

	if hooked == null:
		set_target(find_target())

		if Input.is_action_just_pressed(ACTION):
			buffer_timer = BUFFER_TIME

		if (
			target == null
			or buffer_timer <= 0.0
			or not Input.is_action_pressed(ACTION)
		):
			return false

		attach(target, direction)

	if not is_instance_valid(hooked):
		hooked = null
		return false

	# A dash elengedi a kötelet, onnantól a játékos kezeli.
	if Input.is_action_just_pressed("dash") and player.dash_cooldown_left <= 0.0:
		release()
		return false

	if Input.is_action_just_pressed("ui_accept"):
		release()
		player.velocity.y = minf(player.velocity.y, 0.0) - JUMP_BOOST
		player.move_and_slide()
		return true

	if not hooked.is_in_group("vine") and not Input.is_action_pressed(ACTION):
		release()
		player.move_and_slide()
		return true

	swing(direction, delta)
	return true


func get_hand_position() -> Vector2:
	return player.collision_shape.global_position + HAND_OFFSET


func get_drawn_hand_position() -> Vector2:
	var offset := DRAWN_HAND_OFFSET
	offset.x *= player.facing_direction

	return player.collision_shape.global_position + offset


func set_target(point: Node2D) -> void:
	if target == point:
		return

	if is_instance_valid(target):
		target.is_targeted = false

	target = point

	if target != null:
		target.is_targeted = true


# A legközelebbi elérhető pont, de az előtte lévőket részesíti előnyben.
func find_target() -> Node2D:
	# Guggolva, alacsony helyen nem lehet kampózni.
	if player.slide_hitbox_active:
		return null

	var hand := get_hand_position()
	var best: Node2D = null
	var best_score := INF

	for point: Node2D in player.get_tree().get_nodes_in_group("grapple_point"):
		if point == last_point and same_point_timer > 0.0:
			continue

		var to_point := point.global_position - hand
		var score := to_point.length()

		# Csak feljebb lévő pontról lehet lelógni.
		if score > point.reach or to_point.y > -8.0:
			continue

		if to_point.x * player.facing_direction < -16.0:
			score *= BEHIND_PENALTY

		if score < best_score and can_see(hand, point.global_position):
			best = point
			best_score = score

	return best


# A levegőben elért inda. Elengedés után egy ideig nem kapja el újra.
func find_vine() -> Node2D:
	if player.slide_hitbox_active or player.is_on_floor():
		return null

	var hand := get_hand_position()

	for vine: Node2D in player.get_tree().get_nodes_in_group("vine"):
		if vine == last_point and same_point_timer > 0.0:
			continue

		if hand.distance_to(vine.get_grab_position()) < VINE_GRAB_RADIUS:
			return vine

	return null


func can_see(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = [player.get_rid()]

	return player.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func attach(point: Node2D, direction: float) -> void:
	set_target(null)
	hooked = point
	buffer_timer = 0.0

	var rope := get_hand_position() - hooked.global_position
	rope_length = rope.length()

	player.prepare_for_grapple()

	# Csak a kötélre merőleges sebesség marad meg.
	var tangent := get_tangent(rope)
	var speed: float = player.velocity.dot(tangent)

	if direction != 0.0 and speed * direction < START_SPEED:
		speed = START_SPEED * signf(direction)

	player.velocity = tangent * clampf(speed, -MAX_SPEED, MAX_SPEED)


# A kötélre merőleges irány, ami jobbra mutat, amikor a játékos lelóg.
func get_tangent(rope: Vector2) -> Vector2:
	return Vector2(rope.y, -rope.x).normalized()


func swing(direction: float, delta: float) -> void:
	var rope := get_hand_position() - hooked.global_position
	var tangent := get_tangent(rope)
	var velocity: Vector2 = player.velocity

	velocity += player.get_gravity() * delta
	velocity += player.get_wind() * WIND_FACTOR * delta

	# A nyilakkal lehet hajtani, de csak amíg a pont alatt van.
	if rope.y > 0.0 and velocity.dot(tangent) * direction < PUMP_SPEED:
		velocity += tangent * direction * SWING_ACCELERATION * delta

	var wanted_length := minf(rope_length, hooked.rope_length)
	rope_length = move_toward(rope_length, wanted_length, REEL_SPEED * delta)

	# A kötélnél messzebb nem kerülhet: visszahúzzuk a körívre.
	var next_rope := (rope + velocity * delta).limit_length(rope_length)

	player.velocity = (next_rope - rope) / delta
	player.move_and_slide()

	rope = get_hand_position() - hooked.global_position

	# Ha falba akadt, ne rántsa át rajta a kötél.
	rope_length = maxf(rope_length, rope.length() - 1.0)

	# Feszes kötélnél csak a körív menti sebesség marad.
	if rope.length() > rope_length - 1.0:
		tangent = get_tangent(rope)
		player.velocity = tangent * clampf(
			player.velocity.dot(tangent), -MAX_SPEED, MAX_SPEED
		)

	hooked.show_rope(get_drawn_hand_position(), delta)


func release() -> void:
	drop()
	player.velocity *= RELEASE_BOOST
	player.finish_grapple()


# Lendület nélkül elengedi, például halálkor.
func drop() -> void:
	if is_instance_valid(hooked):
		hooked.hide_rope()

	last_point = hooked
	same_point_timer = SAME_POINT_DELAY
	hooked = null
	set_target(null)
