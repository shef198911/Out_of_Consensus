extends Control

var _focus_controls: Array[Control] = []

@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var settings_button: Button = %SettingsButton
@onready var test_room_button: Button = %TestRoomButton
@onready var quit_button: Button = %QuitButton
@onready var build_label: Label = %BuildLabel
@onready var service_label: Label = %ServiceLabel
@onready var status_label: Label = %StatusLabel


func _ready() -> void:
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	settings_button.pressed.connect(SceneRouter.show_settings)
	test_room_button.pressed.connect(SceneRouter.show_test_room)
	quit_button.pressed.connect(_on_quit_pressed)
	continue_button.disabled = not SaveManager.has_any_slot()
	quit_button.visible = not OS.has_feature("web")
	build_label.text = "%s | Godot %s" % [
		AppState.BUILD_VERSION,
		Engine.get_version_info()["string"],
	]
	service_label.text = "Autoload services: %d/%d" % [
		AppState.initialized_services.size(),
		AppState.EXPECTED_AUTOLOAD_COUNT,
	]
	status_label.text = (
		"Local-only build. Active slot: %s. Wallet and Unichain are disabled."
		% String(AppState.active_slot_id)
	)
	_configure_gamepad_focus()
	call_deferred("_grab_default_focus")


func _unhandled_input(event: InputEvent) -> void:
	if _is_gamepad_accept(event) and _activate_focused_control():
		get_viewport().set_input_as_handled()


func _configure_gamepad_focus() -> void:
	_focus_controls.clear()
	# Keep the explicit focus chain in the same order as the visible VBox.
	# M3.3 accidentally inserted Continue before New Game here, so moving
	# up/down skipped Continue even though the button was enabled.
	_focus_controls.append(new_game_button)
	if not continue_button.disabled:
		_focus_controls.append(continue_button)
	_focus_controls.append(test_room_button)
	_focus_controls.append(settings_button)
	if quit_button.visible:
		_focus_controls.append(quit_button)
	_link_vertical_focus(_focus_controls)


func _link_vertical_focus(controls: Array[Control]) -> void:
	if controls.is_empty():
		return
	var control_count := controls.size()
	for index in range(control_count):
		var current := controls[index]
		var previous := controls[(index - 1 + control_count) % control_count]
		var next := controls[(index + 1) % control_count]
		current.focus_mode = Control.FOCUS_ALL
		current.focus_neighbor_top = current.get_path_to(previous)
		current.focus_neighbor_bottom = current.get_path_to(next)
		current.focus_previous = current.get_path_to(previous)
		current.focus_next = current.get_path_to(next)


func _grab_default_focus() -> void:
	if not continue_button.disabled:
		continue_button.grab_focus()
	elif is_instance_valid(new_game_button):
		new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	SceneRouter.show_save_slots(&"new_game")


func _on_continue_pressed() -> void:
	SceneRouter.show_save_slots(&"continue")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _is_gamepad_accept(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return joy_event.pressed and joy_event.button_index == 0
	return false


func _activate_focused_control() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if not is_instance_valid(focused):
		return false
	if focused is BaseButton:
		var button := focused as BaseButton
		if button.disabled or not button.visible:
			return false
		if button.toggle_mode:
			button.button_pressed = not button.button_pressed
		else:
			button.emit_signal("pressed")
		return true
	return false
