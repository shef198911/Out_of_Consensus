# Changelog

## M4.5.1.4 — Aim Script Parse Fix

- Fixed the Godot parse error caused by redeclaring `GAMEPAD_VERTICAL_AXIS_CANDIDATES` in `weapon_controller_smooth_aim.gd`.
- Removed duplicate controller-axis constants, baselines and detection code from the child script.
- Reused the stable parent `WeaponController` right-stick axis reader.
- Kept only the stepped aiming override in the child script.
- Preserved upward positions at 30°, 50°, 70° and 90°.
- Preserved the hard 90° upper limit and deliberate 30° downward position.
- Preserved the exclusion of left-stick crouching from the final aim vector.
- Preserved mouse aiming and all previously confirmed gameplay systems.
- M4.5.2 AI perception work remains unstarted.

## M4.5.1.3 — Right-Stick Vertical Axis Fix

- Attempted controller compatibility handling across common vertical axes.
- This child implementation duplicated a parent-class member and failed to parse.
- Replaced by M4.5.1.4.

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

- Fixed the Godot parse error caused by redeclaring `GAMEPAD_VERTICAL_AXIS_CANDIDATES` in `weapon_controller_smooth_aim.gd`.
- Removed duplicate controller-axis constants, baselines and detection code from the child script.
- Reused the stable parent `WeaponController` right-stick axis reader.
- Kept only the stepped aiming override in the child script.
- Preserved upward positions at 30°, 50°, 70° and 90°.
- Preserved the hard 90° upper limit and deliberate 30° downward position.
- Preserved the exclusion of left-stick crouching from the final aim vector.
- Preserved mouse aiming and all previously confirmed gameplay systems.
- M4.5.2 AI perception work remains unstarted.

## M4.5.1.3 — Right-Stick Vertical Axis Fix

- Attempted controller compatibility handling across common vertical axes.
- This child implementation duplicated a parent-class member and failed to parse.
- Replaced by M4.5.1.4.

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
