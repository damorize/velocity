@tool
extends Node2D

# Felirat a pályán: cím, billentyű- és kontrollerikonok, rövid magyarázat.
# A szerkesztőben is azonnal látszik, amit az Inspectorban beírsz.

@export var title := "Title":
	set(value):
		title = value
		update_content()

@export_multiline var description := "":
	set(value):
		description = value
		update_content()

@export var keyboard_icons: Array[Texture2D] = []:
	set(value):
		keyboard_icons = value
		update_content()

@export var controller_icons: Array[Texture2D] = []:
	set(value):
		controller_icons = value
		update_content()

const ICON_HEIGHT := 22.0

@onready var title_label: Label = $Panel/Box/Title
@onready var icons: HBoxContainer = $Panel/Box/Icons
@onready var description_label: Label = $Panel/Box/Description


func _ready() -> void:
	update_content()


func update_content() -> void:
	if not is_node_ready():
		return

	title_label.text = title
	description_label.text = description
	description_label.visible = description != ""

	for child in icons.get_children():
		icons.remove_child(child)
		child.queue_free()

	add_icons(keyboard_icons)

	if not keyboard_icons.is_empty() and not controller_icons.is_empty():
		var separator := Label.new()
		separator.text = "/"
		icons.add_child(separator)

	add_icons(controller_icons)
	icons.visible = icons.get_child_count() > 0


func add_icons(textures: Array[Texture2D]) -> void:
	for texture in textures:
		var icon := TextureRect.new()
		icon.texture = texture
		# A széles billentyűk (pl. Space) szélesebb helyet kapnak.
		icon.custom_minimum_size = Vector2(
			ICON_HEIGHT * texture.get_width() / texture.get_height(), ICON_HEIGHT
		)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icons.add_child(icon)
