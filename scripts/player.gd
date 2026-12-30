
extends CharacterBody2D

const Grapple := preload("res://scripts/kampo.gd")
const Dust := preload("res://scripts/por.gd")

const SPEED = 300.0
const JUMP_VELOCITY = -220.0
const JUMP_HOLD_FORCE = 800.0
const MAX_JUMP_HOLD_TIME = 0.25
const MAX_JUMPS = 2

# DASH
const DASH_SPEED = 1700.0
const DASH_DURATION = 0.1
const DASH_COOLDOWN = 1
const GHOST_INTERVAL = 0.045
const GHOST_DURATION = 0.22

# WALL SLIDE
const WALL_SLIDE_SPEED = 100.0
const WALL_SLIDE_GRAVITY = 0.45
# Ennyivel nyomjuk a falhoz, ha nincs irány lenyomva, hogy ne váljon le róla.
const WALL_STICK_SPEED = 20.0

# ICE
# Jégen lassabban gyorsul és fordul, és irány nélkül sokáig csúszik tovább.
const ICE_ACCELERATION = 600.0
const ICE_FRICTION = 200.0
const ICE_SLIDE_FRICTION = 100.0
const ICE_WALL_SLIDE_SPEED = 350.0
const ICE_WALL_SLIDE_GRAVITY = 0.9

# SLIME
# Slime-os talajon lassabban fut és alacsonyabbat ugrik, a falán alig csúszik.
# A dash kiszakítja belőle.
const SLIME_SPEED_MULTIPLIER = 0.4
const SLIME_JUMP_MULTIPLIER = 0.7
const SLIME_SLIDE_FRICTION = 2000.0
const SLIME_WALL_SLIDE_SPEED = 35.0

# WIND
# Ilyen gyorsan veszi át az oldalszél sebességét, és ennyivel lassul le utána.
const WIND_ACCELERATION = 600.0
# A felfelé fújó szél gyorsítása. A gravitációnál nagyobb, különben nem emelne.
const WIND_LIFT_ACCELERATION = 900.0
# A lefelé fújó szél plusz gravitációja, a szél erejének ennyiszerese.
const WIND_DOWN_GRAVITY = 4.0

# GRAPPLE
# A kampóról elengedve megmarad a lendület, a levegőben csak lassan változik.
const SWING_AIR_ACCELERATION = 700.0
const SWING_AIR_FRICTION = 150.0

# WALL JUMP
const WALL_JUMP_HORIZONTAL = 400.0
const WALL_JUMP_VERTICAL = -220.0
const WALL_JUMP_LOCK_TIME = 0.12

# GROUND SLIDE
const SLIDE_SPEED = 400.0
const SLIDE_DURATION = 0.45
const SLIDE_FRICTION = 600.0
const SLIDE_MIN_SPEED = 150.0
const SLIDE_HITBOX_WIDTH = 28.0
# A lelógó tüskék alatt 16 pixel hely van, ennél legyen alacsonyabb.
const SLIDE_HITBOX_HEIGHT = 14.0

# CROUCH
# A guggoló sprite magasságához igazítva, a szélesség a normál hitboxé.
const CROUCH_HITBOX_HEIGHT = 27.0

# JUMP BUFFER
const JUMP_BUFFER_TIME = 0.12

# COYOTE TIME
# Peremről lelépve ennyi ideig még földi ugrásnak számít az ugrás.
const COYOTE_TIME = 0.1

# DUST
# Ennél lassabb leérkezésnél nem porzik.
const DUST_MIN_LAND_SPEED = 120.0
const DUST_INTERVAL = 0.04

var ghost_timer := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var normal_hitbox_height := 0.0
var normal_hitbox_size := Vector2.ZERO
var normal_hitbox_position := Vector2.ZERO
var slide_hitbox_active := false

var jump_count := 0
var jump_animation_started := false
var jump_hold_timer := 0.0
var jump_holding := false
var jump_buffer_timer := 0.0
var coyote_timer := 0.0

var was_on_floor := true
var landing := false

var facing_direction := 1.0

var is_dashing := false
var dash_time_left := 0.0
var dash_cooldown_left := 0.0
var air_dash_used := false

var is_wall_sliding := false
# Melyik oldalon csúszott utoljára (-1 bal, 1 jobb, 0 = nem csúszik).
# Hézagos falon ezzel találja meg újra a falat a hézag után.
var wall_slide_side := 0.0

