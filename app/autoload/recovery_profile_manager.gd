extends Node

var enabled := false

func _ready() -> void:
    enabled = AppState.WEB3_ENABLED
    AppState.register_service(&"RecoveryProfileManager")

func is_available() -> bool:
    return enabled and NetworkStatus.is_online
