class_name CheckpointStateRegistry
extends Node

signal object_registered(state_id: StringName)
signal snapshot_restored

var _objects: Dictionary = {}


func register_tree(root: Node) -> void:
	_objects.clear()
	for child in root.find_children("*", "", true, false):
		if child.is_in_group(&"checkpoint_state_object"):
			register_object(child)


func register_object(object: Node) -> bool:
	if not object.has_method(&"get_checkpoint_state_id"):
		push_error("Checkpoint state object is missing get_checkpoint_state_id(): %s" % object.get_path())
		return false
	if not object.has_method(&"capture_checkpoint_state"):
		push_error(
			"Checkpoint state object is missing capture_checkpoint_state(): %s"
			% object.get_path()
		)
		return false
	if not object.has_method(&"restore_checkpoint_state"):
		push_error(
			"Checkpoint state object is missing restore_checkpoint_state(): %s"
			% object.get_path()
		)
		return false

	var state_id := StringName(String(object.call(&"get_checkpoint_state_id")))
	if String(state_id).is_empty():
		push_error("Checkpoint state object has an empty ID: %s" % object.get_path())
		return false
	if _objects.has(state_id):
		push_error("Duplicate checkpoint state ID: %s" % String(state_id))
		return false

	_objects[state_id] = object
	object_registered.emit(state_id)
	return true


func capture_snapshot() -> Dictionary:
	var snapshot: Dictionary = {}
	var state_ids := _objects.keys()
	state_ids.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))

	for state_id_variant in state_ids:
		var state_id := StringName(String(state_id_variant))
		var object_variant = _objects.get(state_id)
		if not (object_variant is Node):
			continue
		var object := object_variant as Node
		if not is_instance_valid(object):
			continue
		var state_variant = object.call(&"capture_checkpoint_state")
		if state_variant is Dictionary:
			snapshot[String(state_id)] = (state_variant as Dictionary).duplicate(true)
	return snapshot


func restore_snapshot(snapshot: Dictionary) -> void:
	for state_id_variant in _objects.keys():
		var state_id := StringName(String(state_id_variant))
		var object_variant = _objects.get(state_id)
		if not (object_variant is Node):
			continue
		var object := object_variant as Node
		if not is_instance_valid(object):
			continue

		var state: Dictionary = {}
		var saved_variant = snapshot.get(String(state_id), {})
		if saved_variant is Dictionary:
			state = (saved_variant as Dictionary).duplicate(true)
		if state.is_empty() and object.has_method(&"get_default_checkpoint_state"):
			var default_variant = object.call(&"get_default_checkpoint_state")
			if default_variant is Dictionary:
				state = (default_variant as Dictionary).duplicate(true)
		object.call(&"restore_checkpoint_state", state)

	snapshot_restored.emit()


func get_registered_count() -> int:
	return _objects.size()
