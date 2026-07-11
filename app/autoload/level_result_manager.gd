extends Node

var best_results: Dictionary = {}

func _ready() -> void:
    AppState.register_service(&"LevelResultManager")
