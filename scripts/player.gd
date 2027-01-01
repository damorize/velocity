
extends CharacterBody2D

const Grapple := preload("res://scripts/kampo.gd")
const Dust := preload("res://scripts/por.gd")
const DashBar := preload("res://scripts/dash_csik.gd")

const SPEED = 300.0
# Pár képkocka alatt gyorsul fel és áll meg: sima, de még pontos.
const RUN_ACCELERATION = 4500.0
const RUN_FRICTION = 5000.0
# A levegőben ennyiszer akkora a gyorsulás.
const AIR_CONTROL = 0.75

# JUMP
# Az ugrás a gomb nyomva tartásáig, de legfeljebb a megadott ideig tartja a
# kezdősebességét. Korán elengedve a gravitáció gyorsabban megfogja.
const JUMP_VELOCITY = -470.0
const MAX_JUMP_HOLD_TIME = 0.09
const AIR_JUMP_VELOCITY = -420.0
const AIR_JUMP_HOLD_TIME = 0.04
const MAX_JUMPS = 2
const JUMP_CUT_GRAVITY = 1.8

# GRAVITY
# A játékosé jóval erősebb a projekt gravitációjánál, így nem lebeg.
const AIR_GRAVITY = 2100.0
# Az ugrás csúcsán, nyomva tartott gombbal egy pillanatra lelassul.
const APEX_SPEED = 100.0
const APEX_GRAVITY = 0.5
const MAX_FALL_SPEED = 540.0
# A lefelé gombot nyomva tartva.
const FAST_FALL_SPEED = 800.0

# FORGIVENESS
# Ennyi pixelnyit elcsúsztatjuk, ha csak a sarkát veri be valaminek.
const CORNER_CORRECTION = 8
# Ennyi pixelre a faltól még működik a fali ugrás.
const WALL_JUMP_REACH = 5.0

# DASH
const DASH_SPEED = 950.0
const DASH_DURATION = 0.15
# Ennyi marad meg belőle a végén, felfelé kevesebb.
const DASH_END_SPEED = 480.0
const DASH_END_SPEED_UP = 220.0
# Indulás előtti pillanatnyi megállás. Az irány csak a végén dől el.
const DASH_FREEZE_TIME = 0.034
# Csak a gombnyomkodás ellen. Újra dashelni földet érés után lehet.
const DASH_COOLDOWN = 0.3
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

# MOMENTUM
# A futásnál gyorsabb mozdulatok (kampó, dash-ugrás, slide-ugrás) lendülete.
# A levegőben lassan fogy, a földön gyorsan: aki időben elugrik, megtartja.
const MOMENTUM_AIR_FRICTION = 150.0
const MOMENTUM_GROUND_FRICTION = 1200.0
const MOMENTUM_TURN_ACCELERATION = 1400.0
# Ennél gyorsabban már utánképet húz.
const MOMENTUM_TRAIL_SPEED = 350.0

# COMBOS
# Dash közben, vagy ennyivel a vége után még dash-ugrás lesz az ugrásból.
const DASH_COMBO_TIME = 0.1
const DASH_JUMP_SPEED = 520.0
# Átlósan lefelé a földbe dashelve lapos, de gyorsabb ugrás lesz belőle.
const LOW_DASH_JUMP_SPEED = 640.0
const LOW_DASH_JUMP_POWER = 0.7
const DASH_SLIDE_SPEED = 560.0
const SLIDE_JUMP_SPEED = 430.0

# WALL JUMP
const WALL_JUMP_HORIZONTAL = 360.0
const WALL_JUMP_VERTICAL = -450.0
const WALL_JUMP_HOLD_TIME = 0.07
const WALL_JUMP_LOCK_TIME = 0.12
# Falpattanás: fal mellett felfelé dashelve, majd ugorva.
const WALL_BOUNCE_VERTICAL = -625.0
const WALL_BOUNCE_REACH = 10.0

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

# SPRITE
# A nagy fej kilóg a hitboxból: fali csúszáskor ennyivel húzzuk el a faltól.
const WALL_SPRITE_GAP = 3.0
# Ennél gyorsabban leérkezve guggol bele a földet érésbe.
const LAND_ANIMATION_SPEED = 250.0
# Dash közben legfeljebb ennyire dől a repülés irányába (fok).
const MAX_DASH_TILT = 75.0

# RESPAWN
# A halál után ennyi idővel már újra lehet játszani.
const RESPAWN_TIME = 0.3

