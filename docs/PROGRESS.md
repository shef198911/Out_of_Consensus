# Out of Consensus — development progress

This file is the working checklist. The GDD remains unchanged unless a separate revision is approved.

## M0 — Empty Shell

- [x] Godot 4.7 project opens on Windows.
- [x] Boot flow and main menu work.
- [x] Settings screen opens.
- [x] Local test save works.
- [x] Test room opens.
- [x] 14/14 Autoload services initialize.
- [x] Web3 and Unichain integrations remain disabled.
- [x] Private GitHub repository is published.
- [ ] Windows debug export verification.
- [ ] Web debug export verification.
- [ ] GitHub project board. Deferred; it does not block gameplay work.

## M1 — Basic Rin movement

### Implemented in 0.1.0-m1

- [x] Player CharacterBody2D scene.
- [x] Placeholder Rin visual and 22 × 46 px collision.
- [x] Run speed: 210 px/s.
- [x] Ground acceleration, braking and faster direction change.
- [x] Air control.
- [x] Jump velocity and separate rise/fall gravity.
- [x] Maximum fall speed.
- [x] Coyote time: 0.12 s.
- [x] Jump buffer: 0.12 s.
- [x] Variable-height short jump.
- [x] Keyboard controls: A/D and Space.
- [x] Gamepad controls: left stick/D-pad and A.
- [x] Input-device status display.
- [x] Camera dead zone and horizontal look-ahead.
- [x] Camera world limits.
- [x] Movement debug panel.
- [x] Reset to spawn with R.
- [x] M1 test course with a 110 px prototype gap.

### Owner verification required

- [ ] Project imports without script errors.
- [ ] Full run speed reaches approximately 210 px/s.
- [ ] Releasing movement stops Rin quickly without sliding.
- [ ] Short tap produces a visibly lower jump.
- [ ] Jump shortly after leaving an edge still works.
- [ ] Jump shortly before landing triggers on contact.
- [ ] Camera follows without sharp jumps.
- [ ] A connected gamepad controls movement and jumping.

M1 is accepted only after the owner verifies these checks in Godot 4.7.

## Next planned block

M2 will begin only after M1 verification. Its exact scope will be selected from the production plan rather than improvised.
