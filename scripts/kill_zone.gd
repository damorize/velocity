extends Area2D

# A vonal alá eső játékos meghal, bármilyen gyorsan is zuhan.


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.die(false)
