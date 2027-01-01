@tool
extends Node2D

# Omló jéghíd: csúszós darabokból áll, és mindegyik külön szakad le, miután
# a játékos rálépett. A node helye a híd bal felső sarka, így rácsra
# igazítva egy szintben van a talajjal.

const PIECE := preload("res://Scenes/jeghid_darab.tscn")
const TILE := 32.0
# A darab ütközőjének fél magassága.
const PIECE_TOP := 3.5

## A híd hossza csempében.
@export_range(1, 100) var length_in_tiles := 6:
	set(value):
		length_in_tiles = value
		build()
## Ennyi idővel a rálépés után szakad le egy darab.
@export_range(0.05, 5.0, 0.05) var collapse_delay := 0.4:
	set(value):
		collapse_delay = value
		build()
## Ennyi idő múlva épül vissza.
@export_range(0.1, 30.0, 0.1) var respawn_time := 1.5:
	set(value):
		respawn_time = value
		build()

var pieces: Array[Node2D] = []


func _ready() -> void:
	build()


func build() -> void:
	if not is_node_ready():
		return

	for piece in pieces:
		piece.queue_free()

	pieces.clear()

	for i in length_in_tiles:
		var piece := PIECE.instantiate()
		piece.position = Vector2((i + 0.5) * TILE, PIECE_TOP)

		# A szerkesztőben csak a kép kell, a darab szkriptje ott nem fut.
		if not Engine.is_editor_hint():
			piece.disappear_delay = collapse_delay
			piece.respawn_time = respawn_time
			piece.whole_frame = i % 2

		add_child(piece)
		pieces.append(piece)
