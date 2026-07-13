class_name SilentRelayRouteDefinition
extends RefCounted

const LEVEL_ID := &"silent_relay"
const TARGET_TIME_SECONDS := 1320
const TARGET_SCREEN_MIN := 22
const TARGET_SCREEN_MAX := 26
const REQUIRED_SYNC_COUNT := 4
const ECHO_NODE_COUNT := 3
const MAX_ACTIVE_ENEMIES := 4
const ORDINARY_COMBAT_LOCKS_ROUTE := false

const REQUIRED_SYNC_IDS: Array[StringName] = [
	&"sync_a",
	&"sync_b",
	&"sync_c",
	&"sync_d",
]

const SECTION_ORDER: Array[StringName] = [
	&"landing_pad",
	&"relay_yard_central_lock",
	&"antenna_wing",
	&"drain_network",
	&"power_workshop",
	&"signal_spine",
	&"relay_chamber",
]

const BRANCHES: Array[Dictionary] = [
	{
		"id": &"antenna_wing",
		"display_name_ru": "Antenna Wing",
		"display_name_en": "Antenna Wing",
		"stage": 1,
		"sync_id": &"sync_a",
		"task": &"vertical_platforming",
		"primary_enemy": &"kite",
		"opens_after_sync_count": 0,
	},
	{
		"id": &"drain_network",
		"display_name_ru": "Drain Network",
		"display_name_en": "Drain Network",
		"stage": 1,
		"sync_id": &"sync_b",
		"task": &"weak_panel_and_cover",
		"primary_enemy": &"pin",
		"opens_after_sync_count": 0,
	},
	{
		"id": &"power_workshop",
		"display_name_ru": "Power Workshop",
		"display_name_en": "Power Workshop",
		"stage": 2,
		"sync_id": &"sync_c",
		"task": &"power_alignment_puzzle",
		"primary_enemy": &"mixed",
		"opens_after_sync_count": 2,
	},
	{
		"id": &"signal_spine",
		"display_name_ru": "Signal Spine",
		"display_name_en": "Signal Spine",
		"stage": 2,
		"sync_id": &"sync_d",
		"task": &"open_multilevel_combat",
		"primary_enemy": &"mixed",
		"opens_after_sync_count": 2,
	},
]

const SHORTCUTS: Array[Dictionary] = [
	{
		"id": &"signal_spine_to_central_lock",
		"from": &"signal_spine",
		"to": &"relay_yard_central_lock",
		"opens_after_sync_count": 4,
		"target_return_seconds_min": 60,
		"target_return_seconds_max": 90,
	},
]

const ACCESS_STAGES: Array[Dictionary] = [
	{
		"stage": 1,
		"required_sync_count": 0,
		"branch_ids": [&"antenna_wing", &"drain_network"],
	},
	{
		"stage": 2,
		"required_sync_count": 2,
		"branch_ids": [&"power_workshop", &"signal_spine"],
	},
]


static func get_branch(branch_id: StringName) -> Dictionary:
	for branch in BRANCHES:
		if StringName(branch.get("id", &"")) == branch_id:
			return branch
	return {}


static func get_stage_branch_ids(stage: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for branch in BRANCHES:
		if int(branch.get("stage", 0)) == stage:
			result.append(StringName(branch.get("id", &"")))
	return result


static func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var branch_ids: Array[StringName] = []
	var sync_ids: Array[StringName] = []

	if BRANCHES.size() != REQUIRED_SYNC_COUNT:
		errors.append("Expected exactly four target branches.")

	for branch in BRANCHES:
		var branch_id := StringName(branch.get("id", &""))
		var sync_id := StringName(branch.get("sync_id", &""))
		var stage := int(branch.get("stage", 0))

		if branch_id.is_empty():
			errors.append("Branch without id.")
		elif branch_id in branch_ids:
			errors.append("Duplicate branch id: %s" % String(branch_id))
		else:
			branch_ids.append(branch_id)

		if sync_id.is_empty():
			errors.append("Branch without synchronizer: %s" % String(branch_id))
		elif sync_id in sync_ids:
			errors.append("Duplicate synchronizer id: %s" % String(sync_id))
		else:
			sync_ids.append(sync_id)

		if stage not in [1, 2]:
			errors.append("Invalid access stage for %s." % String(branch_id))

	for required_sync_id in REQUIRED_SYNC_IDS:
		if required_sync_id not in sync_ids:
			errors.append("Missing required synchronizer: %s" % String(required_sync_id))

	if get_stage_branch_ids(1).size() != 2:
		errors.append("Stage 1 must contain two branches.")
	if get_stage_branch_ids(2).size() != 2:
		errors.append("Stage 2 must contain two branches.")
	if SHORTCUTS.size() != 1:
		errors.append("Silent Relay requires one mandatory return shortcut.")
	if ORDINARY_COMBAT_LOCKS_ROUTE:
		errors.append("Ordinary combat must not lock the route.")

	return errors
