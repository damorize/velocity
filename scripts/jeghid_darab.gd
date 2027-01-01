extends "res://scripts/eltuno_platform.gd"

# Az omló jéghíd egy darabja: csúszik, és rálépés után narancssárgán
# megrepedve szakad le. A hidat az omlo_jeghid.gd rakja össze ezekből.

const CRACKED_FRAME := 2

var whole_frame := 0


func _ready() -> void:
	super()
	crumbles = true
	# A player.gd erről ismeri fel a jeget.
	add_to_group("ice")
	sprite.frame = whole_frame


func show_warning() -> void:
	super()
	sprite.frame = CRACKED_FRAME


func reappear() -> void:
	super()
	sprite.frame = whole_frame