# SLOPES
# Eddig a dőlésig talaj, ennél meredekebben már fal (fok).
const MAX_FLOOR_ANGLE = 50.0
# Ennél laposabb talaj vízszintesnek számít (a normál x része, kb. 5 fok).
const MIN_SLOPE = 0.08
# Lejtőn lefelé a slide eddig a sebességig gyorsul. A gyorsulás a
# meredekséggel nő, 90 foknál lenne ekkora.
const SLOPE_SLIDE_MAX_SPEED = 700.0
const SLOPE_SLIDE_ACCELERATION = 1800.0
# Lapos talajon legfeljebb ennyit tapad lefelé, hogy a peremről leessen.
const MAX_FLAT_SNAP = 14.0

# DUST
# Ennél lassabb leérkezésnél nem porzik.
const DUST_MIN_LAND_SPEED = 120.0
const DUST_INTERVAL = 0.04

var ghost_timer := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sprite_base_y := sprite.position.y
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var normal_hitbox_height := 0.0
var normal_hitbox_size := Vector2.ZERO
var normal_hitbox_position := Vector2.ZERO
var slide_hitbox_active := false

var jump_count := 0
var jump_animation_started := false
# Az utolsó ugrás a falról indult.
var is_wall_jump_animation := false
var jump_hold_timer := 0.0
var jump_holding := false
# A mostani ugrás kezdősebessége, és hogy még tart-e az emelkedése.
var jump_speed := 0.0
var is_jump_rising := false
var jump_buffer_timer := 0.0
var coyote_timer := 0.0

var was_on_floor := true
var landing := false

var facing_direction := 1.0

var is_dashing := false
var dash_time_left := 0.0
var dash_freeze_left := 0.0
# A nyolc irány egyike, egység hosszú.
var dash_direction := Vector2.RIGHT
# Lefelé dashelve ért a földre: ebből lesz a lapos dash-ugrás.
var is_low_dash := false
var dash_cooldown_left := 0.0
var air_dash_used := false
var dash_combo_timer := 0.0
# A dash előtti lendület, hogy a dash ne vegye el.
var speed_before_dash := 0.0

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
var has_momentum := false

# A szélzónák, amikben éppen benne van. A zónák jelentkeznek be és ki.
var wind_zones: Array[Area2D] = []
var wind_velocity := 0.0

var is_sliding := false
# A szögletes hitbox csak a sarkával ér a lejtőhöz: ennyivel van alatta
# középen a talaj, ennyivel kell lejjebb rajzolni a játékost.
var ground_drop := 0.0
var slide_timer := 0.0

var wall_jump_lock_timer := 0.0

# Gomba dobta fel, és még gyorsabban emelkedik, mint egy sima ugrás.
var is_launched := false

var is_dead := false


func _ready() -> void:
	# A kép a fizikai lépések között is mozogjon, így 60 Hz felett is sima.
	get_tree().physics_interpolation = true

	# Süllyedő platformról ugorva a platform sebessége ne húzza le a játékost,
	# az emelkedő platform lendületét viszont kapja meg.
	platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY

	floor_max_angle = deg_to_rad(MAX_FLOOR_ANGLE)

	grapple = Grapple.new(self)
	dust = Dust.new()
	add_child(dust)
	add_child(DashBar.new(self))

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
	place_sprite()