var is_on_ice := false
var is_on_ice_wall := false
var is_on_slime := false
var is_on_slime_wall := false
# Jégről lelépve vagy elugorva a levegőben is megmarad a lendület,
# amíg nem irányít, vagy hozzá nem ér máshoz.
var has_ice_momentum := false

var dust: Dust
var dust_timer := 0.0

var grapple: Grapple
var has_swing_momentum := false

# A szélzónák, amikben éppen benne van. A zónák jelentkeznek be és ki.
var wind_zones: Array[Area2D] = []
var wind_velocity := 0.0

var is_sliding := false
var slide_timer := 0.0

var wall_jump_lock_timer := 0.0

# Gomba dobta fel, és még gyorsabban emelkedik, mint egy sima ugrás.
var is_launched := false

var is_dead := false


func _ready() -> void:
	# Süllyedő platformról ugorva a platform sebessége ne húzza le a játékost,
	# az emelkedő platform lendületét viszont kapja meg.
	platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY

	grapple = Grapple.new(self)
	dust = Dust.new()
	add_child(dust)

	if collision_shape.shape == null:
		push_error("A CollisionShape2D-nek nincs Shape beállítva!")
		return

	# Saját példány, hogy ne módosítsuk a többi karakter hitboxát.
	collision_shape.shape = collision_shape.shape.duplicate()

	if collision_shape.shape is RectangleShape2D:
		normal_hitbox_size = collision_shape.shape.size
		normal_hitbox_height = normal_hitbox_size.y
		normal_hitbox_position = collision_shape.position
	else:
		push_error("A slide hitboxhoz RectangleShape2D szükséges!")
	sprite.position.x = 0.0
	


