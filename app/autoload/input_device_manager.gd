extends Node

signal active_device_changed(device_name: StringName)

var active_device: StringName = &"keyboard_mouse"

func _ready() -> void:
    AppState.register_service(&"InputDeviceManager")

func _input(event: InputEvent) -> void:
    var next_device := active_device
    if event is InputEventJoypadButton or event is InputEventJoypadMotion:
        next_device = &"gamepad"
    elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
        next_device = &"keyboard_mouse"
    if next_device != active_device:
        active_device = next_device
        active_device_changed.emit(active_device)
