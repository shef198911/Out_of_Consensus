extends Node

var progression: Dictionary = {}

func _ready() -> void:
    AppState.register_service(&"ProgressionManager")

func reset_for_new_game() -> void:
    progression.clear()
