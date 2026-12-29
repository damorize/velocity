extends PanelContainer

# Közös alap a menü felugró ablakaihoz (Options, pályaválasztó).
# A gyerek szkript mondja meg, mi legyen kijelölve megnyitáskor.

signal closed


func open() -> void:
	show()
	get_first_focus().grab_focus()


func close() -> void:
	hide()
	closed.emit()


func get_first_focus() -> Control:
	return self


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and is_back_event(event):
		get_viewport().set_input_as_handled()
		close()


# Esc a billentyűzeten, B vagy Start a kontrolleren.
func is_back_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.keycode == KEY_ESCAPE

	if event is InputEventJoypadButton:
		return (
			event.pressed
			and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]
		)

	return false
