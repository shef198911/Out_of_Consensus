extends Node

signal slot_saved(slot_id: StringName)
signal save_failed(slot_id: StringName, reason: String)
signal checkpoint_committed(slot_id: StringName, checkpoint_id: StringName)

const SAVE_DIRECTORY := "user://saves"
const SAVE_SCHEMA_VERSION := 1
const SLOT_IDS := [&"slot_1", &"slot_2", &"slot_3"]

var last_error_reason: String = ""


func _ready() -> void:
	_ensure_save_directory()
	AppState.register_service(&"SaveManager")


func _ensure_save_directory() -> bool:
	var absolute_path := ProjectSettings.globalize_path(SAVE_DIRECTORY)
	var error := DirAccess.make_dir_recursive_absolute(absolute_path)
	if error != OK and error != ERR_ALREADY_EXISTS:
		last_error_reason = "Could not create save directory: %s" % error_string(error)
		push_error(last_error_reason)
		return false
	return true


func get_slot_path(slot_id: StringName) -> String:
	return "%s/%s.json" % [SAVE_DIRECTORY, slot_id]


func has_slot(slot_id: StringName) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_id))


func get_last_error_reason() -> String:
	return last_error_reason


func get_slot_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for slot_id in SLOT_IDS:
		result.append(slot_id)
	return result


func has_any_slot() -> bool:
	for slot_id in SLOT_IDS:
		if has_slot(slot_id):
			return true
	return false


func get_slot_summary(slot_id: StringName) -> Dictionary:
	if not has_slot(slot_id):
		return {
			"slot_id": String(slot_id),
			"exists": false,
			"valid": true,
		}

	var payload := load_slot(slot_id)
	if payload.is_empty():
		return {
			"slot_id": String(slot_id),
			"exists": true,
			"valid": false,
			"error": last_error_reason,
		}

	var campaign_variant = payload.get("campaign", {})
	var campaign: Dictionary = {}
	if campaign_variant is Dictionary:
		campaign = campaign_variant as Dictionary

	var snapshot_variant = payload.get("checkpoint_snapshot", {})
	var snapshot: Dictionary = {}
	if snapshot_variant is Dictionary:
		snapshot = snapshot_variant as Dictionary

	return {
		"slot_id": String(slot_id),
		"exists": true,
		"valid": true,
		"current_level_id": String(campaign.get(
			"current_level_id",
			snapshot.get("level_id", "level_01_silent_relay")
		)),
		"checkpoint_id": String(campaign.get(
			"last_checkpoint_id",
			snapshot.get("checkpoint_id", "start")
		)),
		"saved_at_utc": String(payload.get(
			"saved_at_utc",
			payload.get("updated_at", "")
		)),
		"build_version": String(payload.get("build_version", "")),
	}


func select_slot(slot_id: StringName) -> bool:
	if slot_id not in SLOT_IDS:
		last_error_reason = "Unknown save slot: %s" % String(slot_id)
		return false
	AppState.active_slot_id = slot_id
	return true


func ensure_slot(slot_id: StringName) -> bool:
	if has_slot(slot_id):
		var existing_payload := load_slot(slot_id)
		if not existing_payload.is_empty():
			AppState.active_slot_id = slot_id
			return true
	return create_new_slot(slot_id)


func create_new_slot(slot_id: StringName) -> bool:
	var now := Time.get_datetime_string_from_system(true)
	var payload := {
		"schema_version": SAVE_SCHEMA_VERSION,
		"content_version": AppState.CONTENT_VERSION,
		"build_version": AppState.BUILD_VERSION,
		"slot_id": String(slot_id),
		"created_at": now,
		"saved_at_utc": now,
		"updated_at": now,
		"campaign":
		{
			"current_level_id": "level_01_silent_relay",
			"last_checkpoint_id": "start",
			"completed_levels": [],
		},
		"checkpoint_snapshot": {},
		"progression":
		{
			"unlocked_weapons": ["relay_9"],
			"weapon_upgrades": {},
		},
		"collectibles": {},
		"achievements": {},
	}
	var saved := save_slot(slot_id, payload)
	if saved:
		AppState.active_slot_id = slot_id
	return saved


