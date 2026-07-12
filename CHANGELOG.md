# Changelog

## 0.4.2.1.2-m4-completion-a-routing-hotfix - 2026-07-13

- Fixed the actual gamepad A conflict on the Silent Relay completion screen.
- Root cause: `PlayerController._input` captures standardized gamepad A for jump and marks the raw event handled before the level result handler can receive it.
- The completion flow now disables PlayerController input while the result overlay is active.
- Added a frame-level `jump` action fallback, which remains visible even when a raw event was handled elsewhere.
- Player input is explicitly restored on checkpoint/state restoration paths.
- Start, B/Cancel, Enter, Esc and mouse return paths remain unchanged.
- Enemy AI, encounter state, score, saves and level geometry remain unchanged.
- M4.2.1.2 requires owner gamepad verification before push.

## 0.4.2.1.1-m4-gamepad-face-button-hotfix - 2026-07-13

- Fixed completion-screen confirmation for controllers whose physical A button is not reported as standardized joypad button index 0.
- Added the gameplay `jump` action as a completion confirmation path.
- Accepts any pressed face button index 0-3 on the result screen, covering Xbox, Nintendo-style and generic controller layouts.
- Keeps Start, B/Cancel, Enter, Esc and mouse return paths unchanged.
- Enemy AI, encounter state, score, checkpoints, geometry and saves are unchanged.
- M4.2.1.1 requires owner gamepad verification before push.

## 0.4.2.1-m4-completion-menu-hotfix - 2026-07-13

- Fixed the Silent Relay completion overlay so its Main Menu action remains responsive.
- Routed keyboard and gamepad completion input through `_input`, before GUI consumption can hide it from `_unhandled_input`.
- Added Enter/A accept and Esc/B cancel as valid ways to leave the result screen.
- Kept mouse activation on the visible completion button and made non-interactive completion controls ignore pointer input.
- Forced the completion overlay and button to process independently of pause state.
- Added a one-shot transition guard and deferred Main Menu routing to avoid duplicate or in-callback screen replacement.
- Explicitly clears SceneTree pause before returning to Main Menu.
- Kept LATCH-01 combat, encounter persistence, saves, score and level geometry unchanged.
- M4.2.1 requires owner runtime verification before push.

## 0.4.2-m4-latch-encounter — 2026-07-12

- Added the reusable LATCH-01 greybox enemy with 60 HP, 34 impact threshold, 82 px/s movement, 430 px vision and a 105-degree view sector.
- Added its telegraphed burst: 0.55-second preparation, three 10-damage projectiles at 0.13-second intervals and a 1.55-second cooldown.
- The first Relay Yard LATCH faces away and waits for Rin's first hit before entering combat, matching the level-one introduction sequence.
- Added a two-gate encounter lock before Echo Node 1; both gates open only after LATCH-01 is disabled.
- Added checkpoint-aware encounter persistence: death, F9 and pre-save fall recovery reset the encounter, while Echo Node 1 commits the completed state.
- Added a 100-point encounter reward that is removed again if the unsaved encounter is reset.
- Enemy projectiles collide with world geometry, low cover and Rin's Hurtbox.
- Corrected fall recovery so the intended 25 HP penalty survives the checkpoint-position reset.
- Kept LATCH melee, weak-point multiplier, final art, final animation, audio, Vektor-12, Web3 and Unichain outside M4.2.
- M4.2 requires owner runtime verification in Godot 4.7 before commit and push.

## 0.4.1.1-m4-silent-relay-jump-hotfix — 2026-07-12

- Raised the fixed normal-jump arc from approximately 65 px to approximately 80 px by changing the fixed cut velocity from -310 to -380 px/s.
- Replaced the original-takeoff 100 px combined-apex calculation with a second full fixed jump from the current airborne position.
- First and second Jump presses now use the same -520 px/s launch, -380 px/s cut and 80 ms input lock.
- Kept one airborne extra jump only; a third press remains ignored until landing.
- Kept save/checkpoint formats, combat, horizontal movement, Silent Relay geometry and Web3-disabled state unchanged.
- M4.1.1 was later owner-accepted and pushed; the remaining full M4.1 regression checklist stays open.

## 0.4.1-m4-silent-relay-greybox-foundation — 2026-07-12

- Added the first traversable Silent Relay greybox route with six macro sections.
- Added three Echo Nodes, bridge-power and main-relay terminals, hazards, fall recovery and a gated exit.
- Added ordinary and double-jump routes, 12 checkpoint Shards and bilingual level HUD/objectives.
- Routed New Game and Continue into Silent Relay while keeping the Test Room available.
- Kept final enemies, art, audio, paid assets, Web3 and Unichain outside this foundation.


## 0.2.12-m2-menu-turn-hotfix — 2026-07-12

