extends Control

var _focus_controls: Array[Control] = []
var _language_selector_open: bool = false

@onready var title_label: Label = $Center/Panel/Margin/Content/Title
@onready var volume_label: Label = $Center/Panel/Margin/Content/VolumeRow/Label
@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value: Label = %VolumeValue
@onready var aim_row: HBoxContainer = $Center/Panel/Margin/Content/AimSensitivityRow
@onready var aim_label: Label = $Center/Panel/Margin/Content/AimSensitivityRow/Label
@onready var aim_sensitivity_slider: HSlider = %AimSensitivitySlider
@onready var aim_sensitivity_value: Label = %AimSensitivityValue
@onready var language_label: Label = $Center/Panel/Margin/Content/LanguageRow/Label
@onready var language_button: Button = %LanguageOption
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var info_label: Label = $Center/Panel/Margin/Content/Info
@onready var back_button: Button = %BackButton
@onready var language_overlay: Control = %LanguageOverlay
@onready var russian_button: Button = %RussianButton
@onready var english_button: Button = %EnglishButton


func _ready() -> void:
	var volume := float(SettingsManager.settings.get("master_volume", 0.8))
	volume_slider.value = volume
	volume_value.text = "%d%%" % roundi(volume * 100.0)
	var aim_sensitivity := SettingsManager.get_controller_aim_sensitivity()
	aim_sensitivity_slider.value = aim_sensitivity
	aim_sensitivity_value.text = "%d%%" % roundi(aim_sensitivity * 100.0)
	fullscreen_check.button_pressed = bool(SettingsManager.settings.get("fullscreen", false))
	fullscreen_check.disabled = OS.has_feature("web")
	volume_slider.value_changed.connect(_on_volume_changed)
	aim_sensitivity_slider.value_changed.connect(_on_aim_sensitivity_changed)
	language_button.pressed.connect(_open_language_selector)
	russian_button.pressed.connect(_select_russian)
	english_button.pressed.connect(_select_english)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	back_button.pressed.connect(_return_to_main_menu)
	LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_language()
	_configure_gamepad_focus()
	_configure_language_selector_focus()
	_close_language_selector(false)
	call_deferred("_grab_default_focus")


func _input(event: InputEvent) -> void:
	if not _is_menu_back(event):
		return
	get_viewport().set_input_as_handled()
	if _language_selector_open:
		_close_language_selector(true)
		return
	_return_to_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_gamepad_accept(event):
		return
	if _activate_focused_control():
		get_viewport().set_input_as_handled()


func _apply_language() -> void:
	title_label.text = LocalizationManager.text(&"settings.title")
	volume_label.text = LocalizationManager.text(&"settings.master_volume")
	aim_label.text = LocalizationManager.text(&"settings.controller_aim")
	language_label.text = LocalizationManager.text(&"settings.language")
	fullscreen_check.text = LocalizationManager.text(&"settings.fullscreen")
	info_label.text = LocalizationManager.text(&"settings.info")
	aim_row.tooltip_text = LocalizationManager.text(&"settings.aim_tooltip")
	back_button.text = LocalizationManager.text(&"settings.back")
	_sync_language_button()


func _sync_language_button() -> void:
	language_button.text = "Русский" if LocalizationManager.get_language() == &"ru" else "English"


func _on_language_changed(_language: StringName) -> void:
	_apply_language()


func _open_language_selector() -> void:
	_language_selector_open = true
	language_overlay.visible = true
	language_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var selected_button := russian_button
	if LocalizationManager.get_language() != &"ru":
		selected_button = english_button
	selected_button.call_deferred("grab_focus")


func _close_language_selector(restore_focus: bool = true) -> void:
	_language_selector_open = false
	language_overlay.visible = false
	language_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if restore_focus and is_instance_valid(language_button):
		language_button.call_deferred("grab_focus")


func _select_russian() -> void:
	LocalizationManager.set_language(&"ru")
	_close_language_selector(true)


func _select_english() -> void:
	LocalizationManager.set_language(&"en")
	_close_language_selector(true)


func _configure_gamepad_focus() -> void:
	_focus_controls.clear()
	_focus_controls.append(volume_slider)
	_focus_controls.append(aim_sensitivity_slider)
	_focus_controls.append(language_button)
	if not fullscreen_check.disabled:
		_focus_controls.append(fullscreen_check)
	_focus_controls.append(back_button)
	_link_vertical_focus(_focus_controls)


func _configure_language_selector_focus() -> void:
	russian_button.focus_mode = Control.FOCUS_ALL
	english_button.focus_mode = Control.FOCUS_ALL
	russian_button.focus_neighbor_top = russian_button.get_path_to(english_button)
	russian_button.focus_neighbor_bottom = russian_button.get_path_to(english_button)
	russian_button.focus_previous = russian_button.get_path_to(english_button)
	russian_button.focus_next = russian_button.get_path_to(english_button)
	english_button.focus_neighbor_top = english_button.get_path_to(russian_button)
	english_button.focus_neighbor_bottom = english_button.get_path_to(russian_button)
	english_button.focus_previous = english_button.get_path_to(russian_button)
	english_button.focus_next = english_button.get_path_to(russian_button)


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
	if is_instance_valid(volume_slider):
		volume_slider.grab_focus()


func _on_volume_changed(value: float) -> void:
	volume_value.text = "%d%%" % roundi(value * 100.0)
	SettingsManager.set_master_volume(value)


func _on_aim_sensitivity_changed(value: float) -> void:
	aim_sensitivity_value.text = "%d%%" % roundi(value * 100.0)
	SettingsManager.set_controller_aim_sensitivity(value)


func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsManager.set_fullscreen(enabled)


func _return_to_main_menu() -> void:
	SceneRouter.show_main_menu()


func _is_gamepad_accept(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return joy_event.pressed and joy_event.button_index == 0
	return false


func _is_menu_back(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return joy_event.pressed and joy_event.button_index == 1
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
