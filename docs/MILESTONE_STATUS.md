# Milestone status

## M0 — Empty Shell

Status: accepted on the owner’s Windows machine.

- [x] Godot 4.7 project opens and runs.
- [x] Main menu, settings and test room work.
- [x] 14/14 Autoload services initialize.
- [x] Web3 is disabled.
- [x] Private GitHub repository published.
- [ ] Windows debug export smoke test.
- [ ] Web debug export smoke test.

## M1 — Movement prototype

Status: accepted on the owner’s Windows machine.

- [x] Rin CharacterBody2D prototype.
- [x] Acceleration, braking and direction change.
- [x] Jump, coyote time, jump buffer and falling.
- [x] Keyboard and physical gamepad traversal.
- [x] Camera dead zone, look-ahead and limits.

## M2 — Relay-9, controls and menu navigation

Status: accepted and pushed to GitHub by the owner on 2026-07-12.

- [x] Relay-9 aim, fire, magazine, reload and projectile collision.
- [x] Mouse and assisted eight-direction gamepad aiming.
- [x] Keyboard and gamepad movement, jump and crouch.
- [x] Solid, one-way and low-cover prototype geometry.
- [x] Gamepad navigation in Main Menu, Settings and new-game shell.
- [x] Gamepad B/Circle return from Settings.
- [x] Immediate locomotion-facing correction.
- [x] No reported red errors in the accepted M2.12.1 build.
- [x] Accepted M2 state committed and pushed by the owner.

## M3.1 — Health, damage and local respawn

Status: accepted and pushed to GitHub by the owner on 2026-07-12.

- [x] Reusable 100 HP HealthComponent.
- [x] Expanded shared DamagePacket.
- [x] Explicit player HurtboxComponent.
- [x] 0.75-second post-hit invulnerability.
- [x] 0.16/0.22/0.28-second hit-stun tiers.
- [x] Damage flash and invulnerability feedback.
- [x] Damage test pad and health HUD.
- [x] Death overlay and manual Jump/A respawn.
- [x] Owner verification in Godot 4.7.
- [x] M3.1 committed and pushed by the owner.

## M3.2 — Echo Node checkpoint and local save

Status: accepted and pushed to GitHub by the owner on 2026-07-12.

- [x] Reusable Echo Node interaction scene.
- [x] Checkpoint position, HP and magazine snapshot.
- [x] Local slot checkpoint commit and load APIs.
- [x] Death reload, F9 restart, section reset, Continue and room re-entry.
- [x] Owner confirmed HP, ammo and checkpoint restoration.
- [x] Owner confirmed F9, room re-entry and Continue.
- [x] M3.2 committed and pushed by the owner.

## M3.2.1 — Save checksum hotfix

Status: accepted and pushed to GitHub by the owner on 2026-07-12.

- [x] Numeric values normalized through JSON before SHA-256 calculation.
- [x] Broken M3.2 checksum files accepted for one-time migration.
- [x] Temporary and final save payloads verified after writing.
- [x] Direct-write fallback after failed atomic rename.
- [x] Owner retest passed without `LOCAL SAVE FAILED`.
- [x] Hotfix included in GitHub commit `2215fd7`.

## M3.3 — Three save slots and pause checkpoint restart

Status: implementation and hotfixes were pushed in commit `c1da2f9`; Slot 1/2 loading, Continue navigation and slot-screen B/Circle are accepted. Final M3.3 acceptance still requires Slot 3/overwrite and pause/restart verification.

- [x] Three independent local campaign slot IDs.
- [x] New Game slot-selection screen.
- [x] Continue slot-selection screen.
- [x] Slot summaries for level, checkpoint and save time.
- [x] Two-press overwrite protection for occupied slots.
- [x] Gamepad and mouse navigation.
- [x] Pause menu stops gameplay.
- [x] Resume, Restart Checkpoint and Exit to Main Menu.
- [x] Restart restores the active checkpoint without adding a death.
- [x] Web3 and Unichain remain disabled.
- [x] Owner confirmed Slot 1 and Slot 2 preserve different checkpoints and load independently.
- [x] Owner confirmed Continue remains selectable after moving up/down in the main menu.
- [ ] Owner verifies Slot 3 and overwrite protection.
- [ ] Owner verifies pause and restart on keyboard and gamepad.
- [x] M3.3 implementation and hotfixes pushed by the owner in commit `c1da2f9`.

## M3.3.1 — Continue focus-chain hotfix

Status: accepted by the owner; Continue no longer gets skipped.

- [x] Root cause identified: the code focus array placed Continue before the visually higher New Game button.
- [x] Main-menu focus order now matches the visible button order.
- [x] Continue remains the default focus when any valid slot exists.
- [x] Existing slot files and pause/gameplay code are unchanged.
- [x] Owner confirmed Continue no longer gets skipped.
- [x] Hotfix included in owner push commit `c1da2f9`.

## M3.3.2 — Save-slot B/Circle back hotfix

Status: accepted and pushed by the owner in commit `c1da2f9`.