func _physics_process(delta: float) -> void:

		# HALÁL ALATTI MOZGÁS
	if is_dead:
		if not is_on_floor():
			velocity.x = 0.0
			velocity.y += get_gravity().y * delta
		else:
			velocity = Vector2.ZERO

		move_and_slide()
		return
	
	# Ha a slide véget ért, megpróbálunk felállni.
	if slide_hitbox_active and not is_sliding:
		set_slide_hitbox(false)

	# Guggol: a slide véget ért, de nincs hely felállni.
	# Ilyenkor nem lehet ugrani és dashelni.
	var is_crouching := slide_hitbox_active and not is_sliding

	# IDŐZÍTŐK
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	wall_jump_lock_timer = maxf(wall_jump_lock_timer - delta, 0.0)

	var direction := Input.get_axis("ui_left", "ui_right")

	# KAMPÓ
	# Amíg a kötélen lóg, a kampó mozgatja a játékost.
	if grapple.update(direction, delta):
		after_grapple_move()
		return

	# IRÁNY
	if not is_wall_sliding and not is_dashing and not is_sliding:
		if direction != 0:
			facing_direction = sign(direction)
			sprite.flip_h = facing_direction < 0

	# TALAJON VISSZATÖLTÉS
	if is_on_floor():
		jump_count = 0
		air_dash_used = false
		coyote_timer = COYOTE_TIME

	# COYOTE TIME LEJÁRTA
	# Ha ugrás nélkül esett le, a földi ugrás elveszik.
	elif coyote_timer > 0.0:
		coyote_timer -= delta

		if coyote_timer <= 0.0 and jump_count == 0 and not is_wall_sliding:
			jump_count = 1

	# UGRÁS BUFFER
	if Input.is_action_just_pressed("ui_accept"):
		jump_buffer_timer = JUMP_BUFFER_TIME

	if Input.is_action_just_released("ui_accept"):
		jump_holding = false

	# DASH INDÍTÁSA
	if Input.is_action_just_pressed("dash") and not is_dashing and not is_sliding and not is_crouching:
		if dash_cooldown_left <= 0.0:
			if is_on_floor() or not air_dash_used:
				is_dashing = true
				is_wall_sliding = false
				dash_time_left = DASH_DURATION
				dash_cooldown_left = DASH_COOLDOWN
				jump_holding = false
				jump_buffer_timer = 0.0

				if not is_on_floor():
					air_dash_used = true

				ghost_timer = 0.0
				velocity = Vector2(facing_direction * DASH_SPEED, 0.0)
				create_dash_ghost()

	# DASH KEZELÉSE
	if is_dashing:
		dash_time_left -= delta
		velocity = Vector2(facing_direction * DASH_SPEED, 0.0)

		ghost_timer += delta

		if ghost_timer >= GHOST_INTERVAL:
			ghost_timer = 0.0
			create_dash_ghost()

		if dash_time_left <= 0.0:
			is_dashing = false
			# Jégen a dash végén sem áll meg egy helyben.
			velocity.x = facing_direction * SPEED if is_on_ice else 0.0

	# GROUND SLIDE INDÍTÁSA
	if Input.is_action_just_pressed("slide") and not is_dashing and not is_sliding:
		if is_on_floor() and absf(velocity.x) >= SLIDE_MIN_SPEED:
			if set_slide_hitbox(true):
				is_sliding = true
				slide_timer = SLIDE_DURATION
				velocity.x = facing_direction * SLIDE_SPEED
				jump_holding = false
				jump_buffer_timer = 0.0

	# GROUND SLIDE KEZELÉSE
	if is_sliding and not is_dashing:
		slide_timer -= delta
		
		velocity.x = move_toward(
			velocity.x,
			0.0,
			get_slide_friction() * delta
		)

		if slide_timer <= 0.0 or not is_on_floor():
			is_sliding = false
			set_slide_hitbox(false)

	# WALL SLIDE ÉRZÉKELÉS
	is_wall_sliding = (
		not is_on_floor()
		and is_on_wall()
		and velocity.y > 0.0
		and not is_dashing
		and not is_sliding
	)

	# WALL SLIDE ÉS SPRITE POZÍCIÓ
	if is_wall_sliding:
		var wall_normal := get_wall_normal()

		facing_direction = -sign(wall_normal.x)
		sprite.flip_h = facing_direction < 0

		if facing_direction < 0:
			sprite.position.x = -4.0
		else:
			sprite.position.x = -4.0

	else:
	# Normál sprite pozíció irány szerint
		if facing_direction < 0:
			sprite.position.x = -8.0
		else:
			sprite.position.x = 0.0

	# GRAVITÁCIÓ
	if not is_on_floor() and not is_dashing:
		var gravity_multiplier := 1.0

		if is_wall_sliding:
			gravity_multiplier = (
				ICE_WALL_SLIDE_GRAVITY if is_on_ice_wall else WALL_SLIDE_GRAVITY
			)

		velocity.y += get_gravity().y * gravity_multiplier * delta

		if is_wall_sliding:
			velocity.y = minf(velocity.y, get_wall_slide_speed())

	# FÜGGŐLEGES SZÉL
	var wind := get_wind()

	if not is_dashing:
		apply_vertical_wind(wind.y, delta)

	# WALL JUMP
	var wall_jump_started := false

	if (
		jump_buffer_timer > 0.0
		and is_on_wall()
		and not is_on_floor()
		and not is_dashing
		and not is_sliding
		and not is_crouching
	):
		var wall_normal := get_wall_normal()

		velocity.x = wall_normal.x * WALL_JUMP_HORIZONTAL
		velocity.y = WALL_JUMP_VERTICAL

		facing_direction = sign(velocity.x)
		sprite.flip_h = facing_direction < 0

		create_wall_jump_dust(wall_normal.x)

		# Egy további levegőbeli ugrás marad.
		jump_count = 1

		jump_buffer_timer = 0.0
		jump_hold_timer = 0.0
		jump_holding = true
		jump_animation_started = false

		wall_jump_lock_timer = WALL_JUMP_LOCK_TIME
		is_wall_sliding = false
		wall_jump_started = true

	# A feldobás eleje alatt az ugrás gomb ne fékezze le a játékost.
	if is_launched and velocity.y >= JUMP_VELOCITY:
		is_launched = false

	# NORMÁL UGRÁS ÉS DOUBLE JUMP
	if (
		jump_buffer_timer > 0.0
		and not is_launched
		and not is_dashing
		and not is_sliding
		and not is_crouching
		and not wall_jump_started
	):
		if jump_count < MAX_JUMPS:
			velocity.y = JUMP_VELOCITY

			if is_on_slime:
				velocity.y *= SLIME_JUMP_MULTIPLIER

			create_jump_dust(jump_count == 0)
			jump_count += 1

			jump_animation_started = false
			jump_hold_timer = 0.0
			jump_holding = true
			jump_buffer_timer = 0.0
			is_wall_sliding = false

	# UGRÁSMAGASSÁG SZABÁLYOZÁSA
	if jump_holding and not is_dashing and not is_sliding:
		if (
			Input.is_action_pressed("ui_accept")
			and jump_hold_timer < MAX_JUMP_HOLD_TIME
			and velocity.y < 0.0
		):
			velocity.y -= JUMP_HOLD_FORCE * delta
			jump_hold_timer += delta
		else:
			jump_holding = false

	# DASH MOZGÁS
	if is_dashing:
		velocity.x = facing_direction * DASH_SPEED

	# SLIDE MOZGÁS
	elif is_sliding:
		# Normál sprite pozíció irány szerint
		if facing_direction < 0:
			sprite.position.x = 2.0
		else:
			sprite.position.x = -10.0
	
	# SZŰK HELYEN MOZGÁS, AMÍG NEM TUD FELÁLLNI
	elif slide_hitbox_active:
		landing = false
		if is_on_ice:
			move_on_ice(direction, SPEED * 0.45, delta)
		elif direction != 0:
			velocity.x = direction * get_run_speed() * 0.45
		else:
			velocity.x = move_toward(
				velocity.x,
				0.0,
				SPEED
		)
	# WALL JUMP LENDÜLET
	elif wall_jump_lock_timer > 0.0:
		pass

	# KAMPÓ UTÁNI LENDÜLET
	elif has_swing_momentum:
		move_with_swing_momentum(direction, delta)

	# JÉGEN MOZGÁS
	elif is_on_ice and is_on_floor():
		move_on_ice(direction, SPEED, delta)

	# NORMÁL MOZGÁS
	else:
		if direction != 0:
			velocity.x = direction * get_run_speed()
		elif is_wall_beside(delta):
			velocity.x = wall_slide_side * WALL_STICK_SPEED
		elif has_ice_momentum:
			velocity.x = move_toward(velocity.x, 0.0, ICE_FRICTION * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED)

	# Aki irányít, ugrik, dashel vagy talajt ért, az elengedte a falat.
	if (
		direction != 0
		or is_on_floor()
		or is_dashing
		or velocity.y < 0.0
	):
		wall_slide_side = 0.0

	# HITBOX VÍZSZINTES TÜKRÖZÉSE
	collision_shape.position.x = normal_hitbox_position.x
	
	# FIZIKAI MOZGÁS
	var position_before := global_position
	var fall_speed := velocity.y
	move_with_wind(wind.x, delta)
	update_surface(direction)

	if is_dashing:
		hit_hazards_on_path(position_before)

		if is_dead:
			return

	# GOMBA
	if bounce_on_landing():
		return

	# WALL SLIDE FRISSÍTÉSE
	is_wall_sliding = (
		not is_on_floor()
		and is_on_wall()
		and velocity.y > 0.0
		and not is_dashing
		and not is_sliding
	)

	if is_wall_sliding:
		var wall_normal := get_wall_normal()
		facing_direction = -sign(wall_normal.x)
		sprite.flip_h = facing_direction < 0
		wall_slide_side = facing_direction
		velocity.y = minf(velocity.y, get_wall_slide_speed())
		air_dash_used = false
		jump_holding = false
		landing = true
		jump_count = 0

	# LAND ÉRZÉKELÉS
	if not was_on_floor and is_on_floor():
		create_land_dust(fall_speed)
		landing = true
		jump_count = 0
		air_dash_used = false
		jump_holding = false

	was_on_floor = is_on_floor()

	create_sliding_dust(delta)

	# ANIMÁCIÓK
	update_animation()


