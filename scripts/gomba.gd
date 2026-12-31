extends StaticBody2D

## Ilyen magasra dobja a játékost, pixelben (egy csempe 32 pixel).
@export_range(32.0, 1000.0, 1.0) var bounce_height: float = 200.0

# A kép négyszer olyan részletes, mint a pálya pixelei.
const SPRITE_SCALE := Vector2(0.25, 0.25)

var squash_tween: Tween

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# A játékos hívja meg, amikor ráérkezik a kalapra.
func bounce(player: CharacterBody2D) -> void:
	player.launch(bounce_height)
	play_squash()


# Összenyomódik, majd visszarugózik. A sprite origója a gomba talpánál van.
func play_squash() -> void:
	if squash_tween:
		squash_tween.kill()

	sprite.scale = SPRITE_SCALE * Vector2(1.3, 0.6)
	squash_tween = create_tween()
	squash_tween.tween_property(sprite, "scale", SPRITE_SCALE, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