### Second M3.3 owner test

- [x] Main-menu Continue focus-chain hotfix works correctly.
- [x] Original defect reproduced: B/Circle failed to return from the Continue slot screen.

### Implemented in 0.3.3.2-m3-save-slots-back-hotfix

- [x] Moved save-slot cancel handling to `_input`.
- [x] Kept `ui_cancel` support for Escape and mapped controllers.
- [x] Added direct gamepad button-index 1 detection for B/Circle.
- [x] Kept mouse Back and slot selection behavior unchanged.
- [x] Kept all save files and checkpoint snapshots unchanged.

### Owner verification completed

- [x] B/Circle tested in the Continue slot screen.
- [x] B/Circle returns directly to the main menu.
- [x] Escape and mouse Back still work.
- [x] Gamepad A still opens valid slots.
- [x] No red errors reported in the accepted hotfix test.

## M3.4 — Deterministic checkpoint state for section objects

Status: accepted and pushed by the owner in commit `d2bf5e5`.

- [x] Reusable registry discovers checkpoint-aware objects by stable ID.
- [x] Checkpoint snapshots store a versioned `section_state` dictionary.
- [x] Two ordinary prototype Shards expose captured/collected state.
- [x] Prototype section latch exposes captured ON/OFF state.
- [x] Section score is captured with Shards and restored with the checkpoint.
- [x] Death, F9 and Pause -> Restart use the same deterministic restore path.
- [x] Existing snapshots without section state fall back to authored defaults.
- [x] Live and saved object states are visible in the test-room HUD.
- [x] Owner confirmed section state, score and Continue restoration work.
- [x] M3.4 pushed in commit `d2bf5e5`.

## M3.5 — Russian and English interface

Status: accepted and pushed by the owner in commit `d2bf5e5`.

- [x] Added Russian and English runtime dictionaries.
- [x] Russian is the default when an existing settings file has no language value.
- [x] Added a saved language selector to Settings.
- [x] Localized menus, save-slot summaries, pause controls and test-room HUD.
- [x] Localized Echo Node, checkpoint Shards and section latch messages.
- [x] Kept save files and checkpoint schema compatible.
- [x] Owner confirmed Russian -> English -> Russian switching.
- [x] Owner confirmed language persistence after restart.
- [x] Owner confirmed menu navigation and B/Circle still work.
- [x] M3.5 pushed in commit `d2bf5e5`.

## M3.5.1 — Native language popup attempt

Status: superseded by M3.5.2 after owner testing.

- [x] Native OptionButton popup failure reproduced.
- [x] Native popup opened after the first hotfix.
- [x] Owner confirmed selection and B/Circle still failed inside the native popup.
- [x] M3.5.1 superseded by the in-scene selector.

## M3.5.2 — Custom in-scene language selector hotfix

Status: accepted and pushed by the owner in commit `d2bf5e5`.

- [x] Replaced OptionButton with an ordinary Settings language button.
- [x] Added an in-scene selector with separate Russian and English buttons.
- [x] Added cyclic keyboard/gamepad focus.
- [x] A/Enter selects the focused language.
- [x] B/Circle or Escape closes the selector before leaving Settings.
- [x] Language persistence and all save/checkpoint formats remain unchanged.
- [x] Owner confirmed both languages, persistence and B/Circle behavior.
- [x] Hotfix pushed in commit `d2bf5e5`.

## M3.6 — 720p widescreen layout

Status: accepted and pushed by the owner in commit `fbd85c8`; merged with remote documentation in `3d015a4`.

- [x] Increased the design viewport from 640x360 to 1280x720.
- [x] Changed the normal desktop window from small windowed mode to maximized mode.
- [x] Kept optional fullscreen through Settings.
- [x] Changed stretch scale mode from integer to fractional.
- [x] Added keep-height aspect expansion for horizontal platformer screens.
- [x] Moved debug panels to screen edges instead of the old 640px boundary.
- [x] Made the death overlay fill the complete viewport and centered its panel.
- [x] Made camera clamping safe when the viewport is wider than a prototype room.
- [x] Owner confirmed the project opens at a readable widescreen size.
- [x] Owner confirmed the interface and gameplay remain functional.
- [x] M3.6 pushed in commit `fbd85c8` and merged in `3d015a4`.

## M3.6.1 — Main Menu left-stick focus hotfix

Status: accepted and pushed by the owner in commit `51cede3`.

- [x] Recorded the owner report: moving upward from Continue could briefly reach New Game and then fall back to Continue.
- [x] Added explicit left-stick vertical handling before native GUI navigation.
- [x] Added one navigation step per stick deflection.
- [x] Added a 100 ms neutral rearm requirement to reject analog snapback.
- [x] Kept D-pad, keyboard arrows, mouse and A/Enter behavior unchanged.
- [x] Prevented deferred default focus from overriding an existing selection.
- [x] Kept save files, checkpoint state and language settings unchanged.
- [x] Owner confirmed repeated Continue -> New Game navigation no longer bounces down.
- [x] Owner confirmed normal downward navigation and full menu cycling still work.
- [x] Owner confirmed the Main Menu remains functional after the hotfix.
- [x] Hotfix pushed in commit `51cede3`.

