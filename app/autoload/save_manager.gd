extends Node

const SAVE_DIRECTORY := "user://saves"
const SAVE_SCHEMA_VERSION := 1

func _ready() -> void:
    _ensure_save_directory()
    AppState.register_service(&"SaveManager")

func _ensure_save_directory() -> void:
    var absolute_path := ProjectSettings.globalize_path(SAVE_DIRECTORY)
    var error := DirAccess.make_dir_recursive_absolute(absolute_path)
    if error != OK and error != ERR_ALREADY_EXISTS:
        push_error("Could not create save directory: %s" % error_string(error))

func get_slot_path(slot_id: StringName) -> String:
    return "%s/%s.json" % [SAVE_DIRECTORY, slot_id]

func has_slot(slot_id: StringName) -> bool:
    return FileAccess.file_exists(get_slot_path(slot_id))

func create_new_slot(slot_id: StringName) -> bool:
    var payload := {
        "schema_version": SAVE_SCHEMA_VERSION,
        "content_version": AppState.CONTENT_VERSION,
        "slot_id": String(slot_id),
        "created_at": Time.get_datetime_string_from_system(true),
        "updated_at": Time.get_datetime_string_from_system(true),
        "campaign": {
            "current_level": "level_01_silent_relay",
            "checkpoint_id": "start",
            "completed_levels": [],
        },
        "progression": {},
        "collectibles": {},
        "achievements": {},
    }
    var saved := save_slot(slot_id, payload)
    if saved:
        AppState.active_slot_id = slot_id
    return saved

func load_slot(slot_id: StringName) -> Dictionary:
    var path := get_slot_path(slot_id)
    if not FileAccess.file_exists(path):
        return {}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        push_error("Could not open save slot: %s" % path)
        return {}
    var text := file.get_as_text()
    var parsed = JSON.parse_string(text)
    if not (parsed is Dictionary):
        push_error("Save slot is not valid JSON: %s" % path)
        return {}
    return parsed

func save_slot(slot_id: StringName, payload: Dictionary) -> bool:
    _ensure_save_directory()
    var save_path := get_slot_path(slot_id)
    var temporary_path := save_path + ".tmp"
    var backup_path := save_path + ".bak"
    payload["schema_version"] = SAVE_SCHEMA_VERSION
    payload["updated_at"] = Time.get_datetime_string_from_system(true)

    var file := FileAccess.open(temporary_path, FileAccess.WRITE)
    if file == null:
        push_error("Could not write temporary save: %s" % temporary_path)
        return false
    file.store_string(JSON.stringify(payload, "  "))
    file.flush()
    file.close()

    var save_absolute := ProjectSettings.globalize_path(save_path)
    var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
    var backup_absolute := ProjectSettings.globalize_path(backup_path)

    if FileAccess.file_exists(save_path):
        DirAccess.copy_absolute(save_absolute, backup_absolute)
        DirAccess.remove_absolute(save_absolute)

    var rename_error := DirAccess.rename_absolute(temporary_absolute, save_absolute)
    if rename_error != OK:
        push_error("Could not finalize save: %s" % error_string(rename_error))
        return false
    return true
