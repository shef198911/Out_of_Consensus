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

Status: first owner verification failed at local save validation; M3.2 remains open.

- [x] Reusable Echo Node interaction scene.
- [x] Checkpoint position, HP and magazine snapshot.
- [x] Local slot checkpoint commit and load APIs.
- [x] Death reload, F9 restart, section reset, Continue and room re-entry logic implemented.
- [x] Owner confirmed Echo interaction restores HP and magazine.
- [x] Owner reported `LOCAL SAVE FAILED`; persistent checkpoint features did not work.
- [ ] Full M3.2 acceptance.
- [ ] M3.2 commit and push.

## M3.2.1 — Save checksum hotfix

Status: implementation package prepared; owner retest pending.

- [x] Numeric values are normalized through JSON before SHA-256 calculation.
- [x] Old M3.2 schema-v1 checksum mismatches are accepted for one-time migration.
- [x] Temporary and final save payloads are verified after writing.
- [x] Direct-write fallback added when atomic rename fails.
- [x] Web3 and Unichain remain disabled.
- [ ] Owner verifies Echo Node synchronization without `LOCAL SAVE FAILED`.
- [ ] Owner verifies death respawn, F9, Test Room re-entry and Continue.
- [ ] Hotfix commit and push only after successful verification.

## Next planned block

M3.3 adds the three-slot campaign UI and pause-menu Restart Checkpoint flow from GDD 010-011 after M3.2 is accepted.