func _physics_process(delta: float) -> void:
	update_constant_speed()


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
	dash_combo_timer = maxf(dash_combo_timer - delta, 0.0)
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
		is_jump_rising = false
		air_dash_used = false
		coyote_timer = COYOTE_TIME

		# A lejtő miatti függőleges sebesség nem ugrás és nem esés.
		if get_slope() != 0.0:
			velocity.y = 0.0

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
				speed_before_dash = velocity.x
				dash_combo_timer = (
					DASH_FREEZE_TIME + DASH_DURATION + DASH_COMBO_TIME
				)
				is_wall_sliding = false
				dash_freeze_left = DASH_FREEZE_TIME
				dash_time_left = DASH_DURATION
				dash_cooldown_left = DASH_COOLDOWN
				jump_holding = false
				is_jump_rising = false
				is_launched = false
				jump_buffer_timer = 0.0

				if not is_on_floor():
					air_dash_used = true

				ghost_timer = 0.0
				create_dash_ghost()

	# DASH KEZELÉSE
	if is_dashing and dash_freeze_left > 0.0:
		dash_freeze_left -= delta

		if dash_freeze_left > 0.0:
			return

		start_dash_movement()

	if is_dashing:
		dash_time_left -= delta
		turn_dash_on_floor()
		velocity = dash_direction * DASH_SPEED

		ghost_timer += delta

		if ghost_timer >= GHOST_INTERVAL:
			ghost_timer = 0.0
			create_dash_ghost()

		if dash_time_left <= 0.0:
			end_dash()

	# GROUND SLIDE INDÍTÁSA
	# Dashből indítva gyorsabb, és a meglévő lendületet is megtartja.
	if Input.is_action_just_pressed("slide") and not is_sliding:
		var is_fast_enough := absf(velocity.x) >= SLIDE_MIN_SPEED

		# Lejtőn állva is el lehet indulni, lefelé.
		if is_on_floor() and (is_fast_enough or get_slope() != 0.0):
			if set_slide_hitbox(true):
				var slide_speed := SLIDE_SPEED

				if not is_fast_enough:
					facing_direction = signf(get_slope())
					sprite.flip_h = facing_direction < 0
					slide_speed = SLIDE_MIN_SPEED
				elif dash_combo_timer > 0.0:
					slide_speed = DASH_SLIDE_SPEED
				elif velocity.x * facing_direction > slide_speed:
					slide_speed = velocity.x * facing_direction

				is_dashing = false
				is_sliding = true
				slide_timer = SLIDE_DURATION
				velocity.x = facing_direction * slide_speed
				jump_holding = false
				jump_buffer_timer = 0.0

	# GROUND SLIDE KEZELÉSE
	if is_sliding and not is_dashing:
		slide_timer -= delta
		update_slide_speed(direction, delta)

		if slide_timer <= 0.0 or not is_on_floor():
			is_sliding = false
			has_momentum = absf(velocity.x) > SPEED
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

	place_sprite()

	# GRAVITÁCIÓ
	if not is_on_floor() and not is_dashing:
		var gravity_multiplier := 1.0

		if is_wall_sliding:
			gravity_multiplier = (
				ICE_WALL_SLIDE_GRAVITY if is_on_ice_wall else WALL_SLIDE_GRAVITY
			)

		var max_fall := (
			FAST_FALL_SPEED if Input.is_action_pressed("ui_down")
			else MAX_FALL_SPEED
		)

		if velocity.y < max_fall:
			velocity.y = minf(
				velocity.y + get_fall_gravity() * gravity_multiplier * delta,
				max_fall
			)
		else:
			velocity.y = move_toward(velocity.y, max_fall, AIR_GRAVITY * delta)

		if is_wall_sliding:
			velocity.y = minf(velocity.y, get_wall_slide_speed())

	# FÜGGŐLEGES SZÉL
	var wind := get_wind()

	if not is_dashing:
		apply_vertical_wind(wind.y, delta)

	# WALL JUMP
	var wall_jump_started := false
	var wall_side := 0.0
	var is_wall_bounce := false

	if (
		jump_buffer_timer > 0.0
		and not is_on_floor()
		and not is_sliding
		and not is_crouching
	):
		is_wall_bounce = (
			dash_combo_timer > 0.0 and dash_direction == Vector2.UP
			and dash_freeze_left <= 0.0
		)

		if is_wall_bounce or not is_dashing:
			wall_side = find_wall_side(
				WALL_BOUNCE_REACH if is_wall_bounce else WALL_JUMP_REACH
			)

	if wall_side != 0.0:
		var wall_normal := Vector2(-wall_side, 0.0)

		is_dashing = false
		is_launched = false
		dash_combo_timer = 0.0
		velocity.x = wall_normal.x * WALL_JUMP_HORIZONTAL
		start_jump(
			WALL_BOUNCE_VERTICAL if is_wall_bounce else WALL_JUMP_VERTICAL,
			WALL_JUMP_HOLD_TIME
		)

		facing_direction = sign(velocity.x)
		sprite.flip_h = facing_direction < 0
		is_wall_jump_animation = true

		create_wall_jump_dust(wall_normal.x)

		# Egy további levegőbeli ugrás marad.
		jump_count = 1

		wall_jump_lock_timer = WALL_JUMP_LOCK_TIME
		is_wall_sliding = false
		wall_jump_started = true

	# A feldobás eleje alatt az ugrás gomb ne fékezze le a játékost.
	if is_launched and velocity.y >= JUMP_VELOCITY:
		is_launched = false

	# DASH-UGRÁS ÉS SLIDE-UGRÁS
	var jump_power := 1.0

	if jump_buffer_timer > 0.0 and not wall_jump_started:
		jump_power = prepare_combo_jump(direction)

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
			var is_ground_jump := jump_count == 0

			if is_on_slime:
				jump_power *= SLIME_JUMP_MULTIPLIER

			start_jump(
				(JUMP_VELOCITY if is_ground_jump else AIR_JUMP_VELOCITY)
				* jump_power,
				MAX_JUMP_HOLD_TIME if is_ground_jump else AIR_JUMP_HOLD_TIME
			)

			# Felfelé futva a lejtő is dob rajta, különben beleugrana.
			if is_on_floor() and velocity.x * get_slope() < 0.0:
				var ground_velocity := velocity.x * get_floor_normal().orthogonal()
				velocity.x = -ground_velocity.x
				velocity.y -= absf(ground_velocity.y)
				jump_speed = velocity.y

			create_jump_dust(is_ground_jump)
			jump_count += 1
			is_wall_sliding = false

	# UGRÁSMAGASSÁG SZABÁLYOZÁSA
	if jump_holding and not is_dashing and not is_sliding:
		if (
			Input.is_action_pressed("ui_accept")
			and jump_hold_timer > 0.0
			and velocity.y < 0.0
		):
			velocity.y = minf(velocity.y, jump_speed)
			jump_hold_timer -= delta
		else:
			jump_holding = false

	# DASH MOZGÁS
	if is_dashing:
		velocity = dash_direction * DASH_SPEED

	# SLIDE MOZGÁS
	elif is_sliding:
		pass
	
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

	# LENDÜLET
	elif has_momentum and not (is_on_ice and is_on_floor()):
		move_with_momentum(direction, delta)

	# JÉGEN MOZGÁS
	elif is_on_ice and is_on_floor():
		move_on_ice(direction, SPEED, delta)

	# NORMÁL MOZGÁS
	else:
		if direction != 0:
			run(direction, delta)
		elif is_wall_beside(delta):
			velocity.x = wall_slide_side * WALL_STICK_SPEED
		elif has_ice_momentum:
			velocity.x = move_toward(velocity.x, 0.0, ICE_FRICTION * delta)
		else:
			run(0.0, delta)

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
	correct_corners(delta)
	update_floor_snap(delta)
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
		jump_holding = false
		is_jump_rising = false
		landing = true
		jump_count = 0

	# LAND ÉRZÉKELÉS
	if not was_on_floor and is_on_floor():
		create_land_dust(fall_speed)
		landing = fall_speed > LAND_ANIMATION_SPEED
		jump_count = 0
		air_dash_used = false
		jump_holding = false

	was_on_floor = is_on_floor()

	create_sliding_dust(delta)
	create_momentum_trail(delta)

	# ANIMÁCIÓK
	update_animation()
	fit_sprite_to_slope()


