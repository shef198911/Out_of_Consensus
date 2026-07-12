extends Node

signal progression_loaded(slot_id: StringName)
signal weapon_unlocked(weapon_id: StringName)

const DEFAULT_WEAPONS: Array[StringName] = [&"relay_9"]

var progression: Dictionary = {}
var loaded_slot_id: StringName = &""


func _ready() -> void:
	reset_for_new_game()
	AppState.register_service(&"ProgressionManager")


func reset_for_new_game() -> void:
	loaded_slot_id = &""
	progression = {
		"unlocked_weapons": ["relay_9"],
		"weapon_upgrades": {},
	}


func load_for_slot(slot_id: StringName) -> bool:
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		reset_for_new_game()
		loaded_slot_id = slot_id
		return false
	var progression_variant = payload.get("progression", {})
	progression = (
		(progression_variant as Dictionary).duplicate(true)
		if progression_variant is Dictionary
		else {}
	)
	_normalize_progression()
	loaded_slot_id = slot_id
	progression_loaded.emit(slot_id)
	return true


func get_unlocked_weapons() -> Array[StringName]:
	_ensure_active_slot_loaded()
	var result: Array[StringName] = []
	var unlocked_variant = progression.get("unlocked_weapons", [])
	if unlocked_variant is Array:
		for weapon_variant in unlocked_variant as Array:
			var weapon_id := StringName(String(weapon_variant))
			if not weapon_id.is_empty() and weapon_id not in result:
				result.append(weapon_id)
	for default_weapon in DEFAULT_WEAPONS:
		if default_weapon not in result:
			result.append(default_weapon)
	return result


func is_weapon_unlocked(weapon_id: StringName) -> bool:
	return weapon_id in get_unlocked_weapons()


func unlock_weapon(weapon_id: StringName) -> bool:
	_ensure_active_slot_loaded()
	var unlocked := get_unlocked_weapons()
	if weapon_id in unlocked:
		return true
	unlocked.append(weapon_id)
	var serialized: Array[String] = []
	for unlocked_id in unlocked:
		serialized.append(String(unlocked_id))
	progression["unlocked_weapons"] = serialized
	if not _save_active_progression():
		return false
	weapon_unlocked.emit(weapon_id)
	return true


func _ensure_active_slot_loaded() -> void:
	if loaded_slot_id == AppState.active_slot_id:
		return
	load_for_slot(AppState.active_slot_id)


func _normalize_progression() -> void:
	var unlocked := get_unlocked_weapons_without_reload()
	var serialized: Array[String] = []
	for weapon_id in unlocked:
		serialized.append(String(weapon_id))
	progression["unlocked_weapons"] = serialized
	var upgrades_variant = progression.get("weapon_upgrades", {})
	if not (upgrades_variant is Dictionary):
		progression["weapon_upgrades"] = {}


func get_unlocked_weapons_without_reload() -> Array[StringName]:
	var result: Array[StringName] = []
	var unlocked_variant = progression.get("unlocked_weapons", [])
	if unlocked_variant is Array:
		for weapon_variant in unlocked_variant as Array:
			var weapon_id := StringName(String(weapon_variant))
			if not weapon_id.is_empty() and weapon_id not in result:
				result.append(weapon_id)
	for default_weapon in DEFAULT_WEAPONS:
		if default_weapon not in result:
			result.append(default_weapon)
	return result


func _save_active_progression() -> bool:
	var slot_id := AppState.active_slot_id
	if not SaveManager.ensure_slot(slot_id):
		return false
	var payload := SaveManager.load_slot(slot_id)
	if payload.is_empty():
		return false
	payload["progression"] = progression.duplicate(true)
	var saved := SaveManager.save_slot(slot_id, payload)
	if saved:
		loaded_slot_id = slot_id
	return saved