- Replaced invalid `focus_neighbor_previous` and `focus_neighbor_next` assignments with Godot 4.7 `focus_previous` and `focus_next`.
- Restored complete menu initialization, default focus and gamepad A confirmation.
- Applied the menu fix to Main Menu, Settings and the local new-game shell.
- Movement direction now owns Rin's body facing while moving, preventing ordinary backward-walking locomotion.
- When the right stick is released, gamepad rest aim follows the current movement direction.
- Active mouse or right-stick aiming remains independent from movement.
- Kept Web3 and Unichain disabled.

## 0.2.11-m2-gamepad-menu-navigation — 2026-07-12

- Added automatic initial focus to the main menu, Settings and the local new-game shell.
- Added explicit cyclic up/down focus neighbors so D-pad and left-stick menu navigation do not depend on automatic layout guessing.
- Disabled Continue in the focus chain when no local save slot exists.
- Kept left/right input on Settings sliders for live value adjustment.
- Added gamepad B / `ui_cancel` return from Settings and the local new-game shell.
- Preserved mouse operation on every menu.
- Left gameplay movement, jump, aim, shooting, crouch and collision unchanged.
- Kept Web3 and Unichain disabled.

## 0.2.10-m2-keyboard-jump-rebuild — 2026-07-12

- Rebuilt keyboard jump input so keyboard and gamepad presses are queued separately.
- Removed keyboard jump dependence on `Input.is_action_just_pressed`, preventing one physical press from being observed by two different input paths.
- Keyboard jump now has one stable full arc and is not cut in mid-air by a transient lost key state.
- Gamepad jump behavior remains unchanged, including the existing short-hop release behavior.
- Added W and Up as alternate keyboard jump keys alongside Space.
- Added a 150 px/s minimum horizontal launch speed for keyboard running jumps so simultaneous direction+jump does not become a stationary hop.
- Reduced no-input air braking from the previous full air acceleration to a small dedicated drag value, preserving running-jump momentum.
- Added active jump-source reporting to the movement debug panel.
- Kept M2.9 gamepad aim assist, platform categories, crouch, low cover and weapon behavior unchanged.
- Kept Web3 and Unichain disabled.

## 0.2.9-m2-gamepad-diagonal-assist — 2026-07-12

- Replaced the narrow vertical-dominant diagonal gate with assisted eight-direction right-stick aiming.
- Added broad and immediate up-left, up-right, down-left and down-right sectors.
- Kept instant horizontal left/right side switching from M2.8.
- Added direct pure up/down sectors when the vertical axis clearly dominates.
- Releasing the right stick still returns aim to the last straight horizontal side.
- Controller sensitivity now changes how much vertical tilt is needed to leave the horizontal sector.
- Keyboard/mouse movement, platform collision, crouch and Relay-9 firing were left unchanged.
- Kept Web3 and Unichain disabled.

## 0.2.8-m2-gamepad-aim-snap — 2026-07-11

- Changed right-stick horizontal aiming to an immediate left/right snap.
- Removed the 180-degree angular interpolation that could rotate the crosshair through the lower semicircle when changing sides.
- Vertical and diagonal aiming now begins only when the vertical stick axis is deliberately stronger than the horizontal axis.
- Releasing the right stick returns the aim to a straight horizontal rest direction.
- The last deliberate horizontal side becomes the new straight rest direction.
- Controller sensitivity remains active for vertical/diagonal aim response.
- Keyboard/mouse movement, platform collision, crouch and Relay-9 firing were left unchanged.
- Kept Web3 and Unichain disabled.

## 0.2.7-m2-platform-types — 2026-07-11

- Corrected the test-room geometry after all raised blocks had been converted to one-way collision in M2.6.
- Added clearly separated solid steps/blocks that collide from every side and cannot be crossed.
- Kept deliberate one-way platforms, but reduced them to thin 8 px catwalk surfaces so Rin no longer appears to stand inside a thick object.
- Added temporary labels for `SOLID` and `ONE-WAY` test geometry.
- Preserved the accepted keyboard and gamepad movement paths without changing input code.
- Preserved crouch, low cover, Relay-9 and controller sensitivity settings.
- Kept Web3 and Unichain disabled.

## 0.2.6-m2-keyboard-platform-fix — 2026-07-11

- Added event-latched physical keyboard state for A/D, arrows, crouch and Space so a held movement direction is not lost when jump is pressed.
- Added a 0.10-second direction grace during keyboard jump start to mask brief rollover dropouts without changing normal movement release.
- Kept the existing gamepad movement and jump path unchanged.
- Added live keyboard state and grace values to the movement debug panel.
- Converted raised test-room platforms to one-way collisions so their sides do not behave like walls during a running jump.
- Kept the floor, room walls and low tunnel ceiling fully solid.
- Clarified the low-cover object as foreground cover: Rin passes behind it, while projectiles are blocked.
- Kept Web3 and Unichain disabled.