# DASH
# Az irányt csak a pillanatnyi megállás végén olvassuk ki, így az átlós
# dashhez nem kell a két gombot pontosan egyszerre lenyomni.
func start_dash_movement() -> void:
	var input := Vector2(
		signf(Input.get_axis("ui_left", "ui_right")), 0.0
	)

	# Kontrolleren a kicsit ferdén tartott kar még vízszintesnek számít.
	if Input.is_action_pressed("ui_up"):
		input.y -= 1.0
	if Input.is_action_pressed("ui_down"):
		input.y += 1.0

	if input == Vector2.ZERO:
		input.x = facing_direction

	is_low_dash = false
	dash_direction = input.normalized()

	if input.x != 0.0:
		facing_direction = input.x
		sprite.flip_h = facing_direction < 0

	speed_before_dash *= facing_direction


# Lefelé dashelve a földön vízszintesen halad tovább.
func turn_dash_on_floor() -> void:
	if is_on_floor() and dash_direction.y > 0.0:
		is_low_dash = true
		dash_direction = Vector2(facing_direction, 0.0)


# A dash lendülete nem vész el, a futásnál gyorsabban megy tovább.
func end_dash() -> void:
	is_dashing = false
	velocity = dash_direction * DASH_END_SPEED

	if dash_direction.y < 0.0:
		velocity.y = dash_direction.y * DASH_END_SPEED_UP

	if dash_direction.x != 0.0:
		velocity.x = facing_direction * maxf(absf(velocity.x), speed_before_dash)

	has_momentum = absf(velocity.x) > SPEED


