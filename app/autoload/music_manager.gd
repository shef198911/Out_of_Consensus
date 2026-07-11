extends Node

var current_music_state: StringName = &"silent"

func _ready() -> void:
    AppState.register_service(&"MusicManager")

func set_music_state(next_state: StringName) -> void:
    current_music_state = next_state
