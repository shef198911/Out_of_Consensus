extends Node

signal active_device_changed(device_name: StringName)

const GAMEPAD_MOTION_SWITCH_THRESHOLD := 0.28
const MOUSE_MOTION_SWITCH_THRESHOLD := 1.5

var active_device: StringName = &"keyboard_mouse"

func _ready() -> void:
    AppState.register_service(&"InputDeviceManager")

func _input(event: InputEvent) -> void:
    var next_device := active_device

    if event is InputEventJoypadButton:
        var button_event := event as InputEventJoypadButton
        if button_event.pressed:
            next_device = &"gamepad"
    elif event is InputEventJoypadMotion:
        var motion_event := event as InputEventJoypadMotion
        if absf(motion_event.axis_value) >= GAMEPAD_MOTION_SWITCH_THRESHOLD:
            next_device = &"gamepad"
    elif event is InputEventKey:
        var key_event := event as InputEventKey
        if key_event.pressed and not key_event.echo:
            next_device = &"keyboard_mouse"
    elif event is InputEventMouseButton:
        var mouse_button_event := event as InputEventMouseButton
        if mouse_button_event.pressed:
            next_device = &"keyboard_mouse"
    elif event is InputEventMouseMotion:
        var mouse_motion_event := event as InputEventMouseMotion
        if mouse_motion_event.relative.length() >= MOUSE_MOTION_SWITCH_THRESHOLD:
            next_device = &"keyboard_mouse"

    if next_device != active_device:
        active_device = next_device
        active_device_changed.emit(active_device)