# Dash közben egy lépés nagyobb, mint egy lézersugár vagy lövedék, ezért
# az egész megtett utat megnézzük, nem csak azt, ahova érkezett.
func hit_hazards_on_path(position_before: Vector2) -> void:
	var size := collision_shape.shape.get_rect().size
	var center := collision_shape.global_position
	var motion := global_position - position_before

	var path := RectangleShape2D.new()
	path.size = size + motion.abs()

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = path
	query.transform = Transform2D(0.0, center - motion / 2.0)
	query.collide_with_areas = true
	query.collide_with_bodies = false

	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider.is_in_group("thin_hazard"):
			hit.collider.hit_body(self)


# Minden más mozgást leállít, mielőtt a kampó átveszi az irányítást.
func prepare_for_grapple() -> void:
	is_dashing = false
	is_sliding = false
	is_wall_sliding = false
	is_launched = false
	is_on_ice = false
	is_on_ice_wall = false
	is_on_slime = false
	is_on_slime_wall = false
	has_ice_momentum = false
	has_swing_momentum = false
	jump_holding = false
	landing = false
	wall_slide_side = 0.0
	wall_jump_lock_timer = 0.0
	coyote_timer = 0.0
	wind_velocity = 0.0


# Elengedés után még egy ugrás és egy dash jár a levegőben.
func finish_grapple() -> void:
	has_swing_momentum = true
	jump_count = 1
	jump_buffer_timer = 0.0
	air_dash_used = false
	jump_animation_started = false


