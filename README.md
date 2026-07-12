# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M3.3.2 — save-slot B/Circle back hotfix**.

## What already works

- Boot scene, main menu, settings and local save foundation.
- 14 Autoload services.
- Rin movement, crouch, camera and keyboard/gamepad traversal prototype.
- Stable keyboard jump on Space, W or Up and accepted gamepad jump behavior.
- Gamepad navigation in Main Menu and Settings, including B/Circle return.
- Mouse and assisted eight-direction gamepad aiming.
- Relay-9 firing, 12-round magazine and reload.
- Reusable 100 HP HealthComponent, damage, invulnerability, death and respawn.
- Echo Node checkpoint persistence for position, HP and Relay-9 magazine ammo.
- Death, F9, room re-entry and Continue restore the saved checkpoint.
- Corrected JSON checksum path with atomic-write fallback and backup recovery.
- Three independent local campaign slots with slot summaries.
- New Game slot selection with two-press overwrite protection.
- Continue slot selection with gamepad and mouse navigation.
- Pause menu with Resume, Restart Checkpoint and Exit to Main Menu.
- 640×360 internal resolution with integer scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M3_3_2_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M3.2 and M3.2.1 were accepted and pushed by the owner on 2026-07-12. M3.3.1 Continue navigation passed; M3.3.2 requires verification before M3.3 can be closed.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
