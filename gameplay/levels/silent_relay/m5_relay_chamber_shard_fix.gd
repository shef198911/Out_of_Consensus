extends Node

# Moves the three Relay Chamber reward shards onto the accessible
# upper Relay Core platform. This file intentionally changes no other logic.
const TARGET_POSITIONS := {
	&"M505ShardS49": Vector2(250.0, 1274.0),
	&"M505ShardS50": Vector2(535.0, 1274.0),
	&"M505ShardL4": Vector2(650.0, 1268.0),
}

var blockout: Node2D
var configured := false
var applied := false


func configure(_level: Node, _player: Node2D, p_blockout: Node2D) -> void:
	blockout = p_blockout
	configured = true
	if is_node_ready():
		_apply_when_ready()


func _ready() -> void:
	if configured:
		_apply_when_ready()


func _apply_when_ready() -> void:
	if applied or blockout == null or not is_instance_valid(blockout):
		return

	for _attempt in range(12):
		if _apply_positions():
			applied = true
			set_process(false)
			return
		await get_tree().process_frame

	push_error("M5.0.6 Relay Chamber shard fix could not find S49, S50 or L4")


func _apply_positions() -> bool:
	for node_name_variant in TARGET_POSITIONS:
		var node_name := StringName(String(node_name_variant))
		var shard := blockout.get_node_or_null(String(node_name)) as Node2D
		if shard == null:
			return false

	for node_name_variant in TARGET_POSITIONS:
		var node_name := StringName(String(node_name_variant))
		var shard := blockout.get_node(String(node_name)) as Node2D
		shard.position = TARGET_POSITIONS[node_name_variant] as Vector2
	return true
