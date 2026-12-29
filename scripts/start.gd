extends Area2D

# Startmező: amikor a játékos kilép belőle, elindul a stopper.
# A hitboxa magasabb, mint a rajz, hogy átugorva se lehessen kikerülni.

const USED_ALPHA := 0.35


func _ready() -> void:
	add_to_group("start")
	body_exited.connect(_on_body_exited)


func _on_body_exited(body: Node2D) -> void:
	# A pálya bezárásakor is érkezik jelzés, az nem számít.
	if not is_inside_tree() or not body.is_in_group("player") or body.is_dead:
		return

	get_tree().call_group("idomero", "start_run")


# Az Idomero hívja, ha már fut az óra: halványan jelzi, hogy ez megvolt.
func mark_used() -> void:
	modulate.a = USED_ALPHA
