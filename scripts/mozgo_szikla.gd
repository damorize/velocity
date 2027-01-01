extends "res://scripts/path_mover.gd"

# Mozgó szikla. Az útvonalát ugyanúgy kell megrajzolni, mint a mozgó
# platformét, és a játékban pontozott sín mutatja.

const TRACK_COLOR := Color("ffcf4a")
const INK := Color("0a0b1a")
const DOT_SPACING := 13.0


func _draw() -> void:
	if curve == null or curve.point_count < 2:
		return

	var length := curve.get_baked_length()
	var count := maxi(roundi(length / DOT_SPACING), 1)

	for i in range(1, count):
		draw_circle(curve.sample_baked(length * i / count), 2.0, Color(TRACK_COLOR, 0.7))

	for end: float in [0.0, length]:
		var place := curve.sample_baked(end)
		draw_circle(place, 6.5, INK)
		draw_circle(place, 4.5, TRACK_COLOR)
		draw_circle(place, 2.0, INK)
