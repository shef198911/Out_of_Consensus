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

Status: owner-accepted and pushed on 2026-07-12; commit hash not recorded in the supplied archive.

- [x] Restored the fixed normal-jump arc to approximately 80 px.
- [x] Made the second airborne jump use the same fixed arc from the current position.
- [x] Removed the original-takeoff combined-apex calculation that weakened late second presses.
- [x] Kept the one-extra-jump limit and landing/reset rules.
- [x] Kept saves, checkpoints, weapons, horizontal movement and level geometry unchanged.
- [x] Owner confirmed ordinary platforms are reachable with one jump.
- [x] Owner confirmed higher and longer routes are reachable with the second jump.
- [x] Owner confirmed the hotfix works and pushed it.
- [ ] Remaining full M4.1 level regression checks stay open unless separately confirmed.

## M4.2 — LATCH-01 and first locked encounter

Status: owner-tested, accepted and pushed before M4.3.

- [x] Added reusable LATCH-01 scene and controller.
- [x] Set 60 HP, 34 impact threshold, 82 px/s movement, 430 px vision and 105-degree view sector.
- [x] Added 0.55-second burst telegraph, three 10-damage projectiles, 0.13-second shot spacing and 1.55-second cooldown.
- [x] First tutorial instance faces away and cannot alert before Rin lands the first hit.
- [x] Added a two-gate Relay Yard encounter before Echo Node 1.
- [x] Added 100 points on victory with rollback when an unsaved encounter resets.
- [x] Added reset on death, F9 and fall recovery before Echo synchronization.
- [x] Added persistence of encounter completion after Echo Node 1 synchronization.
- [x] Older checkpoint snapshots without the encounter key restore the authored incomplete state.
- [x] Corrected the pre-existing fall recovery path so the 25 HP penalty is preserved.
- [x] Kept melee, weak point, final art/audio and Vektor-12 outside this milestone.
- [x] Owner confirms both gates lock when entering the arena.
- [x] Owner confirms the first LATCH remains facing away and waits for the first player hit.
- [x] Owner confirms four Relay-9 hits disable LATCH-01.
- [x] Owner confirms the full burst telegraph appears and each projectile deals 10 damage when accepted by invulnerability rules.
- [x] Owner confirms world geometry and low cover block enemy projectiles.
- [x] Owner confirms gates open after victory and the score increases by 100.
- [x] Owner confirms fall, F9 and death before Echo Node 1 reset the enemy, gates and unsaved reward.
- [x] Owner confirms Echo Node 1 saves the cleared encounter through F9, death, room re-entry and Continue.
- [x] Owner confirms keyboard, mouse, gamepad, pause and language switching still work.
- [x] Owner confirms no red errors appear.
- [x] Commit and push only after successful verification.

## Next planned block

After M4.2 acceptance, M4.3 adds the mandatory Vektor-12 reward and the two-active-weapon-slot switching flow described for the first level.


## M4.2.1 - Silent Relay completion-menu hotfix

Status: implemented; owner verification required before push.

- [x] Completion input is handled before GUI consumption.
- [x] Mouse, Enter, Space/gamepad A, Esc and gamepad B have a return path.
- [x] Non-interactive overlay controls no longer intercept pointer input intended for the button.
- [x] The result UI processes even if the tree was left paused unexpectedly.
- [x] Main Menu routing is deferred and protected against duplicate requests.
- [x] Tree pause is explicitly cleared before routing.
- [x] LATCH-01 and encounter logic were not changed.
- [ ] Owner confirms the completion button works with the mouse.
- [ ] Owner confirms Enter or gamepad A returns to Main Menu.
- [ ] Owner confirms Esc or gamepad B returns to Main Menu.
- [ ] Owner confirms the returned Main Menu buttons work immediately.
- [ ] Owner confirms Continue loads the completed slot normally.
- [ ] Owner confirms no red errors appear.


## M4.2.1.1 - Gamepad face-button completion hotfix

Status: implemented; owner gamepad verification required before push.

- [x] Added the gameplay `jump` action as a result-screen confirmation input.
- [x] Added compatibility for face-button indices 0-3.
- [x] Kept Start, B/Cancel, keyboard and mouse paths unchanged.
- [x] Kept LATCH-01, encounter persistence, saves and geometry unchanged.
- [ ] Owner confirms the physical A button returns to Main Menu.
- [ ] Owner confirms Start still returns to Main Menu.
- [ ] Owner confirms Main Menu controls work immediately after return.
- [ ] Owner confirms no red errors appear.


