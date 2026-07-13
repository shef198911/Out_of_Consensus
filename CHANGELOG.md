# Changelog

## M4.5.1.1 — Echo Objective and Smooth Free Aim Hotfix

- Corrected the pre-defeat Echo Node 1 objective so running past LATCH no longer claims that the encounter is complete.
- Kept the post-defeat Vektor-12 pickup objective unchanged.
- Added continuous free gamepad aiming instead of horizontal/diagonal/vertical snapping.
- Allowed the complete upward aiming arc.
- Limited downward gamepad aim to a 45-degree diagonal so Rin cannot fire directly into her feet.
- Added angular smoothing controlled by the existing Controller aim sensitivity setting.
- Kept mouse aiming, weapon balance, projectiles, movement, saves, checkpoint state and enemy behavior unchanged.
- Kept M4.5.2 AI perception work unstarted.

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
