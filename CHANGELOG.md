# Changelog

## M4.5.1.3 — Right-Stick Vertical Axis Fix

- Fixed a controller compatibility regression where stepped aiming did not react vertically.
- Added detection across the common right-stick vertical axes 3, 4 and 5.
- Captured per-device resting baselines before gameplay begins.
- Ignored trigger-like axes that rest near -1 or +1.
- Kept left-stick crouching completely outside the aiming calculation.
- Preserved upward steps at 30°, 50°, 70° and 90°.
- Preserved the deliberate 30° downward position and hard 90° upper stop.
- Preserved mouse aiming and all previously confirmed gameplay systems.

## M4.5.1.2 — Deliberate Stepped Gamepad Aim

- Removed the continuous free gamepad aiming introduced in M4.5.1.1.
- Restored point-based aiming with fixed upward positions at 30°, 50°, 70° and 90°.
- Added a hard stop at 90° so the weapon cannot rotate beyond vertical.
- Limited downward aiming to one 30° position.
- Required a deliberate strong downward press on the right stick before the lower position can activate.
- Removed the classic left-stick fallback from aiming so crouching cannot lower the weapon.
- Preserved immediate horizontal facing and return-to-horizontal behavior when the right stick is released.
- Preserved mouse aiming, weapon balance, movement, saves, checkpoints and enemy behavior.
- M4.5.2 AI perception work remains unstarted.

## M4.5.1.1 — Echo Objective and Smooth Free Aim Hotfix

- Corrected the pre-defeat Echo Node 1 objective so running past LATCH no longer claims that the encounter is complete.
- Kept the post-defeat Vektor-12 pickup objective unchanged.
- Added continuous free gamepad aiming as an experiment; this was rejected in testing and replaced by M4.5.1.2.
- Kept mouse aiming, weapon balance, projectiles, movement, saves, checkpoint state and enemy behavior unchanged.

## M4.5.1 — Open Relay Yard LATCH Contact

- Changed `EncounterController` so gate locking is opt-in instead of the default.
- Added an optional start-signal switch for open contacts that should not replace the current traversal objective.
- Removed both physical gate bodies and the locked-arena status panel from the Relay Yard encounter scene.
- Kept the route open before, during and after LATCH-01 activation.
- Preserved checkpoint completion, unsaved reward rollback, 100 score, death-position reward placement and the mandatory Vektor-12 drop.
- Preserved the temporary first-hit tutorial behavior; perception and autonomous detection belong to M4.5.2.
- Preserved KITE, weapons, saves, geometry, movement and completion-screen behavior.

## M4.4.4 — Reload Input Hotfix

- Replaced the reload `just_pressed` check with an explicit rising-edge state.
- Added a direct standard gamepad Y / Triangle fallback.
- Preserved Echo Node reload suppression.
- Preserved the M4.4.2/M4.4.3 gamepad aiming compatibility logic.