## M4.2.1.2 - Completion A input-routing hotfix

Status: owner-tested, accepted and pushed before M4.3.

- [x] Confirmed the physical A button is standardized `JOY_BUTTON_A` because the same button performs gameplay jump.
- [x] Identified PlayerController early `_input` handling as the event-consumption conflict.
- [x] Disabled PlayerController input while the completion overlay is active.
- [x] Added `Input.is_action_just_pressed("jump")` polling as an independent fallback.
- [x] Restored PlayerController input on checkpoint/state restoration.
- [x] Left LATCH-01, doors, score, checkpoint schema and geometry unchanged.
- [x] Owner finishes Silent Relay and confirms physical gamepad A returns to Main Menu.
- [x] Owner confirms Start still returns to Main Menu.
- [x] Owner confirms gameplay jump on A still works after Continue/new level load.
- [x] Owner confirms no red errors appear.

## M4.3 - Vektor-12, two weapon slots and reticle removal

Status: owner-tested, accepted and pushed on 2026-07-13.

- [x] Mandatory Vektor-12 pickup after the first LATCH-01 encounter.
- [x] Echo Node 1 cannot synchronize until Vektor-12 is collected.
- [x] Two active weapon slots with Q/E and LB/RB switching.
- [x] Vektor-12 automatic fire, 30/180 ammunition, reload, spread and firing slowdown.
- [x] Relay-9 remains semiautomatic.
- [x] Active and secondary weapon HUD.
- [x] Per-slot unlock and checkpoint weapon-state persistence.
- [x] Older committed post-encounter checkpoints migrate correctly.
- [x] Visible reticle removed for mouse and gamepad while aim direction remains active.
- [x] M4.3.1 restored the accepted equal-strength double jump and fixed startup parsing.
- [x] M4.3.2 moved the Vektor-12 drop to the actual LATCH death position.
- [x] M4.3.3 fixed encounter and level parser errors.
- [x] M4.3.4 added the LATCH blink, disappearance and delayed ground drop.
- [x] M4.3.5 reduced the blink duration from 2.0 to 1.0 second.
- [x] Owner confirmed the final M4.3.5 build works normally.
- [x] Owner pushed the completed M4.3 stage.

## M4.4 - KITE Scout and Antenna Bridge

Status: implemented; owner runtime verification required before push.

- [x] Added reusable KITE Scout and pulse projectile scenes.
- [x] Set 35 HP, 20 impact threshold, 115 px/s movement and 500 px detection range.
- [x] Added a 0.48-second visible aiming line, 9-damage bolt, 520 px/s projectile speed and 1.30-second cooldown.
- [x] Added medium-distance movement and prevention of direct overhead hovering.
- [x] Added a one-time 100 px retreat when health reaches 50%.
- [x] Added a 0.35-second falling death effect with no damaging explosion.
- [x] Added the first KITE contact to L1-C Antenna Bridge.
- [x] Added 80 score on victory with rollback before checkpoint synchronization.
- [x] Added deterministic reset on death, F9 and fall recovery.
- [x] Echo Node 2 or later checkpoint snapshots preserve the completed KITE state.
- [x] Generalized EncounterController for multiple enemy classes and optional gates.
- [x] Existing Relay Yard LATCH encounter API and Vektor drop position remain supported.
- [x] Added Russian and English M4.4 text.
- [x] Web3 and Unichain remain disabled.
- [ ] Owner confirms KITE activates on Antenna Bridge and does not attack before entering its range.
- [ ] Owner confirms the aiming line remains visible for about 0.48 seconds.
- [ ] Owner confirms each accepted bolt deals 9 HP and is blocked by world geometry.
- [ ] Owner confirms Relay-9 needs two hits and Vektor-12 needs four normal hits to destroy KITE.
- [ ] Owner confirms KITE backs away once at 50% HP and does not hover directly above Rin.
- [ ] Owner confirms the 0.35-second falling death effect and 80-point reward.
- [ ] Owner confirms death, F9 and fall before Echo Node 2 restore KITE and remove the unsaved reward.
- [ ] Owner confirms Echo Node 2, Continue and checkpoint restart keep KITE cleared after saving.
- [ ] Owner confirms the first LATCH, Vektor-12 and completion-screen gamepad A still work.
- [ ] Owner confirms no red errors appear.
