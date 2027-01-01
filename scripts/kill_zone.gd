extends Area2D

# A vonal alá eső játékos meghal, bármilyen gyorsan is zuhan.

## Alapból (0, 0) végtelen széles vonal. Megadott méretnél csak ekkora
## területen öl, a node helye a bal felső sarka (magasan futó hidak alá).
@export var size_in_tiles := Vector2i.ZERO

const TILE := 32


func _ready() -> void:
	body_entered.connect(_on_body_entered)

	if size_in_tiles != Vector2i.ZERO:
		var rectangle := RectangleShape2D.new()
		rectangle.size = Vector2(size_in_tiles * TILE)
		$CollisionShape2D.shape = rectangle
		$CollisionShape2D.position = rectangle.size / 2.0


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die()
