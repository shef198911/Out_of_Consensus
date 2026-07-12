# Changelog

## 0.3.7.2-m3-double-jump-height-balance — 2026-07-12

- Increased the double-jump combined target apex from 80 px to 100 px, a 25% height increase.
- Kept remaining-distance launch-speed calculation so early and late second presses still aim for a consistent apex.
- Kept the 620 px/s safety cap for very late second presses.
- Kept the M3.7.1 stronger single jump and held automatic fire unchanged.
- Kept save files, checkpoint schema and Web3-disabled state unchanged.
- M3.7.1 is superseded before owner acceptance by this balance revision.

## 0.3.7.1-m3-jump-balance-auto-fire — 2026-07-12

- Increased the actual single-jump apex by approximately 25% while keeping hold-to-extend disabled.
- Tuned the short-jump cut velocity from -230 to -310 so nearby low platforms remain reachable with one press.
- Kept the double-jump target at 80 px above the original takeoff point for higher and longer gaps.
- Changed Relay-9 firing input from press-only to held input while preserving the existing 4 shots/second weapon cooldown.
- Single clicks still fire one shot; holding mouse/J/RT/X now continues firing until release, reload or empty magazine.
- Updated Russian and English control hints.
- Kept save files, checkpoint schema and Web3-disabled state unchanged.

## 0.3.7-m3-double-jump — 2026-07-12

- Recorded owner acceptance and push of M3.6.1 in commit `51cede3`.
- Removed hold-to-extend behavior from the first jump.
- Kept the existing short-hop height for every single Jump press.
- Added one double jump on a second distinct airborne Jump press.
- Calculated double-jump launch speed toward an 80 px combined target apex, slightly above the former full jump.
- Reset transient double-jump state on landing, death, recovery and checkpoint reset.
- Unified keyboard and gamepad jump behavior.
- Updated Russian and English control hints.
- Kept save files, checkpoint schema and Web3-disabled state unchanged.

## 0.3.6.1-m3-main-menu-stick-focus-hotfix — 2026-07-12

- Added one-step-per-deflection left-stick navigation in the Main Menu.
- Added a neutral rearm delay so analog snapback cannot immediately reverse focus.
- Kept D-pad, keyboard, mouse and button activation behavior unchanged.
- Prevented the deferred default-focus call from overriding an already selected control.
- Restored the M3.6 milestone section after the documentation merge conflict.
- Recorded owner acceptance and push of the 1280x720 widescreen build.
- Kept saves, checkpoints, localization settings and gameplay systems unchanged.

## 0.3.6-m3-widescreen-layout — 2026-07-12

- Increased the project design viewport from 640x360 to 1280x720.
- Set desktop non-fullscreen mode to maximized while preserving the fullscreen toggle.
- Changed stretch scaling from integer to fractional and added keep-height widescreen expansion.
- Repositioned the temporary Test Room HUD across the wider canvas.
- Anchored movement, weapon and boot debug panels to the right edge.
- Made the death overlay fill the complete viewport and centered its panel.
- Hardened Camera2D clamping for viewports wider than the authored room.
- Updated Russian and English milestone labels to M3.6.
- Kept saves, checkpoint schemas, localization data and Web3-disabled state unchanged.

## 0.3.5.2-m3-custom-language-selector-hotfix — 2026-07-12

- Recorded the second language-selector test: the native popup opened, but gamepad selection and B/Circle did not work inside it.
- Replaced the native OptionButton popup with an in-scene bilingual selector containing ordinary Russian and English buttons.
- Added deterministic gamepad/keyboard focus between both language choices.
- Gamepad A/Enter selects the focused language through normal Button handling.
- B/Circle or Escape closes the selector first; another press returns from Settings to Main Menu.
- Mouse selection, saved language persistence, save slots, checkpoints and gameplay data remain unchanged.
- M3.5 remains open until switching, persistence and navigation are owner-verified.

## 0.3.5.1-m3-language-selector-hotfix — 2026-07-12

- Recorded the failed first M3.5 owner test: the language row displayed Russian, but the selector did not open through gamepad confirmation and the language could not be changed.
- Added explicit OptionButton popup opening for gamepad A / UI accept instead of emitting a plain Button `pressed` signal.
- Added direct left/right language cycling while the language control is focused.
- B/Circle now closes the open language popup first; a second press returns to the main menu.
- Kept mouse selection, saved settings, save slots, checkpoints and gameplay behavior unchanged.
- M3.5 remains open until Russian/English switching and persistence are retested.

## 0.3.5-m3-bilingual-ui — 2026-07-12

- Recorded the owner report that M3.4 checkpoint section-state behavior works; M3.4 push remains pending.
- Added a local LocalizationManager with Russian and English dictionaries.
- Added Russian as the default language for installations whose existing settings file has no language field.
- Added a saved Russian/English selector to Settings.
- Localized Main Menu, Settings, save slots, empty-shell screen, pause menu and boot diagnostics.
- Localized test-room HUD, controls, death/respawn messages, checkpoint feedback and geometry labels.
- Localized Echo Node, section latch and checkpoint Shard prompts/status labels.
- Kept save-slot files, checkpoint schema, gameplay behavior and Web3/Unichain state unchanged.

## 0.3.4-m3-checkpoint-section-state — 2026-07-12

