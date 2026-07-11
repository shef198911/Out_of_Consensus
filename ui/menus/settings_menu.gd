extends Control

@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value: Label = %VolumeValue
@onready var aim_sensitivity_slider: HSlider = %AimSensitivitySlider
@onready var aim_sensitivity_value: Label = %AimSensitivityValue
@onready var fullscreen_check: CheckBox = %FullscreenCheck
@onready var back_button: Button = %BackButton

var _focus_controls: Array[Control] = []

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
    fullscreen_check.toggled.connect(_on_fullscreen_toggled)
    back_button.pressed.connect(SceneRouter.show_main_menu)
    _configure_gamepad_focus()
    call_deferred("_grab_default_focus")

func _input(event: InputEvent) -> void:
    # Handle Back before focused sliders/buttons can consume the event.
    # The direct joypad check keeps controller B reliable even if the
    # project or platform UI mapping does not expose it as ui_cancel.
    if _is_menu_back(event):
        get_viewport().set_input_as_handled()
        SceneRouter.show_main_menu()

func _unhandled_input(event: InputEvent) -> void:
    if _is_gamepad_accept(event) and _activate_focused_control():
        get_viewport().set_input_as_handled()

func _configure_gamepad_focus() -> void:
    _focus_controls.clear()
    _focus_controls.append(volume_slider)
    _focus_controls.append(aim_sensitivity_slider)
    if not fullscreen_check.disabled:
        _focus_controls.append(fullscreen_check)
    _focus_controls.append(back_button)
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
