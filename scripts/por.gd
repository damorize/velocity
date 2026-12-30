extends Node2D

# Pixeles por a játékos lába alatt. A player.gd szól, mikor és hol porozzon,
# ez a node csak mozgatja, halványítja és kirajzolja a szemcséket.

const DUST := Color("e3d2b4")
const ICE := Color("e6f8ff")
const SLIME := Color("eba6f7")

const DRAG := 3.5
const FLOAT_UP := 25.0
const MAX_PARTICLES := 120

# Szemcsénként: position, velocity, age, life, size, color.
var particles: Array[Dictionary] = []


func _ready() -> void:
	# A pályához képest marad a helyén, nem megy együtt a játékossal.
	top_level = true
	# A slime rétege előtt is látsszon.
	z_index = 2
	global_transform = Transform2D.IDENTITY


# spread: ennyire szóródik a kiindulópont, randomness: ennyire a sebesség.
func puff(
	at: Vector2, count: int, velocity: Vector2, color: Color,
	spread := Vector2(4, 1), randomness := Vector2(25, 15)
) -> void:
	for i in count:
		if particles.size() >= MAX_PARTICLES:
			return

		particles.append({
			"position": at + get_random(spread),
			"velocity": velocity * randf_range(0.5, 1.0) + get_random(randomness),
			"age": 0.0,
			"life": randf_range(0.3, 0.6),
			"size": randf_range(2.0, 4.0),
			"color": color.darkened(randf_range(0.0, 0.2)),
		})


func get_random(limit: Vector2) -> Vector2:
	return Vector2(
		randf_range(-limit.x, limit.x), randf_range(-limit.y, limit.y)
	)


func _process(delta: float) -> void:
	if particles.is_empty():
		return

	for particle in particles:
		particle.age += delta
		particle.velocity *= maxf(1.0 - DRAG * delta, 0.0)
		particle.velocity.y -= FLOAT_UP * delta
		particle.position += particle.velocity * delta

	particles = particles.filter(
		func(particle: Dictionary) -> bool: return particle.age < particle.life
	)
	queue_redraw()


func _draw() -> void:
	for particle in particles:
		var fade: float = 1.0 - particle.age / particle.life
		var size := Vector2.ONE * maxf(roundf(particle.size * (0.5 + 0.5 * fade)), 1.0)
		var color: Color = particle.color
		color.a = minf(1.4 * fade, 0.95)

		draw_rect(Rect2((particle.position - size / 2.0).round(), size), color)