- Recorded M3.3.1 and M3.3.2 as owner-accepted and pushed in commit `c1da2f9`.
- Added a reusable `CheckpointStateRegistry` with stable object IDs and deterministic capture/restore APIs.
- Added two prototype Consensus Shards whose collected state is stored inside the active Echo Node snapshot.
- Added a prototype section latch whose ON/OFF state is stored inside the same checkpoint snapshot.
- Added section score to the snapshot so collecting an ordinary Shard after a checkpoint and then dying cannot duplicate net score.
- Checkpoint death, F9 and Pause -> Restart now restore player state, section score, Shards and latch state together.
- Older M3.2/M3.3 snapshots without `section_state` remain loadable and use authored defaults until the next Echo synchronization.
- Added live-versus-checkpoint state diagnostics to the test-room HUD.
- Kept three local save slots, pause behavior, save checksum protection and all Web3/Unichain systems unchanged.

## 0.3.3.2-m3-save-slots-back-hotfix — 2026-07-12

- Recorded the second M3.3 owner test: Continue focus navigation now works correctly.
- Recorded the remaining slot-screen issue: gamepad B/Circle did not return from Continue slot selection.
- Moved save-slot cancel handling from `_unhandled_input` to early `_input` so focused slot buttons cannot consume it first.
- Added a direct physical gamepad button-index 1 fallback for B/Circle alongside `ui_cancel`.
- Preserved Escape, mouse Back, gamepad A, slot data, checkpoint loading and pause behavior.
- M3.3 remains open until this hotfix and the remaining Slot 3, overwrite and pause checks are accepted.
- Owner confirmed the B/Circle fix and pushed M3.3/M3.3.1/M3.3.2 in commit `c1da2f9`.

## 0.3.3-m3-save-slots-pause — 2026-07-12

- Marked M3.2 and M3.2.1 as owner-accepted and pushed in commit `2215fd7`.
- Added three independent local campaign slots: `slot_1`, `slot_2` and `slot_3`.
- Added a save-slot screen for New Game and Continue with level, checkpoint and save-time summaries.
- Added two-press overwrite protection for occupied slots during New Game selection.
- Main-menu Continue is enabled when any valid local slot file exists and receives default focus after the first save.
- Added a reusable pause menu with Resume, Restart Checkpoint and Exit to Main Menu.
- Restart Checkpoint restores the active snapshot without adding a death.
- Pause stops gameplay physics and resumes through Esc, Start or B/Circle.
- Kept local saves independent from Unichain; Web3 remains disabled.

## 0.3.2.1-m3-save-checksum-hotfix — 2026-07-12

- Recorded the failed first M3.2 owner test: Echo synchronization restored HP and magazine locally, but the slot reported `LOCAL SAVE FAILED` and persistent checkpoint features did not activate.
- Fixed checksum instability caused by Godot JSON loading every numeric value as a float.
- Checksum calculation now normalizes the payload through a JSON round trip before hashing.
- Existing M3.2 schema-v1 files with the old mismatched checksum are accepted once and rewritten with the corrected checksum on the next save.
- Added verification of the temporary and final save files plus a direct-write fallback if atomic rename fails.
- Kept M3.2 open until Echo Node, death respawn, F9, room re-entry and Continue are retested.
- Kept Web3 and Unichain disabled.

## 0.3.2-m3-checkpoint-save — 2026-07-12

- Marked M3.1 health, damage and local respawn as owner-accepted and pushed.
- Added a reusable Echo Node interaction scene with a 56 px interaction zone and local-only synchronization prompt.
- Added a checkpoint snapshot containing checkpoint ID, respawn position, HP, weapon ID and Relay-9 magazine ammo.
- Added local checkpoint commit/load APIs to SaveManager.
- Added SHA-256 checksum validation, temporary-file replacement and `.bak` fallback recovery for local slot data.
- Death and F9 restart now restore the active checkpoint instead of always returning to the room start.
- Checkpoint reload resets projectiles and test targets deterministically.
- Reopening the test room and using Continue loads the last saved checkpoint.
- Echo Node synchronization restores HP and suppresses the overlapping gamepad-Y reload input for that frame.
- Added checkpoint HUD state and non-blocking local save feedback.
- Kept Web3 and Unichain disabled.

## 0.3.1-m3-health-respawn — 2026-07-12

- Marked M2.12.1 and the complete M2 control/combat prototype as owner-accepted and pushed.
- Added a reusable 100 HP `HealthComponent` with healing, death signals and 0.75-second post-hit invulnerability.
- Expanded `DamagePacket` with source ID, faction, knockback, hit position and invulnerability flags while preserving Relay-9 compatibility.
- Added an explicit player `HurtboxComponent` whose collision follows standing and crouching body sizes.
- Added deterministic light/medium/heavy hit-stun durations of 0.16, 0.22 and 0.28 seconds.
- Added damage flash and invulnerability blink feedback without a full-screen white flash.
- Disabled movement control and Relay-9 combat after death, then restored them on respawn.
- Added a 12 HP test damage pad, health HUD, death counter, 1.10-second death delay and manual Jump/A respawn.
- Kept checkpoint snapshots and campaign save integration for M3.2.
- Kept Web3 and Unichain disabled.


## 0.2.12.1-m2-settings-back-hotfix — 2026-07-12

- Moved Settings back/cancel handling from `_unhandled_input` to `_input` so focused sliders and buttons cannot consume it first.
- Added a direct gamepad button-index 1 fallback for controller B/Circle in addition to `ui_cancel`.
- Preserved Escape, mouse Back, menu focus, slider adjustment and gamepad A behavior.
- Left gameplay, aiming, movement, weapons and collision unchanged.
- Kept Web3 and Unichain disabled.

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