# UGRÁS
func start_jump(speed: float, hold_time: float) -> void:
	velocity.y = speed
	jump_speed = speed
	jump_hold_timer = hold_time
	jump_holding = true
	is_jump_rising = true
	jump_buffer_timer = 0.0
	jump_animation_started = false
	is_wall_jump_animation = false


func get_fall_gravity() -> float:
	var is_held := Input.is_action_pressed("ui_accept")

	if velocity.y >= 0.0:
		is_jump_rising = false
	elif is_jump_rising and not is_held:
		return AIR_GRAVITY * JUMP_CUT_GRAVITY

	if is_held and not is_launched and absf(velocity.y) < APEX_SPEED:
		return AIR_GRAVITY * APEX_GRAVITY

	return AIR_GRAVITY


# Melyik oldalon van fal a megadott távolságon belül (-1, 1, vagy 0).
func find_wall_side(reach: float) -> float:
	if is_on_wall():
		return -signf(get_wall_normal().x)

	for side: float in [facing_direction, -facing_direction]:
		if test_move(global_transform, Vector2(side * reach, 0.0)):
			return side

	return 0.0


# FUTÁS
func run(direction: float, delta: float) -> void:
	var change := RUN_ACCELERATION if direction != 0.0 else RUN_FRICTION

	if not is_on_floor():
		change *= AIR_CONTROL

	velocity.x = move_toward(velocity.x, direction * get_run_speed(), change * delta)


# SAROK
# Ha ugrás vagy dash közben csak a széle akad el, kicsit arrébb tolja.
func correct_corners(delta: float) -> void:
	if is_on_floor() or is_sliding or slide_hitbox_active:
		return

	var motion := velocity * delta

	if velocity.y < 0.0:
		var up := Vector2(0.0, motion.y)
		var side := signf(velocity.x) if velocity.x != 0.0 else facing_direction

		if try_nudge(up, Vector2(side, 0.0)):
			return

		# Haladás közben csak előre, különben visszarántaná.
		if absf(velocity.x) < SPEED * 0.5 and try_nudge(up, Vector2(-side, 0.0)):
			return

	if is_dashing and dash_direction.y == 0.0:
		var forward := Vector2(motion.x, 0.0)

		if not try_nudge(forward, Vector2.UP):
			try_nudge(forward, Vector2.DOWN)


# Megkeresi a legkisebb eltolást, amivel a mozgás már szabad.
func try_nudge(motion: Vector2, side: Vector2) -> bool:
	if not test_move(global_transform, motion):
		return false

	for distance in range(1, CORNER_CORRECTION + 1):
		var offset := side * distance

		if test_move(global_transform, offset):
			return false

		if not test_move(global_transform.translated(offset), motion):
			global_position += offset
			return true

	return false


# Dash közben egy lépés nagyobb, mint egy lézersugár vagy lövedék, ezért
# az egész megtett utat megnézzük, nem csak azt, ahova érkezett.
func hit_hazards_on_path(position_before: Vector2) -> void:
	var motion := global_position - position_before
	# A hitboxnál rövidebb lépésekben, így lejtőn is csak a valódi utat nézi.
	var steps := ceili(motion.length() / (normal_hitbox_size.x / 2.0))

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision_shape.shape
	query.collide_with_areas = true
	query.collide_with_bodies = false

	for i in steps + 1:
		query.transform = collision_shape.global_transform.translated(
			-motion * i / maxf(steps, 1.0)
		)

		for hit in get_world_2d().direct_space_state.intersect_shape(query):
			if hit.collider.is_in_group("thin_hazard"):
				hit.collider.hit_body(self)

				if is_dead:
					return


# A talaj dőlése: 0 = vízszintes, pozitív = jobbra lejt, negatív = balra.
# Az értéke a szög szinusza, így a gyorsulást is ez adja.
func get_slope() -> float:
	if not is_on_floor():
		return 0.0

	var slope := get_floor_normal().x

	return slope if absf(slope) >= MIN_SLOPE else 0.0