## 0.2.5-m2-keyboard-jump-fix — 2026-07-11

- Restored jump detection to the physics loop using `Input.is_action_just_pressed`, matching the M1 implementation that was already verified on Windows.
- Removed the early `_input` jump queue introduced in M2.4.
- Moved the manual full-room reset from Backspace to F9 so ordinary keyboard combinations cannot accidentally trigger it.
- Moved the first platform farther from the spawn point, leaving a clear flat runway before the first jump.
- Kept the recovery counter and raised the out-of-bounds margin for clearer diagnosis.
- Kept controller controls, crouch, aiming and Relay-9 behavior unchanged.
- Kept Web3 and Unichain disabled.

## 0.2.4-m2-input-hotfix — 2026-07-11

- Moved jump capture to the early input stage so Space and gamepad A cannot also activate test-room UI buttons.
- Disabled keyboard/gamepad focus on the test-room Back button.
- Removed duplicate jump capture from the physics loop.
- Added one queued jump press consumed on the next physics tick.
- Allowed Rin to stand and jump when crouch was already released and overhead clearance is available.
- Increased the analog crouch threshold from 55% to 75% to reduce accidental crouch from diagonal input or stick drift.
- Changed automatic out-of-bounds handling from a full room reset to recovery at the last safe floor position.
- Added a recovery counter to the movement debug panel and a warning in the Godot Output panel.
- Reduced debug-HUD rebuilding from every rendered frame to ten updates per second.
- Kept manual full reset on Backspace.
- Kept Web3 and Unichain disabled.

## 0.2.3-m2-crouch — 2026-07-11

- Added hold crouch on S, Down Arrow, left-stick down and D-pad down.
- Added crouch idle and crouch movement states.
- Reduced Rin's collision height from 46 px to 28 px while crouching.
- Added a 90 px/s crouch movement speed.
- Lowered the temporary Rin visual and Relay-9 pivot while crouching.
- Prevented jumping while the crouch input is held.
- Added an overhead clearance cast so Rin cannot stand inside a low ceiling.
- Added a projectile-only LowCover collision layer that does not block player movement.
- Added a low cabinet and a low-ceiling tunnel to the test room.
- Added CROUCH, STAND and COVER values to the movement debug panel.
- Extended Relay-9 projectile collision to include low-cover geometry.
- Kept crouch as hold input for this prototype; toggle crouch remains a later accessibility setting.
- Kept Web3 and Unichain disabled.

## 0.2.2-m2-controls — 2026-07-11

- Added a Controller aim sensitivity slider to Settings.
- Added a 20% to 150% range with a reduced 50% default.
- Saved the value locally in `user://settings.json`.
- Applied sensitivity changes immediately to right-stick angular response.
- Kept mouse aiming, movement and jump input independent from this setting.
- Added the active sensitivity percentage to the weapon debug panel.
- Kept free analog aiming as a prototype implementation without revising the GDD.

## 0.2.0-m2 — 2026-07-11

- Added WeaponDefinition and DamagePacket foundations.
- Added the Relay-9 prototype using GDD 005 values: 18 damage, 4 shots per second, 12-round magazine, 1.10-second reload and infinite reserve.
- Added mouse aiming and right-stick aiming with a 0.24 deadzone.
- Added a separate aim pivot, prototype weapon visual, muzzle flash and crosshair.
- Added fast projectiles using a ray query between physics frames to reduce tunnelling.
- Added 0-degree ground spread and 1.5-degree air spread.
- Added four resettable 72 HP target dummies for four-hit verification.
- Added weapon/ammo/reload debug HUD.
- Moved test-room reset from R to Backspace because R is now reload.
- Marked M1 as owner-verified for keyboard testing.
- Kept all Web3 and Unichain features disabled.

## 0.1.0-m1 — 2026-07-11

- Added the first playable Rin prototype as CharacterBody2D.
- Added GDD 003 movement values through `player_config.tres`.
- Added running, acceleration, braking, direction changes and air control.
- Added variable-height jumping, separate rise/fall gravity, coyote time and jump buffering.
- Added keyboard and gamepad movement controls.
- Added a bounded camera with dead zone and horizontal look-ahead.
- Rebuilt the test room as a larger movement course with live debug values.
- Added `docs/PROGRESS.md` and `docs/DECISIONS.md` for implementation tracking.
- Kept all Web3 and Unichain features disabled.

## 0.0.1-m0 — 2026-07-11

- Created the Godot 4.7 project shell.
- Added boot flow, menu, settings and M1 test room placeholder.
- Added the 14 GDD-defined Autoload services.
- Added save/settings files, Input Map, collision layers and export presets.
- Added repository workflow, issue templates and asset license register.
- Kept all Web3 and Unichain features disabled.
