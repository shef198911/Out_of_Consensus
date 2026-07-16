extends Node

# Run smoothing patch — DISABLED (from_scratch run cycle v001).
#
# The new run frames are authored pre-centered:
#   - pelvis axis fixed at the canvas center, feet on a fixed baseline,
#   - uniform character height across all 8 frames,
#   - intentional flight-phase lift on frames 3 and 7.
#
# The previous runtime corrections in this file (FPS clamp 6.6–9.2,
# 0.96 visual scale, ground-line anchor cancellation) were built for the old
# broken frames. With the new animation they would fight it: flatten the
# flight phase and slow the intended 12 FPS playback.
#
# Kept as an inert Node so the existing scene reference (player.tscn) stays
# valid. base_run now plays natively at 12 FPS with the VISUAL_OFFSET applied
# by rin_character_visual.gd.

func _ready() -> void:
	set_process(false)
	set_physics_process(false)