# Lefelé gyorsul és nem jár le, vízszintesen és felfelé lassul.
func update_slide_speed(direction: float, delta: float) -> void:
	var slope := get_slope()
	var is_downhill := slope * velocity.x > 0.0

	if is_downhill and not is_on_slime:
		# Az aljára érve még egy teljes slide-nyi ideig csúszik tovább.
		slide_timer = SLIDE_DURATION

		if absf(velocity.x) < SLOPE_SLIDE_MAX_SPEED:
			velocity.x = move_toward(
				velocity.x,
				signf(slope) * SLOPE_SLIDE_MAX_SPEED,
				absf(slope) * SLOPE_SLIDE_ACCELERATION * delta
			)

		# Hosszú lejtőn visszafelé irányítva lehet abbahagyni.
		if direction * velocity.x < 0.0:
			slide_timer = 0.0

		return

	var friction := get_slide_friction()

	if slope != 0.0 and not is_on_slime:
		friction += absf(slope) * get_gravity().y

	velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Felfelé elfogyott a lendület.
	if slope != 0.0 and velocity.x == 0.0:
		slide_timer = 0.0


# Lejtőn fel és le is ugyanolyan gyorsan mozog, mint vízszintesen.
# Futószalag szélénél a Godot néha földet jelez, de nulla talajiránnyal.
# Ilyenkor ez a beállítás hibát írna ki, és egy képkockára megállítana.
func update_constant_speed() -> void:
	floor_constant_speed = (
		not is_on_floor() or get_floor_normal() != Vector2.ZERO
	)


# Gyorsabban haladva messzebb kerül a lejtő, ezért erősebben kell tapadni,
# különben lefelé pattogna.
func update_floor_snap(delta: float) -> void:
	var speed := absf(velocity.x) + absf(wind_velocity)
	var snap := speed * delta * tan(floor_max_angle) + 1.0

	floor_snap_length = snap if get_slope() != 0.0 else minf(snap, MAX_FLAT_SNAP)


# A sprite közepe a hitboxé fölé kerül, fali csúszáskor kicsit arrébb.
func place_sprite() -> void:
	var gap := facing_direction * WALL_SPRITE_GAP if is_wall_sliding else 0.0

	sprite.position.x = normal_hitbox_position.x - gap


# A levegőben dashelve a repülés irányába néz a karakter.
func get_dash_tilt() -> float:
	if dash_freeze_left > 0.0:
		return 0.0

	var limit := deg_to_rad(MAX_DASH_TILT)
	var tilt := atan2(dash_direction.y, absf(dash_direction.x))

	return clampf(tilt, -limit, limit) * facing_direction


# Lejtőn a láb a talajra kerül, slide és dash közben a kép is megdől.
func fit_sprite_to_slope() -> void:
	var slope := get_slope()
	var angle := asin(slope)
	var half_width := collision_shape.shape.get_rect().size.x / 2.0

	# Fokozatosan, hogy a lejtő elején ne ugorjon egyet a kép.
	ground_drop = move_toward(ground_drop, half_width * absf(tan(angle)), 2.0)

	var wanted_angle := angle if is_sliding or is_dashing else 0.0
	# Földön a talpa, levegőben a teste közepe körül fordul.
	var pivot := normal_hitbox_position

	if is_on_floor() or is_sliding:
		sprite.rotation = rotate_toward(sprite.rotation, wanted_angle, 0.2)
		pivot.y += normal_hitbox_size.y / 2.0
	elif is_dashing:
		sprite.rotation = get_dash_tilt()
	else:
		sprite.rotation = rotate_toward(sprite.rotation, 0.0, 0.2)

	var from_pivot := Vector2(sprite.position.x, sprite_base_y) - pivot

	sprite.position = (
		pivot + from_pivot.rotated(sprite.rotation) + Vector2(0.0, ground_drop)
	)


# Minden más mozgást leállít, mielőtt a kampó átveszi az irányítást.
func prepare_for_grapple() -> void:
	is_dashing = false
	is_jump_rising = false
	is_sliding = false
	is_wall_sliding = false
	is_launched = false
	is_on_ice = false
	is_on_ice_wall = false
	is_on_slime = false
	is_on_slime_wall = false
	has_ice_momentum = false
	has_momentum = false
	jump_holding = false
	landing = false
	wall_slide_side = 0.0
	wall_jump_lock_timer = 0.0
	coyote_timer = 0.0
	wind_velocity = 0.0
	floor_snap_length = 1.0
	# A kampó visszatölti a dasht, így kampó-dash-kampó láncba fűzhető.
	dash_cooldown_left = 0.0
	dash_combo_timer = 0.0


# Elengedés után még egy ugrás és egy dash jár a levegőben.
func finish_grapple() -> void:
	has_momentum = true
	jump_count = 1
	jump_buffer_timer = 0.0
	air_dash_used = false
	jump_animation_started = false


