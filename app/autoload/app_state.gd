extends Node

signal state_changed(previous_state: int, new_state: int)

enum GameState {
	BOOTING,
	MENU,
	LOADING,
	PLAYING,
	PAUSED,
	CUTSCENE,
	RESULT,
	ERROR_RECOVERY,
}

const BUILD_VERSION := "0.3.5.2-m3-custom-language-selector-hotfix"
const CONTENT_VERSION := 1
const WEB3_ENABLED := false
const EXPECTED_AUTOLOAD_COUNT := 15

var current_state: GameState = GameState.BOOTING
var active_slot_id: StringName = &"slot_1"
var slot_selection_mode: StringName = &"continue"
var initialized_services: Array[StringName] = []


func _ready() -> void:
	register_service(&"AppState")


func register_service(service_name: StringName) -> void:
	if service_name not in initialized_services:
		initialized_services.append(service_name)
		print("[BOOT] Autoload ready: %s" % service_name)


func set_state(new_state: GameState) -> void:
	if new_state == current_state:
		return
	var previous_state := current_state
	current_state = new_state
	state_changed.emit(previous_state, current_state)


func get_state_label() -> String:
	return GameState.keys()[current_state]


func all_required_services_ready() -> bool:
	return initialized_services.size() == EXPECTED_AUTOLOAD_COUNT
