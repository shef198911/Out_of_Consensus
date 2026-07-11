extends Control

@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var settings_button: Button = %SettingsButton
@onready var test_room_button: Button = %TestRoomButton
@onready var quit_button: Button = %QuitButton
@onready var build_label: Label = %BuildLabel
@onready var service_label: Label = %ServiceLabel
@onready var status_label: Label = %StatusLabel

func _ready() -> void:
    new_game_button.pressed.connect(_on_new_game_pressed)
    continue_button.pressed.connect(_on_continue_pressed)
    settings_button.pressed.connect(SceneRouter.show_settings)
    test_room_button.pressed.connect(SceneRouter.show_test_room)
    quit_button.pressed.connect(_on_quit_pressed)
    continue_button.disabled = not SaveManager.has_slot(AppState.active_slot_id)
    quit_button.visible = not OS.has_feature("web")
    build_label.text = "%s | Godot %s" % [
        AppState.BUILD_VERSION,
        Engine.get_version_info()["string"],
    ]
    service_label.text = "Autoload services: %d/%d" % [
        AppState.initialized_services.size(),
        AppState.EXPECTED_AUTOLOAD_COUNT,
    ]
    status_label.text = "Local-only build. Wallet and Unichain are disabled."

func _on_new_game_pressed() -> void:
    ProgressionManager.reset_for_new_game()
    if SaveManager.create_new_slot(AppState.active_slot_id):
        SceneRouter.show_empty_shell()
    else:
        status_label.text = "Could not create the local test slot."

func _on_continue_pressed() -> void:
    var save_data := SaveManager.load_slot(AppState.active_slot_id)
    if save_data.is_empty():
        status_label.text = "The local slot could not be loaded."
        continue_button.disabled = true
        return
    SceneRouter.show_empty_shell()

func _on_quit_pressed() -> void:
    get_tree().quit()