func after_grapple_move() -> void:
	if absf(velocity.x) > 30.0:
		facing_direction = signf(velocity.x)
		sprite.flip_h = facing_direction < 0

	place_sprite()
	sprite.speed_scale = 1.0
	was_on_floor = is_on_floor()
	fit_sprite_to_slope()

	if not bounce_on_landing():
		play_animation("swing" if grapple.hooked != null else "fall")


# Földről, dash vagy slide közben ugorva az ugrás viszi tovább a lendületet.
# A sima ugrás indítja majd el, itt csak a sebességet készítjük elő.
# Azt adja vissza, hányszor akkora legyen az ugrás ereje.
func prepare_combo_jump(direction: float) -> float:
	if jump_count > 0 or not (is_on_floor() or coyote_timer > 0.0):
		return 1.0

	# Visszafelé irányítva sima ugrás lesz.
	var is_dash_jump := (
		dash_combo_timer > 0.0
		and dash_freeze_left <= 0.0
		and dash_direction.x != 0.0
		and direction * facing_direction >= 0.0
	)

	if not is_sliding and not is_dash_jump:
		return 1.0

	# Slide közben csak ott lehet ugrani, ahol fel is tud állni.
	if slide_hitbox_active and not set_slide_hitbox(false):
		return 1.0

	var is_low := is_dash_jump and is_low_dash
	var speed := DASH_JUMP_SPEED if is_dash_jump else SLIDE_JUMP_SPEED

	if is_low:
		speed = LOW_DASH_JUMP_SPEED

	# A dash saját sebessége nem számít, csak az előtte meglévő lendület.
	speed = maxf(
		speed,
		speed_before_dash if is_dashing else velocity.x * facing_direction
	)

	if is_on_slime:
		speed *= SLIME_SPEED_MULTIPLIER

	is_dashing = false
	is_sliding = false
	dash_combo_timer = 0.0
	velocity = Vector2(facing_direction * speed, 0.0)
	has_momentum = true
	return LOW_DASH_JUMP_POWER if is_low else 1.0


# A futásnál gyorsabb lendületet nem veszi el azonnal, csak lassan fogy.
func move_with_momentum(direction: float, delta: float) -> void:
	var is_running := is_on_floor() and velocity.y >= 0.0
	var is_fast := absf(velocity.x) > SPEED
	var is_forward := velocity.x * direction > 0.0

	# Lassan már nincs mit megőrizni: a szokásos, azonnali irányítás.
	if (direction != 0.0 and not is_fast) or (is_running and not is_forward):
		run(direction, delta)
		has_momentum = false
		return

	var change := MOMENTUM_AIR_FRICTION

	if is_running:
		change = MOMENTUM_GROUND_FRICTION
	elif direction != 0.0 and not is_forward:
		change = MOMENTUM_TURN_ACCELERATION

	velocity.x = move_toward(velocity.x, direction * SPEED, change * delta)


# Utánkép, hogy látszódjon, mikor halad a futásnál gyorsabban.
func create_momentum_trail(delta: float) -> void:
	if is_dashing or absf(velocity.x) < MOMENTUM_TRAIL_SPEED:
		return

	if not has_momentum and not is_sliding:
		return

	ghost_timer += delta

	if ghost_timer >= GHOST_INTERVAL:
		ghost_timer = 0.0
		create_dash_ghost()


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
			lift += AIR_GRAVITY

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
	var slope := get_slope()

	# Jeges lejtőn magától is lecsúszik.
	velocity.x += slope * get_gravity().y * delta

	# A lejtőn szerzett sebességet lefelé irányítva nem fékezi.
	if slope * direction > 0.0 and velocity.x * direction > max_speed:
		velocity.x = clampf(
			velocity.x, -SLOPE_SLIDE_MAX_SPEED, SLOPE_SLIDE_MAX_SPEED
		)
		return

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

	if is_on_wall() or is_dashing or is_on_slime:
		has_momentum = false
	elif is_on_floor() and absf(velocity.x) <= SPEED:
		has_momentum = false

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

		if group != "slime" or up.dot(side) < -0.6:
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
	# Aki közben elindul vagy ugrik, annál nem játsszuk végig.
	if landing:
		var is_finished := sprite.animation == "land" and not sprite.is_playing()

		if is_on_floor() and absf(velocity.x) <= 10.0 and not is_finished:
			play_animation("land")
			return

		landing = false

	# LEVEGŐBEN
	if not is_on_floor():
		# A szaltó akkor is végigmegy, ha közben már esik.
		if sprite.animation == "double_jump" and sprite.is_playing():
			pass
		elif velocity.y < 0.0:
			if not jump_animation_started:
				play_animation(get_jump_animation(), true)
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


