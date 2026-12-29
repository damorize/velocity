extends "res://scripts/path_mover.gd"

@export_group("Visual")
@export var rotation_speed: float = 5.0

@onready var saw: Area2D = $Saw
@onready var sprite: Sprite2D = $Saw/Sprite2D


func _ready() -> void:
	super()
	saw.body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	super(delta)

	# Fűrész forgatása
	if sprite.texture != null:
		sprite.rotation += rotation_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("die"):
		body.call("die")