## M3.7 — Fixed single jump and double jump

Status: accepted as part of the final M3.7.2 balance build and pushed by the owner in commit `f51c498`.

- [x] Holding Jump no longer increases first-jump height.
- [x] A second distinct Jump press is available once while airborne.
- [x] A third airborne press does nothing until landing.
- [x] Double-jump availability resets on landing, death, checkpoint restart and recovery.
- [x] Keyboard and gamepad use the same jump rules.
- [x] Save files and checkpoint schema remain unchanged.
- [x] Owner confirmed the final jump model works.
- [x] M3.7 implementation included in owner push commit `f51c498`.

## M3.7.1 — Single-jump balance and held automatic fire

Status: accepted through M3.7.2 and pushed by the owner in commit `f51c498`.

- [x] Increased actual single-jump height by approximately 25%.
- [x] Nearby low/short platforms are reachable with one jump.
- [x] High/long routes remain intended for the double jump.
- [x] Holding Jump does not extend the first jump.
- [x] Tap Fire produces one shot.
- [x] Holding Fire shoots continuously through the existing 4 shots/second cooldown.
- [x] Keyboard, mouse and gamepad share the held-fire behavior.
- [x] Owner confirmed jump balance and automatic fire work.
- [x] M3.7.1 implementation included in owner push commit `f51c498`.

## M3.7.2 — Stronger double-jump height balance

Status: accepted and pushed by the owner in commit `f51c498`.

- [x] Increased the combined double-jump target apex from 80 px to 100 px.
- [x] Intended combined height is approximately 25% higher than M3.7.1.
- [x] Remaining-distance speed calculation remains active for early/late second presses.
- [x] Single-jump balance and held automatic fire remain unchanged.
- [x] Third airborne Jump press still does nothing.
- [x] Save files and checkpoint schema remain unchanged.
- [x] Owner confirmed the final jump and fire behavior works.
- [x] M3.7.2 pushed in commit `f51c498`.

## M4.1 — Silent Relay greybox foundation

Status: implemented; owner verification pending in Godot 4.7.

- [x] Added a 14,080 px traversable level shell covering six Silent Relay macro sections.
- [x] Added Landing Pad, Relay Yard, Antenna Bridge, Service Trench, Signal Spine and Relay Chamber.
- [x] Added three Echo Nodes tied into the existing local checkpoint/save pipeline.
- [x] Added a checkpoint-aware bridge-power terminal and main-relay terminal.
- [x] Added powered bridge gating and a main-relay-gated final exit.
- [x] Added visible greybox hazards with 25 HP fall recovery instead of instant death.
- [x] Added single-jump and double-jump traversal checks.
- [x] Added 12 prototype checkpoint Shards and score restoration.
- [x] Added bilingual section names, objectives, HUD status and completion screen.
- [x] Routed New Game setup and Continue into Silent Relay.
- [x] Kept final enemies, art, audio, paid assets, Web3 and Unichain out of this blockout.
- [ ] Owner confirms all six sections are traversable from start to exit.
- [ ] Owner confirms bridge terminal enables the bridge and persists through Echo/F9/death/Continue.
- [ ] Owner confirms all three Echo Nodes restore the expected position, HP, ammo, terminal and Shard state.
- [ ] Owner confirms hazards and fall recovery do not create a softlock.
- [ ] Owner confirms keyboard/gamepad movement, double jump, fire, pause and B/Circle remain functional.
- [ ] Owner confirms Russian and English objectives fit the widescreen HUD.
- [ ] Owner confirms the final relay unlocks the exit and completion screen returns to Main Menu.
- [ ] Owner confirms no red errors appear.
- [ ] Commit and push after successful verification.

## M4.1.1 — Silent Relay jump and route hotfix

Status: implemented after owner traversal feedback; verification pending in Godot 4.7.

- [x] Restored the fixed normal-jump arc to approximately 80 px.
- [x] Made the second airborne jump use the same fixed arc from the current position.
- [x] Removed the original-takeoff combined-apex calculation that weakened late second presses.
- [x] Kept the one-extra-jump limit and landing/reset rules.
- [x] Kept saves, checkpoints, weapons, horizontal movement and level geometry unchanged.
- [ ] Owner confirms ordinary platforms are comfortable with one jump.
- [ ] Owner confirms high and long Silent Relay routes are reachable with the second jump.
- [ ] Owner confirms early and late second presses both give a full visible jump.
- [ ] Owner confirms a third airborne press does nothing.
- [ ] Owner completes the remaining M4.1 traversal and regression checklist.
- [ ] Commit and push only after successful M4.1 verification.

## Next planned block

After M4.1 acceptance, M4.2 adds the reusable LATCH-01 greybox enemy, first combat encounter and encounter lock/door flow.
