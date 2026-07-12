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

Status: owner reported the M3.4 behavior working in Godot 4.7; commit and push remain pending.

- [x] Reusable registry discovers checkpoint-aware objects by stable ID.
- [x] Checkpoint snapshots store a versioned `section_state` dictionary.
- [x] Two ordinary prototype Shards expose captured/collected state.
- [x] Prototype section latch exposes captured ON/OFF state.
- [x] Section score is captured with Shards and restored with the checkpoint.
- [x] Death, F9 and Pause -> Restart use the same deterministic restore path.
- [x] Existing snapshots without section state fall back to authored defaults.
- [x] Live and saved object states are visible in the test-room HUD.
- [x] Owner verifies Shard A and latch state persist when captured at the Echo Node.
- [x] Owner verifies Shard B and post-checkpoint latch changes revert after F9/death.
- [x] Owner verifies room re-entry and Continue restore the same section snapshot.
- [x] Owner verifies no score duplication after repeated collect -> death -> collect loops.
- [x] Owner verifies existing movement, combat, slots, pause and B/Circle behavior.
- [x] Owner reported M3.4 working.
- [ ] M3.4/M3.5 commit and push after localization verification.


## M3.5 — Russian and English interface

Status: two owner tests exposed native OptionButton popup failures; M3.5.2 custom selector implemented, owner retest pending.

- [x] Added Russian and English runtime dictionaries.
- [x] Russian is the default when an existing settings file has no language value.
- [x] Added a saved language selector to Settings.
- [x] Localized current menus, save-slot summaries and pause controls.
- [x] Localized test-room HUD, control hints and checkpoint messages.
- [x] Localized Echo Node, checkpoint Shards and the section latch.
- [x] Kept save files and checkpoint schema compatible.
- [ ] Owner retests Russian -> English -> Russian after M3.5.2 and confirms immediate menu updates.
- [ ] Owner restarts the game and confirms the selected language persists.
- [ ] Owner verifies menus, slot navigation, B/Circle, pause and gameplay still work.
- [ ] Commit and push after successful verification.

## M3.5.1 — Language selector hotfix

Status: second owner test failed; the native popup opened, but language selection and B/Circle did not work.

- [x] Reproduced the first M3.5 report: the language row stayed on Russian and no selection popup appeared through gamepad A.
- [x] Added explicit OptionButton popup opening for gamepad A and `ui_accept`.
- [x] Added left/right cycling while the language selector is focused.
- [x] B/Circle closes the popup before leaving Settings.
- [x] Mouse behavior and saved settings remain unchanged.
- [x] Owner confirmed the native popup opens.
- [ ] Owner could not select Russian/English inside the native popup.
- [ ] Owner reported B/Circle did not close the native popup or return.
- [ ] M3.5.1 is superseded by M3.5.2.

## M3.5.2 — Custom in-scene language selector hotfix

Status: implemented; owner verification pending in Godot 4.7.

- [x] Replaced OptionButton with an ordinary Settings language button.
- [x] Added an in-scene modal selector with separate Russian and English buttons.
- [x] Added cyclic focus between both language buttons.
- [x] A/Enter selects the focused language.
- [x] B/Circle or Escape closes the selector before leaving Settings.
- [x] Language persistence and all save/checkpoint formats remain unchanged.
- [ ] Owner selects English and confirms immediate interface update.
- [ ] Owner switches back to Russian and confirms immediate interface update.
- [ ] Owner confirms B/Circle closes the selector and then returns from Settings.
- [ ] Owner restarts the game and confirms the chosen language persists.
- [ ] Owner confirms no red errors and existing controls still work.
- [ ] Commit and push after successful verification.

## Next planned block

After M3.5 acceptance, M4 begins the Silent Relay vertical-slice blockout.