func after_grapple_move() -> void:
	if absf(velocity.x) > 30.0:
		facing_direction = signf(velocity.x)
		sprite.flip_h = facing_direction < 0

	sprite.position.x = -8.0 if facing_direction < 0 else 0.0
	sprite.speed_scale = 1.0
	was_on_floor = is_on_floor()

	if not bounce_on_landing():
		play_animation("jump" if velocity.y < 0.0 else "fall")


# A futásnál gyorsabb lendületet nem veszi el, csak ha ellene irányít.
func move_with_swing_momentum(direction: float, delta: float) -> void:
	var change := SWING_AIR_ACCELERATION

	if direction == 0.0 or (
		velocity.x * direction > 0.0 and absf(velocity.x) > SPEED
	):
		change = SWING_AIR_FRICTION

	velocity.x = move_toward(velocity.x, direction * SPEED, change * delta)


# Az összes zóna együtt, így a szembe fújók kioltják egymást.
func get_wind() -> Vector2:
	var wind := Vector2.ZERO

	for zone in wind_zones:
		wind += zone.get_wind()

	return wind


func apply_vertical_wind(wind_speed: float, delta: float) -> void:
	if wind_speed > 0.0 and not is_on_floor():
		velocity.y += wind_speed * WIND_DOWN_GRAVITY * delta

	# Csak a szél sebességéig emel, a gyorsabb ugrást nem fékezi.
	elif wind_speed < 0.0 and velocity.y > wind_speed:
		var lift := WIND_LIFT_ACCELERATION

		# A gravitációt is le kell győznie.
		if not is_on_floor():
			lift += get_gravity().y

		velocity.y = maxf(velocity.y - lift * delta, wind_speed)


# Az oldalszél a futás sebességéhez adódik, de csak a lépés idejére,
# hogy a játékos saját sebessége (jégen, slide közben) ne keveredjen vele.
func move_with_wind(wind_speed: float, delta: float) -> void:
	if is_on_slime:
		wind_speed *= SLIME_SPEED_MULTIPLIER

	wind_velocity = move_toward(
		wind_velocity, wind_speed, WIND_ACCELERATION * delta
	)

	if is_dashing or wind_velocity == 0.0:
		move_and_slide()
		return

	velocity.x += wind_velocity
	var speed_with_wind := velocity.x
	move_and_slide()

	# Falnak ütközve a sebesség elveszett, abból már nem kell levonni.
	if is_equal_approx(velocity.x, speed_with_wind):
		velocity.x -= wind_velocity
	else:
		wind_velocity = 0.0


# Jégen a sebesség csak fokozatosan változik.
func move_on_ice(direction: float, max_speed: float, delta: float) -> void:
	var change := ICE_FRICTION if direction == 0.0 else ICE_ACCELERATION
	velocity.x = move_toward(velocity.x, direction * max_speed, change * delta)


func get_run_speed() -> float:
	return SPEED * SLIME_SPEED_MULTIPLIER if is_on_slime else SPEED


func get_slide_friction() -> float:
	if is_on_slime:
		return SLIME_SLIDE_FRICTION

	return ICE_SLIDE_FRICTION if is_on_ice else SLIDE_FRICTION


# Megnézi, hogy jeges vagy slime-os-e a talaj és a fal.
# A slime a jeget is befedi, ezért azon már nem csúszik.
func update_surface(direction: float) -> void:
	is_on_slime = is_on_floor() and is_touching(Vector2.DOWN, "slime")
	is_on_ice = (
		is_on_floor() and not is_on_slime and is_touching(Vector2.DOWN, "ice")
	)

	var wall_side := -get_wall_normal() if is_on_wall_only() else Vector2.ZERO
	is_on_slime_wall = is_on_wall_only() and is_touching(wall_side, "slime")
	is_on_ice_wall = (
		is_on_wall_only()
		and not is_on_slime_wall
		and is_touching(wall_side, "ice")
	)

	if is_on_floor() or is_on_wall() or is_dashing:
		has_swing_momentum = false

	if is_on_ice:
		has_ice_momentum = true
	elif is_on_floor() or is_on_wall() or is_dashing or direction != 0.0:
		has_ice_momentum = false


