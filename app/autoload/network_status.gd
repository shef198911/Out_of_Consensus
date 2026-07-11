extends Node

signal status_changed(is_online: bool)

var is_online := false

func _ready() -> void:
    # M0 performs no network calls. Status remains local-only.
    AppState.register_service(&"NetworkStatus")

func set_online_status(value: bool) -> void:
    if value == is_online:
        return
    is_online = value
    status_changed.emit(is_online)
