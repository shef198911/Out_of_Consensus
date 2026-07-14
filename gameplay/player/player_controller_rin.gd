extends "res://gameplay/player/player_controller_adventure.gd"

# Rin v002 is authored around a deliberate 96x96 animation set. Movement is
# tuned here without changing the shared controller used by older test scenes.
const RIN_RUN_SPEED := 198.0
const RIN_LADDER_SPEED := 96.0
const RIN_LEDGE_PULL_DURATION := 0.625
const RIN_LEDGE_GRAB_LOCK := 0.48

var rin_ledge_grab_lock := 0.0
var rin_pending_pull_up := false


func _ready() -> void:
	if config != null:
		config = config.duplicate(true) as PlayerConfig
		config.max_run_speed = RIN_RUN_SPEED
		config.run_animation_threshold = 30.0
		config.land_state_time = 0.24
		# Rin has authored crouch frames. Do not squash the whole visual root.
		config.crouch_visual_offset_y = 0.0
		config.crouch_visual_scale_y = 1.0
		config.crouch_weapon_offset_y = 6.0

	ladder_climb_speed = RIN_LADDER_SPEED
	ladder_side_jump_speed = 158.0
	ledge_pull_up_duration = RIN_LEDGE_PULL_DURATION
	ledge_directional_jump_speed = 138.0
	ledge_drop_speed = 82.0

	super._ready()


func _physics_process(delta: float) -> void:
	rin_ledge_grab_lock = maxf(rin_ledge_grab_lock - delta, 0.0)
	if rin_pending_pull_up and rin_ledge_grab_lock <= 0.0 and ledge_active and not ledge_pulling_up:
		rin_pending_pull_up = false
		super._begin_pull_up()

	super._physics_process(delta)


func _enter_ledge(ledge: LedgeAnchor) -> void:
	super._enter_ledge(ledge)
	if ledge_active:
		rin_ledge_grab_lock = RIN_LEDGE_GRAB_LOCK
		rin_pending_pull_up = false


func _begin_pull_up() -> void:
	if rin_ledge_grab_lock > 0.0:
		rin_pending_pull_up = true
		return
	super._begin_pull_up()


# A normal jump press from a held ledge is now a deliberate pull-up. Dropping
# remains available with Down/Crouch, but the old instant sideways launch no
# longer skips Rin's authored climb animation.
func _jump_from_ledge(_direction: float) -> void:
	_begin_pull_up()


func _leave_ledge(preserve_velocity: bool) -> void:
	rin_ledge_grab_lock = 0.0
	rin_pending_pull_up = false
	super._leave_ledge(preserve_velocity)
