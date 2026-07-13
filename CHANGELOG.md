# Changelog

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