func load_slot(slot_id: StringName) -> Dictionary:
	last_error_reason = ""
	var save_path := get_slot_path(slot_id)
	var payload := _load_payload_from_path(save_path)
	if not payload.is_empty():
		return payload

	var backup_path := save_path + ".bak"
	var backup_payload := _load_payload_from_path(backup_path)
	if backup_payload.is_empty():
		return {}

	backup_payload["recovered_from_backup"] = true
	return backup_payload


func save_slot(slot_id: StringName, payload: Dictionary) -> bool:
	last_error_reason = ""
	if not _ensure_save_directory():
		_report_save_failure(slot_id, last_error_reason)
		return false

	var save_path := get_slot_path(slot_id)
	var temporary_path := save_path + ".tmp"
	var backup_path := save_path + ".bak"
	var payload_to_write := payload.duplicate(true)
	var now := Time.get_datetime_string_from_system(true)

	payload_to_write["schema_version"] = SAVE_SCHEMA_VERSION
	payload_to_write["content_version"] = AppState.CONTENT_VERSION
	payload_to_write["build_version"] = AppState.BUILD_VERSION
	payload_to_write["saved_at_utc"] = now
	payload_to_write["updated_at"] = now
	payload_to_write["checksum"] = _calculate_checksum(payload_to_write)

	var serialized := JSON.stringify(payload_to_write, "  ", true, true)
	if not _stage_payload(slot_id, temporary_path, serialized):
		return false

	var save_absolute := ProjectSettings.globalize_path(save_path)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := ProjectSettings.globalize_path(backup_path)

	if FileAccess.file_exists(save_path):
		_cleanup_file(backup_path)
		var backup_error := DirAccess.copy_absolute(save_absolute, backup_absolute)
		if backup_error != OK:
			push_warning("Could not refresh save backup: %s" % error_string(backup_error))

		var remove_error := DirAccess.remove_absolute(save_absolute)
		if remove_error != OK:
			_cleanup_file(temporary_path)
			_report_save_failure(
				slot_id, "Could not replace previous save: %s" % error_string(remove_error)
			)
			return false

	var rename_error := DirAccess.rename_absolute(temporary_absolute, save_absolute)
	if rename_error != OK:
		push_warning(
			(
				"Atomic save rename failed, using direct-write fallback: %s"
				% error_string(rename_error)
			)
		)
		if not _write_text_file(save_path, serialized):
			_restore_backup(save_path, backup_path)
			_cleanup_file(temporary_path)
			_report_save_failure(slot_id, last_error_reason)
			return false
		_cleanup_file(temporary_path)

	if not _verify_written_payload(save_path):
		_restore_backup(save_path, backup_path)
		_report_save_failure(slot_id, "Final save verification failed")
		return false

	last_error_reason = ""
	slot_saved.emit(slot_id)
	return true


func commit_checkpoint(slot_id: StringName, level_id: StringName, snapshot: Dictionary) -> bool:
	if not ensure_slot(slot_id):
		return false

	var payload := load_slot(slot_id)
	if payload.is_empty():
		_report_save_failure(slot_id, "The active save slot could not be loaded")
		return false

	var checkpoint_snapshot := snapshot.duplicate(true)
	checkpoint_snapshot["level_id"] = String(level_id)
	checkpoint_snapshot["saved_at_utc"] = Time.get_datetime_string_from_system(true)

	var campaign: Dictionary = payload.get("campaign", {})
	var checkpoint_id := StringName(String(checkpoint_snapshot.get("checkpoint_id", "start")))
	campaign["current_level_id"] = String(level_id)
	campaign["last_checkpoint_id"] = String(checkpoint_id)
	payload["campaign"] = campaign
	payload["checkpoint_snapshot"] = checkpoint_snapshot

	var saved := save_slot(slot_id, payload)
	if saved:
		checkpoint_committed.emit(slot_id, checkpoint_id)
	return saved


