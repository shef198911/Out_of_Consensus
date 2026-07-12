# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M3.2.1 — local save checksum hotfix, owner retest pending**.

## What already works

- Boot scene, main menu, settings and local save foundation.
- 14 Autoload services.
- Rin movement, crouch, camera and keyboard/gamepad traversal prototype.
- Stable keyboard jump on Space, W or Up and accepted gamepad jump behavior.
- Gamepad navigation in Main Menu and Settings, including B/Circle return.
- Mouse and assisted eight-direction gamepad aiming.
- Relay-9 firing, 12-round magazine and reload.
- Reusable 100 HP HealthComponent, damage, invulnerability, death and respawn.
- Echo Node interaction with F or gamepad Y; HP and magazine restore were confirmed.
- Checkpoint persistence code for position, HP and Relay-9 magazine ammo is implemented.
- M3.2.1 repairs the local JSON checksum path; death, F9, room re-entry and Continue require owner retest.
- Test targets and projectiles are configured to reset when a checkpoint is restored.
- 640×360 internal resolution with integer scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M3_2_1_INSTALL_RU.md` when applying the latest hotfix archive.

## Verification note

M3.1 was accepted and pushed by the owner on 2026-07-12. The first M3.2 test failed at save validation; M3.2.1 fixes the checksum path and requires a full checkpoint retest before M3.2 can be closed.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
