class_name PauseMenu
extends CanvasLayer

signal resume_requested
signal restart_checkpoint_requested
signal exit_to_menu_requested

var focus_controls: Array[Control] = []

@onready var pause_root: Control = %PauseRoot
@onready var title_label: Label = $PauseRoot/Center/Panel/Margin/Content/Title
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton
@onready var slot_label: Label = %SlotLabel
@onready var hint_label: Label = $PauseRoot/Center/Panel/Margin/Content/Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.visible = false
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	LocalizationManager.language_changed.connect(_on_language_changed)
	focus_controls = [resume_button, restart_button, menu_button]
	_link_vertical_focus(focus_controls)
	_apply_language()


func open() -> void:
	_apply_language()
	pause_root.visible = true
	call_deferred("_grab_default_focus")


func close_visual() -> void:
	pause_root.visible = false


func is_open() -> bool:
	return pause_root.visible


func _unhandled_input(event: InputEvent) -> void:
	if not pause_root.visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()
		return
	if _is_gamepad_accept(event) and _activate_focused_control():
		get_viewport().set_input_as_handled()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"pause.title")
	slot_label.text = LocalizationManager.format_text(&"pause.active_slot", [
		String(AppState.active_slot_id).to_upper(),
	])
	resume_button.text = LocalizationManager.text(&"pause.resume")
	restart_button.text = LocalizationManager.text(&"pause.restart")
	menu_button.text = LocalizationManager.text(&"pause.exit")
	hint_label.text = LocalizationManager.text(&"pause.hint")


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _on_resume_pressed() -> void:
	resume_requested.emit()


func _on_restart_pressed() -> void:
	restart_checkpoint_requested.emit()


func _on_menu_pressed() -> void:
	exit_to_menu_requested.emit()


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
	if pause_root.visible and is_instance_valid(resume_button):
		resume_button.grab_focus()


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
		button.emit_signal("pressed")
		return true
	return false
