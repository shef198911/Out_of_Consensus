# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M3.7.2 — stronger double-jump height balance**.

## What already works

- Boot scene, main menu, settings and local save foundation.
- 15 Autoload services, including the local LocalizationManager.
- Rin movement, crouch, camera and keyboard/gamepad traversal prototype.
- Stronger single jump for nearby low platforms, plus one airborne double jump for higher and longer gaps.
- Gamepad navigation in Main Menu and Settings, including B/Circle return.
- Mouse and assisted eight-direction gamepad aiming.
- Relay-9 single-shot and held automatic fire, 12-round magazine and reload.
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
- 1280×720 design resolution with maximized desktop window and widescreen scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M3_7_2_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M3.4, M3.5 and M3.5.2 were accepted and pushed in `d2bf5e5`. M3.6 widescreen was accepted and pushed in `fbd85c8`, then merged in `3d015a4`. M3.6.1 Main Menu focus was accepted and pushed in `51cede3`. M3.7.2 keeps the stronger single jump and held automatic fire from M3.7.1, while raising the double-jump combined target apex from 80 px to 100 px; owner verification is pending.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