# A hitboxot 2 pixellel eltolva megnézi, van-e ott jég vagy slime.
# Két blokk határán mindkettőt látja, elég, ha az egyik olyan.
func is_touching(side: Vector2, group: String) -> bool:
	var rectangle := collision_shape.shape as RectangleShape2D

	if rectangle == null:
		return false

	# Az irányra merőlegesen picit keskenyebb, hogy a sarkot ne vegye falnak.
	var probe := RectangleShape2D.new()
	probe.size = rectangle.size - side.orthogonal().abs()

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.transform = collision_shape.global_transform.translated(side * 2.0)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.collide_with_areas = group == "slime"

	for hit in get_world_2d().direct_space_state.intersect_shape(query, 8):
		if not hit.collider is Node2D or not hit.collider.is_in_group(group):
			continue

		# A slime csak azt az oldalt teszi ragacsossá, amelyikre rakták.
		var up: Vector2 = -hit.collider.global_transform.y.normalized()

		if group != "slime" or up.dot(side) < -0.7:
			return true

	return false


func get_wall_slide_speed() -> float:
	if is_on_slime_wall:
		return SLIME_WALL_SLIDE_SPEED

	return ICE_WALL_SLIDE_SPEED if is_on_ice_wall else WALL_SLIDE_SPEED


# Van-e még fal azon az oldalon, ahol csúszott?
# A következő lépés helyén is megnézzük, különben a fal végénél
# a hézagba tolnánk a játékost, és megállna az alatta lévő peremen.
func is_wall_beside(delta: float) -> bool:
	if wall_slide_side == 0.0 or is_on_floor() or velocity.y <= 0.0:
		return false

	var side := Vector2(wall_slide_side, 0.0)
	var next_transform := global_transform.translated(
		Vector2(0.0, velocity.y * delta)
	)

	return test_move(global_transform, side) and test_move(next_transform, side)


# HITBOX KEZELÉS
# true = slide hitbox
# false = normál hitbox, vagy ha nincs hely felállni, akkor guggoló hitbox

func set_slide_hitbox(active: bool) -> bool:
	if not collision_shape.shape is RectangleShape2D:
		return false

	var wide_size := Vector2(SLIDE_HITBOX_WIDTH, SLIDE_HITBOX_HEIGHT)
	var narrow_size := Vector2(normal_hitbox_size.x, SLIDE_HITBOX_HEIGHT)

	if active:
		if not slide_hitbox_active:
			# Fal mellett a széles hitbox a falba lógna, ott keskeny marad.
			if not try_hitbox_size(wide_size):
				apply_hitbox_size(narrow_size)

			slide_hitbox_active = true

		return true

	# Megpróbálunk felállni.
	if try_hitbox_size(normal_hitbox_size):
		slide_hitbox_active = false
		return true

	# Nincs hely felállni: guggolás.
	# Ha még guggolni sem fér el, marad a lapos slide hitbox.
	if not try_hitbox_size(Vector2(normal_hitbox_size.x, CROUCH_HITBOX_HEIGHT)):
		if not try_hitbox_size(wide_size):
			apply_hitbox_size(narrow_size)

	return false


# Beállítja a méretet, és megnézi, hogy tényleg elfér-e.
# A pár pixeles átfedés is foglaltnak számít, különben a motor
# kilökné a játékost a falból.
func try_hitbox_size(new_size: Vector2) -> bool:
	apply_hitbox_size(new_size)

	# Kicsit megemelve vizsgáljuk, hogy a talaj ne számítson akadálynak.
	var test_transform := global_transform.translated(Vector2(0.0, -0.1))

	return not test_move(test_transform, Vector2.ZERO, null, 0.001, true)


# Átméretezi a hitboxot úgy, hogy az alja (a talp) a helyén maradjon.
func apply_hitbox_size(new_size: Vector2) -> void:
	var rectangle := collision_shape.shape as RectangleShape2D

	rectangle.size = new_size
	collision_shape.position = Vector2(
		normal_hitbox_position.x,
		normal_hitbox_position.y + (normal_hitbox_size.y - new_size.y) / 2.0
	)


