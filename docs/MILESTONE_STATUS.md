# Milestone status

## M0 — Empty Shell

Status: accepted on the owner’s Windows machine.

- [x] Godot 4.7 project opens and runs.
- [x] Main menu, settings and test room work.
- [x] 14/14 Autoload services initialize.
- [x] Web3 is disabled.
- [x] Private GitHub repository published.
- [ ] Windows and Web export smoke tests are still pending.

## M1 — Movement prototype

Status: accepted on the owner’s Windows machine.

- [x] Rin CharacterBody2D prototype.
- [x] Horizontal acceleration, braking and turn acceleration.
- [x] Jump, fall, coyote time, input buffer and short jump.
- [x] Keyboard and physical gamepad controls are functional.
- [x] Camera dead zone, look-ahead and world bounds.
- [x] Movement debug data.

## M2 — Relay-9 weapon prototype

Status: functionally working; final acceptance remains blocked by gamepad M2.9 verification and a later keyboard/mouse comfort pass.

- [x] WeaponDefinition and DamagePacket foundation.
- [x] Mouse and right-stick aiming.
- [x] Relay-9 shooting, magazine and reload.
- [x] Projectile collision and target dummies.
- [x] Weapon HUD and debug data.
- [x] Owner confirmed the M2 feature set works without red errors.
- [ ] Accept only after M2.9 verification and the remaining keyboard/mouse comfort issue is resolved or explicitly deferred by the owner.

## M2.1 — Input and aiming polish

Status: input correction loaded; controller sensitivity remained too high.

- [x] Mouse inner lock radius and viewport-space aim.
- [x] Camera decoupled from weapon-facing changes.
- [x] Event-level jump buffering.
- [x] Meaningful-device switching thresholds.
- [x] Single radial right-stick dead zone and stabilized direction.
- [ ] Verify all checks from `docs/PROGRESS.md` in Godot 4.7.

## M2.2 — Controller aim settings

Status: update package prepared; owner verification pending.

- [x] Added local right-stick sensitivity setting.
- [x] Added 20%–150% slider with a 50% default.
- [x] Setting applies live and does not affect mouse aim.
- [x] Debug HUD reports the selected sensitivity.
- [ ] Verify comfort, persistence and error-free operation in Godot 4.7.

## M2.3 — Crouch and low cover

Status: update package prepared; owner verification pending.

- [x] Added a reduced-height crouch collision and slower crouch movement.
- [x] Added hold crouch for keyboard and gamepad.
- [x] Added stand-clearance blocking beneath low ceilings.
- [x] Added projectile-blocking low-cover geometry that does not block Rin.
- [x] Added cabinet, tunnel and crouch debug data to the test room.
- [ ] Verify all checks from `docs/PROGRESS.md` in Godot 4.7.

## M2.4 hotfix status

- [x] Early jump-input capture implemented.
- [x] Test-room GUI focus conflict removed.
- [x] Accidental analog crouch threshold reduced.
- [x] Last-safe-position recovery and diagnostic counter added.
- [ ] Owner verification on Windows pending.
- [ ] M2 commit and push pending.

## M2.5 keyboard correction status

- [x] Physics-loop jump polling restored.
- [x] Manual reset moved to F9.
- [x] Clear runway added before the first obstacle.
- [ ] Owner keyboard verification on Windows pending.
- [ ] M2 commit and push pending.

## M2.6 keyboard and platform correction status

- [x] Physical keyboard state latch implemented.
- [x] Jump-start direction grace implemented.
- [x] Raised test platforms converted to one-way collisions.
- [x] Low-cover behavior documented as foreground pass-behind cover.
- [ ] Owner keyboard verification on Windows pending.
- [ ] M2 commit and push pending.


## M2.7 platform collision clarity status

- [x] Solid and one-way platform categories separated.
- [x] Thick one-way block visuals removed.
- [x] Keyboard and gamepad input code left unchanged.
- [ ] Owner collision verification on Windows pending.
- [ ] M2 commit and push pending.

## M2.8 gamepad aim snap status

- [x] Immediate horizontal left/right aim snap implemented.
- [x] Neutral stick returns aim to a straight horizontal rest direction.
- [x] Vertical/diagonal response keeps the saved sensitivity setting.
- [x] Keyboard/mouse controls and collision code left unchanged.
- [ ] Owner gamepad verification on Windows pending.
- [ ] M2 commit and push pending.



## M2.9 gamepad diagonal assist status

- [x] Assisted eight-direction right-stick sectors implemented.
- [x] Broad diagonal selection implemented.
- [x] Immediate horizontal flip and neutral horizontal return preserved.
- [x] Keyboard/mouse and collision code left unchanged.
- [x] Owner confirmed gamepad aiming is acceptable on Windows.
- [ ] M2 commit and push pending.

## M2.10 keyboard jump rebuild status

- [x] Keyboard and gamepad jump input paths separated.
- [x] Keyboard full-arc jump implemented without held-state cut-off.
- [x] Space, W and Up keyboard jump keys supported.
- [x] Low air braking added to preserve running-jump momentum.
- [x] Active jump source added to the debug HUD.
- [x] Owner reported keyboard jumping is now behaving normally on Windows.
- [ ] M2 commit and push pending.

## M2.11 gamepad menu navigation status

- [x] Default focus added to all current menu screens.
- [x] Explicit cyclic vertical focus chains added.
- [x] Settings slider adjustment and gamepad B return added.
- [x] Mouse navigation preserved and gameplay input left unchanged.
- [ ] Owner gamepad menu verification on Windows pending.
- [ ] M2 commit and push pending.

## M2.12 menu and facing hotfix status

- [x] Invalid Godot focus properties removed.
- [x] Correct `focus_previous` and `focus_next` properties installed.
- [x] Gamepad A fallback added to all current menus.
- [x] Movement now turns Rin instead of showing backward-walking locomotion.
- [x] Released gamepad aim follows the locomotion direction.
- [ ] Owner verification on Windows pending.
- [ ] M2 commit and push pending.


## M2.12.1 Settings back-button hotfix status

- [x] Owner confirmed all M2.12 checks except Settings B return.
- [x] Previous M2.12 state pushed to GitHub by the owner.
- [x] Settings cancel moved to early input handling.
- [x] Direct controller B/Circle fallback added.
- [ ] Owner retest on Windows pending.
- [ ] Hotfix commit and push pending.
