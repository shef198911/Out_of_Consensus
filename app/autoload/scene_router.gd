extends Node

signal route_changed(scene_path: String)
signal route_failed(scene_path: String, reason: String)

const MAIN_MENU_SCENE := "res://ui/menus/main_menu.tscn"
const SAVE_SLOTS_SCENE := "res://ui/menus/save_slots.tscn"
const SETTINGS_SCENE := "res://ui/menus/settings_menu.tscn"
const EMPTY_SHELL_SCENE := "res://ui/menus/empty_shell.tscn"
const TEST_ROOM_SCENE := "res://tests/scenes/test_room.tscn"
const SILENT_RELAY_SCENE := "res://levels/level_01_silent_relay/level_01.tscn"

var _screen_container: Control
var _current_screen: Node


func _ready() -> void:
	AppState.register_service(&"SceneRouter")


func set_screen_container(container: Control) -> void:
	_screen_container = container


func show_main_menu() -> void:
	_change_screen(MAIN_MENU_SCENE, AppState.GameState.MENU)


func show_save_slots(mode: StringName) -> void:
	AppState.slot_selection_mode = mode
	_change_screen(SAVE_SLOTS_SCENE, AppState.GameState.MENU)


func show_settings() -> void:
	_change_screen(SETTINGS_SCENE, AppState.GameState.MENU)


func show_empty_shell() -> void:
	_change_screen(EMPTY_SHELL_SCENE, AppState.GameState.MENU)


func show_test_room() -> void:
	_change_screen(TEST_ROOM_SCENE, AppState.GameState.PLAYING)


func show_silent_relay() -> void:
	_change_screen(SILENT_RELAY_SCENE, AppState.GameState.PLAYING)


func _change_screen(scene_path: String, target_state: int) -> void:
	if not is_instance_valid(_screen_container):
		_fail(scene_path, "Screen container is not registered")
		return
	AppState.set_state(AppState.GameState.LOADING)
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		_fail(scene_path, "Scene could not be loaded")
		return
	var next_screen := packed_scene.instantiate()
	if is_instance_valid(_current_screen):
		_current_screen.queue_free()
	_current_screen = next_screen
	_screen_container.add_child(_current_screen)
	AppState.set_state(target_state)
	route_changed.emit(scene_path)


func _fail(scene_path: String, reason: String) -> void:
	AppState.set_state(AppState.GameState.ERROR_RECOVERY)
	push_error("Route failed: %s - %s" % [scene_path, reason])
	route_failed.emit(scene_path, reason)
