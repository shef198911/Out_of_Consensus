# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M3.6.1 — Main Menu stick-focus hotfix**.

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
- 1280×720 design resolution with maximized desktop window and widescreen scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M3_6_1_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M3.4, M3.5 and M3.5.2 were accepted and pushed by the owner in commit `d2bf5e5`. M3.6 widescreen behavior was accepted and pushed in `fbd85c8`, followed by merge commit `3d015a4`. The owner then reported Main Menu focus occasionally bouncing from New Game back to Continue during upward left-stick navigation. M3.6.1 adds analog-stick latching and awaits owner retest.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
