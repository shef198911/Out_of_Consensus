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

Status: owner tests confirm independent Slot 1/2 loading and corrected Continue navigation; slot-screen B/Circle still requires the M3.3.2 retest.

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
- [ ] M3.3 commit and push after successful verification.

## M3.3.1 — Continue focus-chain hotfix

Status: accepted by the owner; Continue no longer gets skipped.

- [x] Root cause identified: the code focus array placed Continue before the visually higher New Game button.
- [x] Main-menu focus order now matches the visible button order.
- [x] Continue remains the default focus when any valid slot exists.
- [x] Existing slot files and pause/gameplay code are unchanged.
- [x] Owner confirmed Continue no longer gets skipped.
- [ ] Hotfix is included in the final M3.3 push after all checks pass.

## Next planned block

M3.4 adds deterministic checkpoint-aware state for section objects before the Silent Relay blockout begins.

## M3.3.2 — Save-slot B/Circle back hotfix

### Second M3.3 owner test

- [x] Main-menu Continue focus-chain hotfix works correctly.
- [ ] In the Continue slot screen, B/Circle failed to return to the main menu.

### Implemented in 0.3.3.2-m3-save-slots-back-hotfix

- [x] Moved save-slot cancel handling to `_input`.
- [x] Kept `ui_cancel` support for Escape and mapped controllers.
- [x] Added direct gamepad button-index 1 detection for B/Circle.
- [x] Kept mouse Back and slot selection behavior unchanged.
- [x] Kept all save files and checkpoint snapshots unchanged.

### Owner verification required

- [ ] Open Continue, focus Slot 1, Slot 2, Slot 3 and Back, and press B/Circle from each position.
- [ ] Every B/Circle press returns directly to the main menu.
- [ ] Escape and mouse Back still work.
- [ ] Gamepad A still opens valid slots.
- [ ] No red errors appear.

