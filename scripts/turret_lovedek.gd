extends Area2D

const LIFETIME := 6.0
const SPARK_COLOR := Color("f0403a")

var velocity := Vector2.ZERO
var time_left := LIFETIME


func _ready() -> void:
	# A játékos dash közben erről a csoportról ismeri fel.
	add_to_group("thin_hazard")
	body_entered.connect(hit_body)


func _physics_process(delta: float) -> void:
	time_left -= delta

	if time_left <= 0.0:
		queue_free()
		return

	# Sugárral előre nézünk, hogy gyors lövedék se ugorjon át a falon.
	var motion := velocity * delta
	var query := PhysicsRayQueryParameters2D.create(
		global_position, global_position + motion
	)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		global_position += motion
	else:
		global_position = hit.position
		hit_body(hit.collider)


func hit_body(body: Node2D) -> void:
	if is_queued_for_deletion():
		return

	if body.is_in_group("player"):
		body.die()

	create_sparks()
	queue_free()


func create_sparks() -> void:
	for i in 5:
		var spark := Polygon2D.new()
		spark.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)
		])
		spark.color = SPARK_COLOR
		spark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_parent().add_child(spark)
		spark.global_position = global_position

		var direction := (-velocity).normalized().rotated(randf_range(-1.2, 1.2))
		var tween := spark.create_tween()
		tween.tween_property(
			spark, "global_position",
			global_position + direction * randf_range(6.0, 16.0), 0.2
		)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.2)
		tween.tween_callback(spark.queue_free)