func update_animation() -> void:
	if sprite.sprite_frames == null:
		return

	# Slime-on a futás animációja is lelassul.
	sprite.speed_scale = 0.5 if is_on_slime and not is_dashing else 1.0

	# DASH
	if is_dashing:
		play_animation("dash")
		return

	# GROUND SLIDE
	if is_sliding:
		play_animation("slide")
		return

	# WALL SLIDE
	if is_wall_sliding:
		play_animation("wall_slide")
		return

	# LAND
	if landing:
		if sprite.animation == "land" and sprite.is_playing():
			return

		landing = false

	# LEVEGŐBEN
	if not is_on_floor():
		if velocity.y < 0.0:
			if jump_count == 2 and sprite.sprite_frames.has_animation("double_jump"):
				play_animation("double_jump")

			elif not jump_animation_started:
				play_animation("jump")
				jump_animation_started = true
		else:
			play_animation("fall")

	# FÖLDÖN
	else:
		jump_animation_started = false
	
	# GUGGOLVA MOZGÁS, AMÍG NEM TUD FELÁLLNI
		if slide_hitbox_active:
			if absf(velocity.x) > 10.0:
				play_animation("crouch_walk")
			else:
				play_animation("crouch_idle")
	
		# Jégen gombnyomás nélkül csak csúszik, nem fut.
		elif is_on_ice and Input.get_axis("ui_left", "ui_right") == 0.0:
			play_animation("idle")

		elif absf(velocity.x) > 10.0:
			play_animation("run")
		else:
			play_animation("idle")


func play_animation(animation_name: String) -> void:
	if sprite.sprite_frames == null:
		return

	if not sprite.sprite_frames.has_animation(animation_name):
		return

	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)


# POR
# A talaj vagy a fal anyagához illő színű.
func get_dust_color() -> Color:
	if is_on_slime or is_on_slime_wall:
		return Dust.SLIME

	return Dust.ICE if is_on_ice or is_on_ice_wall else Dust.DUST


func get_feet_position() -> Vector2:
	var half_height := collision_shape.shape.get_rect().size.y / 2.0

	return collision_shape.global_position + Vector2(0.0, half_height - 1.0)


# Minél nagyobbat esett, annál több por száll fel kétoldalt.
func create_land_dust(fall_speed: float) -> void:
	if fall_speed < DUST_MIN_LAND_SPEED:
		return

	var strength := clampf(fall_speed / 600.0, 0.35, 1.0)

	for side: float in [-1.0, 1.0]:
		dust.puff(
			get_feet_position() + Vector2(side * 5.0, 0.0),
			roundi(9.0 * strength),
			Vector2(side * 130.0 * strength, -20.0),
			get_dust_color()
		)


func create_jump_dust(from_ground: bool) -> void:
	# A levegőbeli ugrásnál csak egy kis pamacs marad alatta.
	if from_ground:
		dust.puff(
			get_feet_position(), 9, Vector2(-velocity.x * 0.2, -15.0),
			get_dust_color(), Vector2(7, 1), Vector2(55, 10)
		)
	else:
		dust.puff(
			get_feet_position(), 6, Vector2(0.0, 60.0),
			Dust.DUST, Vector2(6, 1), Vector2(35, 10)
		)


func create_wall_jump_dust(away: float) -> void:
	dust.puff(
		get_wall_position(-away), 9, Vector2(away * 60.0, 30.0),
		get_dust_color(), Vector2(1, 7), Vector2(20, 45)
	)


# Falcsúszás és slide közben folyamatosan porzik.
func create_sliding_dust(delta: float) -> void:
	dust_timer -= delta

	if dust_timer > 0.0:
		return

	if is_wall_sliding:
		dust_timer = DUST_INTERVAL * 1.5
		dust.puff(
			get_wall_position(facing_direction), 2,
			Vector2(-facing_direction * 40.0, -30.0),
			get_dust_color(), Vector2(1, 4), Vector2(15, 15)
		)
	elif is_sliding and is_on_floor():
		dust_timer = DUST_INTERVAL
		dust.puff(
			get_feet_position() - Vector2(signf(velocity.x) * 8.0, 0.0), 2,
			Vector2(-signf(velocity.x) * 50.0, -35.0), get_dust_color()
		)


# A fal és a játékos érintkezése, a lába közelében.
func get_wall_position(side: float) -> Vector2:
	var half_width := collision_shape.shape.get_rect().size.x / 2.0

	return get_feet_position() + Vector2(side * half_width, -6.0)


