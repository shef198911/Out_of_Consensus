extends Control

@onready var title_label: Label = $Center/Content/Title
@onready var description_label: Label = $Center/Content/Description
@onready var slot_label: Label = %SlotLabel
@onready var test_room_button: Button = %TestRoomButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	test_room_button.pressed.connect(SceneRouter.show_silent_relay)
	menu_button.pressed.connect(SceneRouter.show_main_menu)
	LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_language()
	_configure_gamepad_focus()
	call_deferred("_grab_default_focus")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.show_main_menu()
		return
	if _is_gamepad_accept(event) and _activate_focused_control():
		get_viewport().set_input_as_handled()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"empty.title")
	description_label.text = LocalizationManager.text(&"empty.description")
	slot_label.text = (
		LocalizationManager
		. format_text(
			&"empty.slot",
			[
				String(AppState.active_slot_id),
			]
		)
	)
	test_room_button.text = LocalizationManager.text(&"empty.open")
	menu_button.text = LocalizationManager.text(&"empty.back")


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _configure_gamepad_focus() -> void:
	test_room_button.focus_mode = Control.FOCUS_ALL
	menu_button.focus_mode = Control.FOCUS_ALL
	test_room_button.focus_neighbor_top = test_room_button.get_path_to(menu_button)
	test_room_button.focus_neighbor_bottom = test_room_button.get_path_to(menu_button)
	test_room_button.focus_previous = test_room_button.get_path_to(menu_button)
	test_room_button.focus_next = test_room_button.get_path_to(menu_button)
	menu_button.focus_neighbor_top = menu_button.get_path_to(test_room_button)
	menu_button.focus_neighbor_bottom = menu_button.get_path_to(test_room_button)
	menu_button.focus_previous = menu_button.get_path_to(test_room_button)
	menu_button.focus_next = menu_button.get_path_to(test_room_button)


func _grab_default_focus() -> void:
	if is_instance_valid(test_room_button):
		test_room_button.grab_focus()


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
