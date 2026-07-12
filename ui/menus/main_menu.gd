extends Control

const LEFT_STICK_VERTICAL_AXIS := 1
const STICK_NAV_PRESS_THRESHOLD := 0.65
const STICK_NAV_RELEASE_THRESHOLD := 0.30
const STICK_NAV_REARM_MS := 100

var _focus_controls: Array[Control] = []
var _stick_vertical_armed := true
var _stick_vertical_neutral_since_ms := -1

@onready var title_label: Label = $Center/Panel/Margin/Content/Title
@onready var milestone_label: Label = $Center/Panel/Margin/Content/Milestone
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
	LocalizationManager.language_changed.connect(_on_language_changed)
	continue_button.disabled = not SaveManager.has_any_slot()
	quit_button.visible = not OS.has_feature("web")
	_apply_language()
	_configure_gamepad_focus()
	call_deferred("_grab_default_focus")


func _input(event: InputEvent) -> void:
	if _handle_left_stick_vertical_navigation(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _is_gamepad_accept(event) and _activate_focused_control():
		get_viewport().set_input_as_handled()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"main.title")
	milestone_label.text = LocalizationManager.text(&"main.milestone")
	new_game_button.text = LocalizationManager.text(&"main.new_game")
	continue_button.text = LocalizationManager.text(&"main.continue")
	test_room_button.text = LocalizationManager.text(&"main.test_room")
	settings_button.text = LocalizationManager.text(&"main.settings")
	quit_button.text = LocalizationManager.text(&"main.quit")
	build_label.text = "%s | Godot %s" % [
		AppState.BUILD_VERSION,
		Engine.get_version_info()["string"],
	]
	service_label.text = LocalizationManager.format_text(&"main.services", [
		AppState.initialized_services.size(),
		AppState.EXPECTED_AUTOLOAD_COUNT,
	])
	status_label.text = LocalizationManager.format_text(&"main.status", [
		String(AppState.active_slot_id),
	])


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _configure_gamepad_focus() -> void:
	_focus_controls.clear()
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
	var current_focus := get_viewport().gui_get_focus_owner()
	if is_instance_valid(current_focus):
		return
	if not continue_button.disabled:
		continue_button.grab_focus()
	elif is_instance_valid(new_game_button):
		new_game_button.grab_focus()


func _handle_left_stick_vertical_navigation(event: InputEvent) -> bool:
	if not event is InputEventJoypadMotion:
		return false
	var motion_event := event as InputEventJoypadMotion
	if motion_event.axis != LEFT_STICK_VERTICAL_AXIS:
		return false

	var axis_value := motion_event.axis_value
	var absolute_value := absf(axis_value)
	var now_ms := Time.get_ticks_msec()

	if absolute_value <= STICK_NAV_RELEASE_THRESHOLD:
		if _stick_vertical_neutral_since_ms < 0:
			_stick_vertical_neutral_since_ms = now_ms
		return false

	if not _stick_vertical_armed:
		if (
			_stick_vertical_neutral_since_ms >= 0
			and now_ms - _stick_vertical_neutral_since_ms >= STICK_NAV_REARM_MS
		):
			_stick_vertical_armed = true
		_stick_vertical_neutral_since_ms = -1

	if absolute_value < STICK_NAV_PRESS_THRESHOLD:
		return true
	if not _stick_vertical_armed:
		return true

	_stick_vertical_armed = false
	_stick_vertical_neutral_since_ms = -1
	_move_focus_vertical(-1 if axis_value < 0.0 else 1)
	return true


func _move_focus_vertical(direction: int) -> void:
	if _focus_controls.is_empty():
		return
	var focused := get_viewport().gui_get_focus_owner()
	var current_index := _focus_controls.find(focused)
	if current_index < 0:
		_grab_default_focus()
		return
	var next_index := posmod(current_index + direction, _focus_controls.size())
	var target := _focus_controls[next_index]
	if is_instance_valid(target) and not target.disabled and target.visible:
		target.grab_focus()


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
