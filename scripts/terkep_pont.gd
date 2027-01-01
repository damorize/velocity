@tool
extends Node3D

# Egy választható hely a térképen. Új pályához másolj le egyet, húzd az útra,
# és állítsd be itt a pályát meg a szövegeket.

## A pálya jelenete. Üresen hagyva "Coming soon" hely lesz belőle.
@export_file("*.tscn") var level: String = "":
	set(value):
		level = value
		update_look()
@export var title := "LEVEL"
@export var subtitle := ""
@export var picture: Texture2D
## A tutorialnak nincs rekordja, ott ez ki van kapcsolva.
@export var has_best_time := true
## Ennyivel kerül lejjebb a felirat a hely közepétől (képpont).
@export var label_offset := 40.0

var is_selected := false:
	set(value):
		is_selected = value
		update_look()


func _ready() -> void:
	update_look()


func is_playable() -> bool:
	return level != ""


func update_look() -> void:
	if not is_node_ready():
		return

	$Open.visible = is_playable() and not is_selected
	$Selected.visible = is_playable() and is_selected
	$ComingSoon.visible = not is_playable()
