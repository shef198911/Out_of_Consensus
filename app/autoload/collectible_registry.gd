extends Node

var collected_ids: Dictionary = {}

func _ready() -> void:
    AppState.register_service(&"CollectibleRegistry")
