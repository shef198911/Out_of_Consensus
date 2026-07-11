extends Node

func _ready() -> void:
    AppState.register_service(&"AudioManager")

func play_ui_sound(_sound_id: StringName) -> void:
    # Audio assets are intentionally absent in M0.
    pass
