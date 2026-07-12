# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M4.2.1.2 - completion A input-routing hotfix**.

## What already works

- Boot scene, main menu, settings and local save foundation.
- 15 Autoload services, including the local LocalizationManager.
- Rin movement, crouch, camera and keyboard/gamepad traversal prototype.
- Fixed-height normal jump of about 80 px, plus one equally strong airborne jump for higher and longer gaps.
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
- Traversable Silent Relay greybox with six macro sections, three Echo Nodes, terminals, hazards and a local-checkpoint exit flow.
- Reusable LATCH-01 greybox enemy with patrol/awareness states, 60 HP and a telegraphed three-shot burst.
- First Relay Yard encounter with two locking gates, a 100-point reward and checkpoint-aware completion/reset behavior.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M4_2_1_2_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M3.4, M3.5 and M3.5.2 were accepted and pushed in `d2bf5e5`. M3.6 widescreen was accepted and pushed in `fbd85c8`, then merged in `3d015a4`. M3.6.1 Main Menu focus was accepted and pushed in `51cede3`. M3.7, M3.7.1 and M3.7.2 were accepted through the final balance build and pushed in `f51c498`. M4.1.1 jump reach was accepted and pushed by the owner on 2026-07-12; the commit hash is not present in the supplied archive. M4.2 combat was owner-tested successfully. M4.2.1 restored the completion-screen return through Start and mouse. M4.2.1.1 broadened face-button detection, but owner testing confirmed physical gamepad A still failed because PlayerController consumed the event first. M4.2.1.2 disables player input on the result screen and adds action polling; it requires owner verification before push.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
