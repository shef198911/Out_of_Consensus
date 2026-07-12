extends Node

signal settings_changed

const SETTINGS_PATH := "user://settings.json"

var settings: Dictionary = {
    "master_volume": 0.8,
    "controller_aim_sensitivity": 0.5,
    "fullscreen": false,
    "reduced_shake": false,
    "low_vfx": false,
    "language": "ru",
}

func _ready() -> void:
    _load_settings()
    apply_settings()
    AppState.register_service(&"SettingsManager")

func _load_settings() -> void:
    if not FileAccess.file_exists(SETTINGS_PATH):
        return
    var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary:
        for key in parsed:
            settings[key] = parsed[key]

func save_settings() -> void:
    var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Could not save settings")
        return
    file.store_string(JSON.stringify(settings, "  "))
    file.close()
    settings_changed.emit()

func apply_settings() -> void:
    var volume := clampf(float(settings.get("master_volume", 0.8)), 0.0, 1.0)
    var bus_index := AudioServer.get_bus_index("Master")
    if bus_index >= 0:
        AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(volume, 0.0001)))
    if OS.has_feature("web"):
        return
    var fullscreen := bool(settings.get("fullscreen", false))
    DisplayServer.window_set_mode(
        DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_MAXIMIZED
    )

func set_master_volume(value: float) -> void:
    settings["master_volume"] = clampf(value, 0.0, 1.0)
    apply_settings()
    save_settings()

func set_fullscreen(enabled: bool) -> void:
    settings["fullscreen"] = enabled
    apply_settings()
    save_settings()

func get_controller_aim_sensitivity() -> float:
    return clampf(
        float(settings.get("controller_aim_sensitivity", 0.5)),
        0.2,
        1.5
    )

func set_controller_aim_sensitivity(value: float) -> void:
    settings["controller_aim_sensitivity"] = clampf(value, 0.2, 1.5)
    save_settings()

func get_language() -> StringName:
    var language := StringName(String(settings.get("language", "ru")))
    if language != &"ru" and language != &"en":
        return &"ru"
    return language

func set_language(language: StringName) -> void:
    var sanitized := language if language == &"ru" or language == &"en" else &"ru"
    settings["language"] = String(sanitized)
    save_settings()