func get_jump_animation() -> String:
	if is_wall_jump_animation:
		return "wall_jump"

	return "double_jump" if jump_count == 2 else "jump"


# restart: a nem ismétlődő animációt is újrakezdi, ha már lejátszotta.
func play_animation(animation_name: String, restart := false) -> void:
	if sprite.sprite_frames == null:
		return

	if not sprite.sprite_frames.has_animation(animation_name):
		return

	if restart:
		sprite.stop()

	if sprite.animation != animation_name or restart:
		sprite.play(animation_name)


# Van-e feltöltött, felhasználható dash.
func can_dash_again() -> bool:
	return dash_cooldown_left <= 0.0 and not air_dash_used


# 0: most dashelt, 1: letelt a várakozás.
func get_dash_charge() -> float:
	return 1.0 - dash_cooldown_left / DASH_COOLDOWN


# A dash-kristály hívja. Hamis, ha nincs mit tölteni, ilyenkor nem fogy el.
func refill_dash() -> bool:
	if is_dead or is_on_floor() or can_dash_again():
		return false

	dash_cooldown_left = 0.0
	air_dash_used = false
	return true


# POR
# A talaj vagy a fal anyagához illő színű.
func get_dust_color() -> Color:
	if is_on_slime or is_on_slime_wall:
		return Dust.SLIME

	return Dust.ICE if is_on_ice or is_on_ice_wall else Dust.DUST


func get_feet_position() -> Vector2:
	var half_height := collision_shape.shape.get_rect().size.y / 2.0

	return collision_shape.global_position + Vector2(
		0.0, half_height - 1.0 + ground_drop
	)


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
	ghost.texture_filter = sprite.texture_filter
	ghost.scale = sprite.global_scale
	ghost.rotation = sprite.global_rotation

	ghost.modulate = Color(0.45, 0.85, 1.0, 0.55)
	ghost.z_index = sprite.z_index - 1

	# Áll, csak halványul, ezért nem kell a lépések között mozgatni.
	ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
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

		if collision.get_normal().y < -0.6 and collider.has_method("bounce"):
			collider.bounce(self)
			return true

	return false


# Feldobja a játékost a megadott magasságba (pixel).
func launch(height: float) -> void:
	grapple.drop()
	velocity.y = -sqrt(2.0 * AIR_GRAVITY * height)

	is_launched = true
	is_jump_rising = false
	is_dashing = false
	is_sliding = false
	is_wall_sliding = false
	jump_holding = false
	jump_buffer_timer = 0.0
	air_dash_used = false
	landing = false
	was_on_floor = false

	play_animation("jump", true)
	jump_animation_started = true


# Ferdén dobja fel, az oldalirányú lendület a levegőben megmarad.
func launch_sideways(height: float, side_speed: float) -> void:
	launch(height)
	velocity.x = side_speed
	has_momentum = true
	has_ice_momentum = false

	if side_speed != 0.0:
		facing_direction = signf(side_speed)
		sprite.flip_h = facing_direction < 0


# wait_for_floor = false: ha nincs alatta talaj (pl. kiesett a pályáról).
func die() -> void:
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
		play_death_animation()
	else:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "scale", Vector2.ZERO, 0.35)
		tween.tween_property(sprite, "rotation", 1.2, 0.35)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.35)

	create_death_particles()
	shake_camera()

	await get_tree().create_timer(RESPAWN_TIME, false).timeout

	# Közben az R gomb már újratölthette a pályát.
	if is_inside_tree():
		get_tree().reload_current_scene()


# Úgy gyorsítja az animációt, hogy az újraéledésig végigérjen.
func play_death_animation() -> void:
	var frames := sprite.sprite_frames
	var length := (
		frames.get_frame_count("death") / frames.get_animation_speed("death")
	)

	sprite.speed_scale = maxf(length / RESPAWN_TIME, 1.0)
	sprite.play("death")


func create_death_particles() -> void:
	var effect := Node2D.new()
	effect.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position

	var palette: Array[Color] = [
		Color("3e2f7eff"),
		Color("2ab2eeff"),
		Color("f1e3eaff"),
		Color("04040fff"),
		Color("43cef3ff")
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