func create_dash_ghost() -> void:
	if sprite.sprite_frames == null:
		return

	var ghost_texture = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)

	if ghost_texture == null:
		return

	var ghost := Sprite2D.new()

	ghost.texture = ghost_texture
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.scale = sprite.global_scale
	ghost.rotation = sprite.global_rotation

	ghost.modulate = Color(0.549, 0.541, 0.52, 0.651)
	ghost.z_index = sprite.z_index - 1

	get_tree().current_scene.add_child(ghost)
	ghost.global_position = sprite.global_position

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		ghost,
		"modulate:a",
		0.0,
		GHOST_DURATION
	)

	tween.parallel().tween_property(
		ghost,
		"scale",
		ghost.scale * 0.85,
		GHOST_DURATION
	)

	tween.tween_callback(ghost.queue_free)

# Ha olyasmire érkeztünk, ami feldob (pl. gomba), szólunk neki.
func bounce_on_landing() -> bool:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()

		if collision.get_normal().y < -0.7 and collider.has_method("bounce"):
			collider.bounce(self)
			return true

	return false


# Feldobja a játékost a megadott magasságba (pixel).
func launch(height: float) -> void:
	grapple.drop()
	has_swing_momentum = false
	velocity.y = -sqrt(2.0 * get_gravity().y * height)

	is_launched = true
	is_dashing = false
	is_sliding = false
	is_wall_sliding = false
	jump_holding = false
	jump_buffer_timer = 0.0
	air_dash_used = false
	landing = false
	was_on_floor = false

	play_animation("jump")
	jump_animation_started = true


# wait_for_floor = false: ha nincs alatta talaj (pl. kiesett a pályáról).
func die(wait_for_floor := true) -> void:
	if is_dead:
		return

	is_dead = true
	grapple.drop()

	# Mozgási képességek leállítása
	velocity.x = 0.0
	is_dashing = false
	is_sliding = false
	is_wall_sliding = false
	jump_holding = false

	# A hitboxot NEM kapcsoljuk ki!
	# Szükségünk van a talajjal való ütközésre.

	# Halálanimáció
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
	else:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "scale", Vector2.ZERO, 0.35)
		tween.tween_property(sprite, "rotation", 1.2, 0.35)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.35)

	create_death_particles()
	shake_camera()

	# Megvárjuk, amíg a karakter leér a talajra.
	var fall_timer := 0.0

	while wait_for_floor and not is_on_floor() and fall_timer < 5.0:
		await get_tree().create_timer(0.05, false).timeout
		fall_timer += 0.05

	# Rövid várakozás a földet érés után.
	await get_tree().create_timer(0.5, false).timeout

	get_tree().reload_current_scene()


func create_death_particles() -> void:
	var effect := Node2D.new()
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position

	var palette: Array[Color] = [
		Color("990006ff"),
		Color("dd3700ff"),
		Color("ff806fff"),
		Color("330800ff"),
		Color("741500ff")
	]

	for i in range(14):
		var pixel := Polygon2D.new()

		pixel.polygon = PackedVector2Array([
			Vector2(0, 0),
			Vector2(4, 0),
			Vector2(4, 4),
			Vector2(0, 4)
		])

		pixel.color = palette[randi() % palette.size()]
		pixel.position = Vector2.ZERO

		effect.add_child(pixel)

		var angle := TAU * float(i) / 14.0
		var distance := randf_range(18.0, 42.0)

		var target_position := Vector2(
			cos(angle) * distance,
			sin(angle) * distance
		)

		var tween := create_tween()
		tween.set_parallel(true)

		tween.tween_property(
			pixel,
			"position",
			target_position,
			0.45
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		tween.tween_property(
			pixel,
			"modulate:a",
			0.0,
			0.45
		)

	get_tree().create_timer(0.6).timeout.connect(
		effect.queue_free
	)


func shake_camera() -> void:
	var camera := get_viewport().get_camera_2d()

	if camera == null:
		return

	var original_offset := camera.offset
	var tween := create_tween()

	for i in range(5):
		var shake := Vector2(
			randf_range(-5.0, 5.0),
			randf_range(-4.0, 4.0)
		)

		tween.tween_property(
			camera,
			"offset",
			original_offset + shake,
			0.04
		)

	tween.tween_property(
		camera,
		"offset",
		original_offset,
		0.08
	)
