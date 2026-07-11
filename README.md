# Out of Consensus

Godot 4.7 project for the 2D action-platformer **Out of Consensus**.

Current milestone: **M2.12 — menu and facing hotfix**.

## What already works

- Boot scene, main menu, settings and local test save.
- 14 Autoload services.
- Rin movement, crouch, camera and keyboard/gamepad traversal prototype.
- Stable full-height keyboard jump on Space, W or Up.
- Main menu, Settings and the new-game shell can be navigated with a gamepad.
- Movement direction turns Rin immediately; normal locomotion no longer uses a backward-walking pose.
- Keyboard direction+jump starts with a minimum horizontal launch speed instead of a stationary hop.
- Gamepad keeps its earlier variable-height jump behavior.
- Reduced air braking so a running jump does not stop abruptly when keyboard direction input drops.
- Solid blocks, one-way platforms and pass-behind low cover are separate object types.
- Mouse and assisted eight-direction gamepad aiming.
- Adjustable right-stick aim sensitivity saved locally.
- Relay-9 firing, 12-round magazine and reload.
- Projectile collision and reusable test targets.
- Movement and weapon debug panels.
- 640×360 internal resolution with integer scaling.
- Windows and Web export presets.
- Local-only mode; Web3 and Unichain are disabled.

## First launch

Read `FIRST_START_RU.md` for the original project setup.
Read `M2_12_INSTALL_RU.md` when applying the latest update archive.

## Verification note

M2 is not accepted until the owner confirms gamepad navigation and the new turn-to-move behavior.

## Repository rule

Do not commit generated builds, `.godot/`, export credentials, private keys or API keys.
