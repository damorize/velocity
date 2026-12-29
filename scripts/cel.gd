extends Area2D

# Ha a játékos beleér, megáll a stopper, és megjelenik az eredmény.
# Időmérő nélküli pályán (pl. tutorial) a reached jelzésre lehet kötni a végét.

signal reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or body.is_dead:
		return

	var timer := get_tree().get_first_node_in_group("idomero")

	if timer != null:
		timer.finish()
	elif reached.get_connections().is_empty():
		push_warning("Nincs Idomero a pályán, a cél nem tudja megállítani a stoppert.")

	reached.emit()
