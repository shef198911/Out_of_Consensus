# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M3.5.2 — custom language selector hotfix**.

## What already works

- Boot scene, main menu, settings and local save foundation.
- 15 Autoload services, including the local LocalizationManager.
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
- Reusable checkpoint-state registry for section objects.
- Ordinary checkpoint Shards and an interactive section latch restore from the Echo snapshot.
- Section score restores with object state, preventing score duplication after death/restart.
- Russian and English interface with Russian as the default for existing installations.
- Language selection is saved locally in Settings.
- 640×360 internal resolution with integer scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M3_5_2_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M3.2 and M3.2.1 were accepted and pushed by the owner on 2026-07-12. M3.3.1 and M3.3.2 were accepted and pushed in commit `c1da2f9`; full M3.3 acceptance still requires Slot 3/overwrite and pause/restart verification. M3.4 was reported working by the owner; its push remains pending. The first M3.5 test found that the language selector did not open. The second test confirmed that the native popup opened but could not be controlled with gamepad selection or B/Circle. M3.5.2 replaces it with an in-scene two-button selector and awaits owner retest in Godot 4.7.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
