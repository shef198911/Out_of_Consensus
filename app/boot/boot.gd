extends Node

@onready var screen_container: Control = %CurrentScreenContainer
@onready var debug_overlay: CanvasLayer = %DebugOverlay
@onready var debug_label: Label = %DebugLabel

func _ready() -> void:
    SceneRouter.set_screen_container(screen_container)
    debug_overlay.visible = OS.is_debug_build()
    _refresh_debug_label()
    await get_tree().process_frame
    SceneRouter.show_main_menu()

func _refresh_debug_label() -> void:
    debug_label.text = LocalizationManager.format_text(&"boot.debug", [
        AppState.initialized_services.size(),
        AppState.EXPECTED_AUTOLOAD_COUNT,
    ])
    if not AppState.all_required_services_ready():
        push_warning("Not all required Autoload services are ready")
