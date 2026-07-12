extends Control

const OVERWRITE_CONFIRM_SECONDS := 4.0

var slot_buttons: Array[Button] = []
var slot_labels: Array[Label] = []
var slot_ids: Array[StringName] = []
var focus_controls: Array[Control] = []
var armed_overwrite_slot: StringName = &""
var overwrite_timer: float = 0.0
var status_key: StringName = &"slots.select"
var status_args: Array = []

@onready var title_label: Label = %TitleLabel
@onready var mode_label: Label = %ModeLabel
@onready var status_label: Label = %StatusLabel
@onready var back_button: Button = %BackButton


func _ready() -> void:
	slot_buttons = [%Slot1Button, %Slot2Button, %Slot3Button]
	slot_labels = [%Slot1Summary, %Slot2Summary, %Slot3Summary]
	slot_ids = SaveManager.get_slot_ids()
	for index in range(slot_buttons.size()):
		slot_buttons[index].pressed.connect(_on_slot_pressed.bind(slot_ids[index]))
	back_button.pressed.connect(SceneRouter.show_main_menu)
	LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_language()
	_configure_focus()
	call_deferred("_grab_default_focus")


func _process(delta: float) -> void:
	if armed_overwrite_slot.is_empty():
		return
	overwrite_timer = maxf(overwrite_timer - delta, 0.0)
	if overwrite_timer > 0.0:
		return
	armed_overwrite_slot = &""
	_set_status(&"slots.expired")
	_refresh_slots()
	_configure_focus()


func _input(event: InputEvent) -> void:
	if _is_cancel_event(event):
		get_viewport().set_input_as_handled()
		SceneRouter.show_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if _is_gamepad_accept(event) and _activate_focused_control():
		get_viewport().set_input_as_handled()


func _apply_language() -> void:
	if AppState.slot_selection_mode == &"new_game":
		title_label.text = LocalizationManager.text(&"slots.new_title")
		mode_label.text = LocalizationManager.text(&"slots.new_mode")
	else:
		title_label.text = LocalizationManager.text(&"slots.continue_title")
		mode_label.text = LocalizationManager.text(&"slots.continue_mode")
	back_button.text = LocalizationManager.text(&"slots.back")
	status_label.text = LocalizationManager.format_text(status_key, status_args)
	_refresh_slots()


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _set_status(key: StringName, args: Array = []) -> void:
	status_key = key
	status_args = args
	status_label.text = LocalizationManager.format_text(key, args)


func _refresh_slots() -> void:
	for index in range(slot_ids.size()):
		var slot_id := slot_ids[index]
		var summary := SaveManager.get_slot_summary(slot_id)
		var exists := bool(summary.get("exists", false))
		var valid := bool(summary.get("valid", true))
		var button := slot_buttons[index]
		slot_labels[index].text = _format_slot_summary(index + 1, summary)
		if AppState.slot_selection_mode == &"new_game":
			button.disabled = false
			if armed_overwrite_slot == slot_id:
				button.text = LocalizationManager.format_text(
					&"slots.confirm_overwrite", [index + 1]
				)
			elif exists:
				button.text = LocalizationManager.format_text(&"slots.overwrite", [index + 1])
			else:
				button.text = LocalizationManager.format_text(&"slots.start_new", [index + 1])
		else:
			button.disabled = not exists or not valid
			button.text = (
				LocalizationManager.format_text(&"slots.continue", [index + 1])
				if exists
				else LocalizationManager.format_text(&"slots.empty_button", [index + 1])
			)


func _format_slot_summary(display_index: int, summary: Dictionary) -> String:
	if not bool(summary.get("exists", false)):
		return LocalizationManager.format_text(&"slots.empty_summary", [display_index])
	if not bool(summary.get("valid", true)):
		return (
			LocalizationManager
			. format_text(
				&"slots.invalid_summary",
				[
					display_index,
					String(summary.get("error", "Invalid local save")),
				]
			)
		)
	var level_id := String(summary.get("current_level_id", "unknown"))
	var checkpoint_id := String(summary.get("checkpoint_id", "start"))
	var saved_at := String(summary.get("saved_at_utc", "unknown"))
	if not saved_at.is_empty():
		saved_at = saved_at.replace("T", " ").replace("Z", " UTC")
	return (
		LocalizationManager
		. format_text(
			&"slots.summary",
			[
				display_index,
				level_id.to_upper(),
				checkpoint_id.to_upper(),
				saved_at,
			]
		)
	)


func _on_slot_pressed(slot_id: StringName) -> void:
	if AppState.slot_selection_mode == &"new_game":
		_start_new_game(slot_id)
	else:
		_continue_slot(slot_id)


func _start_new_game(slot_id: StringName) -> void:
	if SaveManager.has_slot(slot_id) and armed_overwrite_slot != slot_id:
		armed_overwrite_slot = slot_id
		overwrite_timer = OVERWRITE_CONFIRM_SECONDS
		_set_status(&"slots.press_again")
		_refresh_slots()
		_configure_focus()
		_grab_slot_focus(slot_id)
		return
	armed_overwrite_slot = &""
	overwrite_timer = 0.0
	ProgressionManager.reset_for_new_game()
	if not SaveManager.create_new_slot(slot_id):
		_set_status(&"slots.create_failed", [String(slot_id), SaveManager.get_last_error_reason()])
		_refresh_slots()
		return
	SaveManager.select_slot(slot_id)
	SceneRouter.show_empty_shell()


func _continue_slot(slot_id: StringName) -> void:
	if not SaveManager.select_slot(slot_id):
		status_label.text = SaveManager.get_last_error_reason()
		return
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		_set_status(&"slots.load_failed", [String(slot_id), SaveManager.get_last_error_reason()])
		_refresh_slots()
		_configure_focus()
		return
	SceneRouter.show_silent_relay()


func _configure_focus() -> void:
	focus_controls.clear()
	for button in slot_buttons:
		if not button.disabled:
			focus_controls.append(button)
	focus_controls.append(back_button)
	_link_vertical_focus(focus_controls)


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
	if AppState.slot_selection_mode == &"new_game":
		for index in range(slot_ids.size()):
			if not SaveManager.has_slot(slot_ids[index]):
				slot_buttons[index].grab_focus()
				return
	_grab_slot_focus(AppState.active_slot_id)


func _grab_slot_focus(slot_id: StringName) -> void:
	var slot_index := slot_ids.find(slot_id)
	if slot_index >= 0 and not slot_buttons[slot_index].disabled:
		slot_buttons[slot_index].grab_focus()
		return
	for button in slot_buttons:
		if not button.disabled:
			button.grab_focus()
			return
	back_button.grab_focus()


func _is_cancel_event(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return joy_event.pressed and joy_event.button_index == 1
	return false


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
