@tool
extends Sprite2D

# Olyan kép, ami a pálya témájához igazodik (füves vagy barlangos).
# A platformoknál a kép négy darabból áll (bal vég, közép, jobb vég, magában
# álló), és az egymás mellé rakott platformok egybefüggőnek látszanak.

const Tema := preload("res://scripts/palya_tema.gd")
const NEIGHBOR_DISTANCE := 32.0

@export var grass_texture: Texture2D
@export var cave_texture: Texture2D
## Az egymás mellé rakott darabok összeérnek (platform). Mozgónál ne kapcsold be.
@export var joins_neighbors := false


func _ready() -> void:
	texture = cave_texture if Tema.get_look(self) == Tema.Look.CAVE else grass_texture

	if joins_neighbors:
		add_to_group("joined_sprite")
		# Akkor nézzük meg, amikor már mindegyik a pályán van.
		join_neighbors.call_deferred()


func join_neighbors() -> void:
	var has_left := false
	var has_right := false

	for other: Node2D in get_tree().get_nodes_in_group("joined_sprite"):
		var offset := other.global_position - global_position

		if absf(offset.y) > 1.0:
			continue

		has_left = has_left or absf(offset.x + NEIGHBOR_DISTANCE) < 1.0
		has_right = has_right or absf(offset.x - NEIGHBOR_DISTANCE) < 1.0

	if has_left:
		frame = 1 if has_right else 2
	else:
		frame = 0 if has_right else 3