func get_checkpoint_snapshot(slot_id: StringName, level_id: StringName) -> Dictionary:
	var payload := load_slot(slot_id)
	if payload.is_empty():
		return {}

	var snapshot_variant = payload.get("checkpoint_snapshot", {})
	if not (snapshot_variant is Dictionary):
		return {}
	var snapshot := snapshot_variant as Dictionary
	if snapshot.is_empty():
		return {}
	if String(snapshot.get("level_id", "")) != String(level_id):
		return {}
	return snapshot.duplicate(true)


func _load_payload_from_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error_reason = (
			"Could not open save slot: %s (%s)"
			% [
				path,
				error_string(FileAccess.get_open_error()),
			]
		)
		push_error(last_error_reason)
		return {}
	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error_reason = "Save slot is not valid JSON: %s" % path
		push_error(last_error_reason)
		return {}

	var payload := parsed as Dictionary
	var schema_version := int(payload.get("schema_version", 0))
	if schema_version <= 0 or schema_version > SAVE_SCHEMA_VERSION:
		last_error_reason = (
			"Unsupported save schema in %s: %d"
			% [
				path,
				schema_version,
			]
		)
		push_error(last_error_reason)
		return {}

	var stored_checksum := String(payload.get("checksum", ""))
	if not stored_checksum.is_empty():
		var expected_checksum := _calculate_checksum(payload)
		if stored_checksum != expected_checksum:
			var source_build := String(payload.get("build_version", ""))
			if source_build == "0.3.2-m3-checkpoint-save":
				# M3.2 originally calculated the checksum before JSON converted all
				# numbers to floats. Such files are valid JSON but fail the old
				# self-check after loading. Accept them once and rewrite them with the
				# normalized checksum on the next successful save.
				push_warning("Legacy save checksum mismatch accepted for migration: %s" % path)
			else:
				last_error_reason = "Save checksum mismatch: %s" % path
				push_error(last_error_reason)
				return {}

	last_error_reason = ""
	return payload


func _calculate_checksum(payload: Dictionary) -> String:
	var checksum_payload := payload.duplicate(true)
	checksum_payload.erase("checksum")

	# JSON parsing converts every number to float. Normalize through the same
	# round-trip before hashing so an integer written as 12 and loaded as 12.0
	# produces exactly the same checksum.
	var normalized_text := JSON.stringify(checksum_payload, "", true, true)
	var normalized_variant = JSON.parse_string(normalized_text)
	if not (normalized_variant is Dictionary):
		return normalized_text.sha256_text()
	var canonical_text := JSON.stringify(normalized_variant, "", true, true)
	return canonical_text.sha256_text()


func _stage_payload(slot_id: StringName, temporary_path: String, serialized: String) -> bool:
	if not _write_text_file(temporary_path, serialized):
		_report_save_failure(slot_id, last_error_reason)
		return false
	if not _verify_written_payload(temporary_path):
		_cleanup_file(temporary_path)
		_report_save_failure(slot_id, "Temporary save verification failed")
		return false
	return true


func _write_text_file(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		last_error_reason = (
			"Could not write save file %s: %s"
			% [
				path,
				error_string(FileAccess.get_open_error()),
			]
		)
		return false
	file.store_string(text)
	file.flush()
	file.close()
	return true


func _verify_written_payload(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var payload := parsed as Dictionary
	var stored_checksum := String(payload.get("checksum", ""))
	return not stored_checksum.is_empty() and stored_checksum == _calculate_checksum(payload)


func _restore_backup(save_path: String, backup_path: String) -> void:
	if not FileAccess.file_exists(backup_path):
		return
	_cleanup_file(save_path)
	var restore_error := DirAccess.copy_absolute(
		ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(save_path)
	)
	if restore_error != OK:
		push_error("Could not restore save backup: %s" % error_string(restore_error))


func _cleanup_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if error != OK:
		push_warning("Could not remove temporary save file: %s" % error_string(error))


func _report_save_failure(slot_id: StringName, reason: String) -> void:
	last_error_reason = reason
	push_error(reason)
	save_failed.emit(slot_id, reason)
