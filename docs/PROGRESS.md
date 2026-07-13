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

### Accepted on the owner's Windows machine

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
- [x] Keyboard movement and jumping.
- [x] Camera dead zone and horizontal look-ahead.
- [x] Camera world limits.
- [x] Movement debug panel.
- [x] M1 test course.
- [x] Owner confirmed the movement prototype runs without red errors.
- [x] Physical gamepad detected and functional during M2 testing.

## M2 — Relay-9 weapon prototype

### Functional verification completed by the owner

- [x] WeaponDefinition Resource architecture.
- [x] DamagePacket shared data object.
- [x] Relay-9 prototype values from GDD 005.
- [x] Mouse aiming.
- [x] Right-stick aiming.
- [x] Separate weapon pivot and crosshair.
- [x] Fire while standing, running and jumping.
- [x] 12-round magazine.
- [x] Semi-automatic 4.0 shots/second limiter.
- [x] Manual reload with R / Y.
- [x] Automatic reload after attempting to fire an empty magazine.
- [x] 1.10-second reload.
- [x] Infinite Relay-9 reserve.
- [x] 1450 px/s projectile with ray query between frames.
- [x] 18 damage and 4 stagger stored in weapon data.
- [x] 0° ground spread and 1.5° air spread.
- [x] Four reusable 72 HP target dummies.
- [x] Weapon HUD and reload progress.
- [x] Project imports without red script errors.
- [x] Shooting, ammunition, reload, targets and reset work on Windows.
- [x] Gamepad aiming is functional.
- [x] Temporary geometry only; no paid or final assets.
- [x] Web3 and Unichain remain disabled.

The full M2.12.1 build was verified by the owner on Windows and pushed to GitHub on 2026-07-12. Historical patch-level verification lists below are retained as implementation history; final M2 acceptance supersedes their old pending labels.

## M2.1 — Input and aiming polish

### Implemented in 0.2.1-m2-input

- [x] Camera look-ahead uses movement direction instead of weapon aim direction.
- [x] Camera follow values made more responsive.
- [x] Camera position is no longer rounded every physics frame.
- [x] Mouse aim is calculated in viewport coordinates and updated every rendered frame.
- [x] 48 px mouse inner lock radius prevents rapid direction flips near Rin.
- [x] Crosshair keeps a minimum 72 px distance from Rin.
- [x] Jump press is also captured directly from the input event.
- [x] Minor gamepad stick drift no longer changes the active input device.
- [x] Right-stick input uses raw directional strengths and one custom radial dead zone.
- [x] Removed the previous effective double-dead-zone behavior.
- [x] Added fast angular stabilization and last-direction hold for the right stick.
- [x] Debug panel shows the active aim source and input strength.

### Owner verification required

- [ ] Main menu shows `M2.1 INPUT POLISH`.
- [ ] No red errors appear in Godot.
- [ ] With the cursor close to Rin, A/D movement remains stable.
- [ ] With the cursor close to Rin, Space consistently starts a jump.
- [ ] Crossing the cursor over Rin no longer throws the camera left/right.
- [ ] Mouse aiming remains direct when the cursor is outside the inner radius.
- [ ] Right-stick aiming starts without an excessive dead zone.
- [ ] Right-stick aiming is comfortable during movement and jumping.
- [ ] Releasing the right stick preserves the last aim direction.
- [ ] Weak stick drift does not steal control from the mouse.

## M2.2 — Controller aim settings

### Implemented in 0.2.2-m2-controls

- [x] Added a `Controller aim` slider to Settings.
- [x] Sensitivity range: 20% to 150% in 5% steps.
- [x] Default sensitivity reduced to 50%.
- [x] The value is saved in `user://settings.json`.
- [x] Changes apply immediately without restarting the game.
- [x] The setting affects only right-stick angular response.
- [x] Mouse aiming and player movement are unaffected.
- [x] Weapon debug panel shows the active sensitivity.

### Owner verification required

- [ ] Main menu shows `M2.2 CONTROLLER SETTINGS`.
- [ ] Settings contains the `Controller aim` slider.
- [ ] Changing the slider is felt immediately in the test room.
- [ ] The chosen value remains after closing and reopening the game.
- [ ] Mouse aiming is unchanged at every slider value.
- [ ] A comfortable controller value can be selected.
- [ ] No red errors appear in Godot.

## M2.3 — Crouch and low cover

### Implemented in 0.2.3-m2-crouch

- [x] Added hold crouch to S and Down Arrow.
- [x] Added hold crouch to left-stick down and D-pad down.
- [x] Added CROUCH_IDLE and CROUCH_MOVE states.
- [x] Added 90 px/s crouch movement.
- [x] Reduced the active player collision from 46 px to 28 px while crouching.
- [x] Kept the player feet aligned when the collision height changes.
- [x] Lowered the temporary Rin visual and weapon pivot while crouching.
- [x] Allowed aiming, firing and reloading while crouching.
- [x] Blocked jump while crouch is held.
- [x] Added a clearance check that prevents standing beneath a low ceiling.
- [x] Added collision layer 13 for low cover.
- [x] Low cover does not block player movement but blocks Relay-9 projectiles.
- [x] Added a low cabinet and crouch-only tunnel to the test room.
- [x] Added crouch, stand-clearance and cover debug values.
- [x] Web3 and Unichain remain disabled.

### Owner verification required

- [ ] Main menu shows `M2.3 CROUCH & LOW COVER`.
- [ ] Holding S or Down Arrow crouches Rin.
- [ ] Holding left-stick down or D-pad down crouches Rin.
- [ ] Crouch movement is slower than normal running.
- [ ] Aiming, firing and reloading work while crouching.
- [ ] Space does not jump while crouch is held.
- [ ] Rin stands after crouch is released in open space.
- [ ] Rin remains crouched when crouch is released beneath the low tunnel.
- [ ] Rin stands after leaving the low tunnel.
- [ ] The cabinet visually covers crouched Rin and the debug value shows `COVER YES`.
- [ ] Relay-9 projectiles are stopped by low-cover geometry.
- [ ] Mouse and right-stick aiming still work as in M2.2.
- [ ] No red errors appear in Godot.


## M2.4 — Jump and unintended reset hotfix

The owner reported frequent stutter and cases where pressing jump during movement appeared to restart the test room. Inspection found a concrete input conflict: jump was captured in the unhandled-input stage while the test-room Back button remained focusable, so Space or gamepad A could also be treated as a GUI button activation.

### Implemented in 0.2.4-m2-input-hotfix

- [x] Jump is captured before GUI controls process Space/A.
- [x] Test-room Back button cannot receive keyboard/gamepad focus.
- [x] Removed duplicate jump capture paths.
- [x] Added a single queued jump press for the next physics tick.
- [x] Increased analog crouch threshold to 75%.
- [x] Released crouch can transition directly into a jump when standing clearance is available.
- [x] Out-of-bounds recovery uses the last safe floor position instead of the level spawn.
- [x] Added a recovery counter and Output warning for diagnosis.
- [x] Debug HUD refresh reduced to 10 Hz.

### Owner verification required

- [ ] Main menu shows `M2.4 JUMP & RESET HOTFIX`.
- [ ] Repeated A/D + Space never returns to the menu or spawn.
- [ ] Repeated left-stick movement + A never returns to the menu or spawn.
- [ ] `REC` remains 0 during normal movement and jumping.
- [ ] No `Test-room recovery` warning appears in Godot Output during normal play.
- [ ] Crouch, low tunnel, aiming, shooting and reload still work.
- [ ] No red errors appear in Godot.

## Next planned block after M2 acceptance

## M2.5 — Keyboard jump correction

The controller path worked correctly, while keyboard movement plus Space still caused a stop or apparent return. Code and room inspection found two avoidable differences from the accepted M1 prototype: jump had been moved out of the physics loop, and the first solid platform started only 110 px from spawn with a 38 px underside gap, smaller than Rin's 46 px standing collision.

### Implemented in 0.2.5-m2-keyboard-jump-fix

- [x] Restored physics-loop jump polling used by accepted M1.
- [x] Removed the M2.4 early-input jump queue.
- [x] Moved manual room reset from Backspace to F9.
- [x] Added a longer flat runway before the first platform.
- [x] Preserved gamepad input behavior.
- [x] Preserved crouch, aim, fire and reload behavior.

### Owner verification required

- [ ] Main menu shows `M2.5 KEYBOARD JUMP FIX`.
- [ ] Repeated A + Space works without a return or backward snap.
- [ ] Repeated D + Space works without a return or backward snap.
- [ ] Standing Space jumps remain reliable.
- [ ] `REC` remains 0 during normal testing.
- [ ] F9 performs the only intentional full-room reset.
- [ ] Controller controls remain correct.
- [ ] No red errors appear in Godot.

## Next planned block after M2 acceptance

M3 follows GDD 015 Phase 1: HealthComponent, incoming damage, invulnerability, death and checkpoint respawn. M2 through M2.7 are committed together only after owner verification.

## M2.6 — Keyboard input latch and platform-side correction

The owner confirmed that unintended resets were fixed, but keyboard A/D + Space could still lose horizontal momentum and produce a vertical jump. The controller path remained correct. The test room also used solid elevated platforms whose sides could stop a full-speed keyboard run before the character cleared the ledge.

### Implemented in 0.2.6-m2-keyboard-platform-fix

- [x] Added event-latched physical keyboard state for A, D, arrows, S, Down and Space.
- [x] Kept gamepad movement and jump behavior unchanged.
- [x] Added a 0.10-second keyboard direction grace only during jump start.
- [x] Added keyboard-state values to the movement debug panel.
- [x] Converted elevated test-room platforms to one-way platforms.
- [x] Kept floor, walls and the low tunnel ceiling fully solid.
- [x] Clarified the low-cover prototype as a foreground object that Rin passes behind while bullets are blocked.
- [x] Kept Web3 and Unichain disabled.

### Owner verification required

- [ ] Main menu shows `M2.6 KEYBOARD INPUT FIX`.
- [ ] Holding A and pressing Space preserves leftward momentum.
- [ ] Holding D and pressing Space preserves rightward momentum.
- [ ] Rapid A/D + Space tests do not produce a vertical jump unless no direction is held.
- [ ] The debug `KEY` row keeps the held direction at 1 while Space is pressed.
- [ ] Elevated platforms no longer stop Rin at their side during a running jump.
- [ ] Rin can jump through elevated platforms from below and land on top.
- [ ] Low cover remains pass-through for Rin and blocks Relay-9 projectiles.
- [ ] Controller controls remain unchanged.
- [ ] No red errors appear in Godot.


## M2.7 — Solid and one-way platform separation

The owner correctly reported that the raised objects near the beginning could be crossed and entered. This was caused by M2.6 converting every raised platform to one-way collision while keeping a thick block visual. The collision behaved as configured, but the visual and object category were wrong.

### Implemented in 0.2.7-m2-platform-types

- [x] Restored solid test steps and blocks with full collision from every side.
- [x] Kept selected jump-through platforms as an intentional separate type.
- [x] Reduced one-way platform collision and visuals to an 8 px surface.
- [x] Added temporary labels identifying solid and one-way geometry.
- [x] Left keyboard and gamepad input code unchanged.
- [x] Left low cover behavior unchanged.

### Owner verification required

- [ ] Main menu shows `M2.7 PLATFORM TYPES FIX`.
- [ ] Rin cannot walk through the purple `SOLID STEP`.
- [ ] Rin cannot jump through the purple `SOLID BLOCK`.
- [ ] Rin can jump through the thin blue `ONE-WAY PLATFORM` from below and land on top.
- [ ] Rin never appears to stand inside a thick platform.
- [ ] A/D + Space remains reliable.
- [ ] Controller movement remains unchanged.
- [ ] Low cover still allows pass-behind movement and blocks projectiles.
- [ ] No red errors appear in Godot.

## M2.8 — Gamepad horizontal aim snap

The owner accepted the M2.7 collision behavior and requested one final gamepad correction: pushing the right stick to the opposite horizontal side must flip aim immediately instead of rotating through the lower arc. Releasing the stick must return the weapon to a straight horizontal direction.

### Implemented in 0.2.8-m2-gamepad-aim-snap

- [x] Horizontal right-stick input snaps immediately to left or right.
- [x] Removed 180-degree `lerp_angle` side switching.
- [x] Vertical/diagonal aim activates only when vertical input is dominant.
- [x] Releasing the right stick returns aim to the last horizontal rest direction.
- [x] Existing sensitivity remains active for vertical/diagonal response.
- [x] Keyboard/mouse input and platform collision remain unchanged.
- [ ] Keyboard/mouse comfort remains an open polish task; the owner reports that it is still difficult to control.

### Owner verification required

- [ ] Main menu shows `M2.8 GAMEPAD AIM SNAP`.
- [ ] Right-stick left from a right-facing aim flips immediately to the left.
- [ ] Right-stick right from a left-facing aim flips immediately to the right.
- [ ] Side switching never rotates the crosshair along the bottom or top.
- [ ] Holding down deliberately aims downward.
- [ ] Releasing the right stick returns aim straight horizontally.
- [ ] Selected controller sensitivity still affects vertical/diagonal aiming.
- [ ] Keyboard/mouse controls remain unchanged.
- [ ] No red errors appear in Godot.

## Next planned block after M2 acceptance

M3 follows GDD 015 Phase 1: HealthComponent, incoming damage, invulnerability, death and checkpoint respawn. M2 through M2.10 are committed together only after owner verification.



## M2.9 — Gamepad diagonal aim assist

The owner confirmed M2.8 horizontal side switching, but reported that aiming diagonally up or down remained too difficult. The previous logic admitted diagonal aiming only when the vertical axis dominated, leaving a narrow and unintuitive diagonal zone.

### Implemented in 0.2.9-m2-gamepad-diagonal-assist

- [x] Added assisted eight-direction right-stick sectors.
- [x] Added broad up-left, up-right, down-left and down-right selection.
- [x] Kept immediate horizontal left/right switching.
- [x] Added direct straight up/down selection for clearly vertical input.
- [x] Kept horizontal neutral return after releasing the stick.
- [x] Kept the saved sensitivity setting active as the diagonal-entry threshold.
- [x] Left keyboard/mouse input and traversal collision unchanged.

### Owner verification required

- [ ] Main menu shows `M2.9 GAMEPAD DIAGONAL ASSIST`.
- [ ] Up-left and up-right are easy to select.
- [ ] Down-left and down-right are easy to select.
- [ ] Pure left/right still flips immediately.
- [ ] Pure up/down remains selectable.
- [ ] Releasing the stick returns aim straight horizontally.
- [ ] The sensitivity slider changes how easily a diagonal is entered.
- [ ] No red errors appear in Godot.

## M2.10 — Keyboard jump rebuild

The owner confirmed the gamepad aim behavior but reported that keyboard running jumps remained unreliable: horizontal motion could stop in the air and one press could feel like two stationary jumps. The earlier keyboard path mixed an event latch with shared action polling and also applied strong air deceleration whenever direction input disappeared.

### Implemented in 0.2.10-m2-keyboard-jump-rebuild

- [x] Separated keyboard and gamepad jump press queues.
- [x] Removed shared-action polling from keyboard jump creation.
- [x] Added edge protection so a held keyboard jump key cannot queue repeatedly.
- [x] Added W and Up as alternate jump keys.
- [x] Added a 150 px/s minimum horizontal launch speed for keyboard direction+jump chords.
- [x] Made keyboard jump a stable full arc without mid-air release cutting.
- [x] Preserved the existing gamepad short-hop behavior.
- [x] Added dedicated low air braking so running momentum is retained if a keyboard direction briefly disappears.
- [x] Added `JUMP KEYBOARD/GAMEPAD/NONE` to the debug panel.
- [x] Left aiming, platforms, crouch, cover and Relay-9 unchanged.

### Owner verification required

- [ ] Main menu shows `M2.10 KEYBOARD JUMP REBUILD`.
- [ ] Hold D and press Space 30 times; every press produces one forward jump.
- [ ] Hold A and press Space 30 times; every press produces one backward jump.
- [ ] Rin never freezes horizontally in mid-air during those tests.
- [ ] One press never creates two jumps.
- [ ] Space, W and Up each work as a keyboard jump key.
- [ ] Gamepad movement, jump and aim remain unchanged.
- [ ] `JUMP KEYBOARD` appears during a keyboard jump and `JUMP GAMEPAD` during a gamepad jump.
- [ ] No red errors appear in Godot.

## M2.11 — Gamepad menu navigation

### Implemented in 0.2.11-m2-gamepad-menu-navigation

- [x] Main menu receives default focus when opened.
- [x] Main menu has an explicit cyclic up/down focus chain.
- [x] Disabled Continue is skipped when no local slot exists.
- [x] Settings receives default focus on Master volume.
- [x] D-pad/left-stick up and down move between Settings controls.
- [x] D-pad/left-stick left and right adjust the focused slider.
- [x] Gamepad A activates buttons and the Fullscreen checkbox.
- [x] Gamepad B returns from Settings.
- [x] The local new-game shell supports gamepad navigation and B to return.
- [x] Mouse navigation remains available.
- [x] Gameplay input and test-room physics are unchanged.

### Owner verification required

- [ ] Main menu shows `M2.11 GAMEPAD MENU NAVIGATION`.
- [ ] D-pad or left stick moves through New Game, Continue when available, Open Test Room, Settings and Quit.
- [ ] Gamepad A opens the focused item.
- [ ] Settings can be fully navigated without the mouse.
- [ ] Left/right changes Master volume and Controller aim.
- [ ] A toggles Fullscreen where available.
- [ ] B returns from Settings to the main menu.
- [ ] New Game opens the local shell, its two buttons are selectable, and B returns to the main menu.
- [ ] Mouse selection still works.
- [ ] No red errors appear in Godot.

## M2.12 — Menu and facing hotfix

The owner found a runtime error in M2.11: `focus_neighbor_previous` is not a valid Godot 4.7 Control property. The same patch also implements the requested locomotion rule that Rin turns with movement instead of using a backward-walking pose.

### Implemented in 0.2.12-m2-menu-turn-hotfix

- [x] Replaced invalid focus properties with `focus_previous` and `focus_next`.
- [x] Applied the correction to Main Menu, Settings and the local new-game shell.
- [x] Added a non-duplicating fallback for gamepad A when the focused GUI control does not consume it.
- [x] Preserved cyclic up/down focus and mouse input.
- [x] Movement input now has priority over aim for body facing while moving.
- [x] Pressing the opposite direction turns Rin immediately instead of backpedaling.
- [x] Released gamepad aim follows locomotion direction; active aim remains independent.

### Owner verification required

- [x] Main menu showed `M2.12 MENU & TURN HOTFIX` during verification.
- [x] No red `focus_neighbor_previous` error appeared.
- [x] D-pad and left stick move through menu items.
- [x] Gamepad A opens New Game, Open Test Room and Settings.
- [x] Settings sliders change with left/right; B return was completed in M2.12.1.
- [x] Pressing the opposite movement direction immediately turns Rin.
- [x] Rin does not use a backward-walking pose during normal movement.
- [x] Released gamepad aim faces the movement direction.
- [x] Mouse controls and active right-stick aim still work.
- [x] No red errors appeared in the accepted M2.12/M2.12.1 build.

## M2.12.1 — Settings back-button hotfix

Owner verification of M2.12 passed for menu navigation, gamepad A, settings sliders, facing, released-stick aim, mouse controls and absence of the previous focus-property error. The only failed check was gamepad B returning from Settings.

### Implemented in 0.2.12.1-m2-settings-back-hotfix

- [x] Moved Settings cancel handling to `_input` so focused controls cannot consume it first.
- [x] Kept `ui_cancel` support for Escape and mapped controllers.
- [x] Added a direct physical B/Circle fallback using joypad button index 1.
- [x] Left all gameplay systems unchanged.
- [x] Previous M2.12 version was pushed to GitHub by the owner.

### Owner verification required

- [x] B/Circle returns from Settings while each setting control is focused.
- [x] Escape and mouse Back still return normally.
- [x] D-pad, left stick, A and slider adjustment still work.
- [x] No red errors appeared in the accepted M2.12/M2.12.1 build.
- [x] Hotfix committed and pushed by the owner.

## M3.1 — Health, incoming damage and local respawn

Status: accepted and pushed to GitHub by the owner on 2026-07-12.

### Implemented in 0.3.1-m3-health-respawn

- [x] Added a reusable HealthComponent with 100 starting HP.
- [x] Added healing and full-restore APIs without passive regeneration.
- [x] Expanded DamagePacket while preserving Relay-9 and target dummy behavior.
- [x] Added a player HurtboxComponent that follows standing and crouching collision sizes.
- [x] Added 0.75-second invulnerability after accepted damage.
- [x] Added deterministic 0.16/0.22/0.28-second hit-stun tiers.
- [x] Added knockback support, damage flash and invulnerability blinking.
- [x] Disabled movement and Relay-9 combat after death.
- [x] Added a 12 HP test damage pad and health HUD.
- [x] Added a death overlay and delayed manual respawn confirmation.
- [x] Owner confirmed the damage pad, knockback, HP, death and respawn behavior.
- [x] M3.1 committed and pushed by the owner.

### Owner verification

- [x] Main menu and test room showed `M3.1 HEALTH & RESPAWN`.
- [x] No red script or scene errors were reported.
- [x] Damage, invulnerability, knockback, HUD and death worked.
- [x] Respawn restored HP, Relay-9, targets and the start position.
- [x] Existing movement, combat, menus and Settings B return remained functional.

## M3.2 — Echo Node checkpoint and local save

### Accepted result

- [x] Echo Node restores HP and saves the Relay-9 magazine snapshot.
- [x] Death respawns Rin at the selected Echo Node.
- [x] F9 restores the active checkpoint.
- [x] Returning to the room and Main-menu Continue load the saved checkpoint.
- [x] Projectiles and resettable test targets restore deterministically.
- [x] Owner verified the corrected M3.2.1 save path.
- [x] M3.2 and M3.2.1 were pushed in commit `2215fd7`.

## M3.3 — Three save slots and pause checkpoint restart

### Implemented in 0.3.3-m3-save-slots-pause

- [x] Added fixed local slots `slot_1`, `slot_2` and `slot_3`.
- [x] Added SaveManager slot enumeration, any-slot detection and slot summaries.
- [x] Added New Game slot selection.
- [x] Occupied New Game slots require a second press within four seconds before overwrite.
- [x] Added Continue slot selection; empty or invalid slots cannot be opened.
- [x] Slot cards display level, checkpoint and last save timestamp.
- [x] Main-menu Continue activates when at least one slot exists.
- [x] Main-menu default focus moves to Continue after a save exists.
- [x] Added cyclic D-pad/left-stick focus and gamepad A activation.
- [x] Added reusable pause overlay.
- [x] Esc, Start or B/Circle opens or closes pause.
- [x] Pause stops the gameplay tree.
- [x] Restart Checkpoint restores the snapshot without incrementing death count.
- [x] Exit to Main Menu always unpauses the tree before routing.
- [x] Web3 and Unichain remain disabled.

### Owner verification required

- [ ] Main menu and Test Room show `M3.3 SAVE SLOTS & PAUSE`.
- [ ] No red script or scene errors appear.
- [ ] New Game opens the three-slot screen.
- [ ] Create Slot 1, synchronize the far Echo Node and return to the menu.
- [ ] Create Slot 2 and leave it at the start checkpoint.
- [ ] Continue shows different checkpoint summaries for Slot 1 and Slot 2.
- [ ] Loading Slot 1 returns to the far Echo Node.
- [ ] Loading Slot 2 returns to the room start.
- [ ] Creating or using Slot 3 does not change Slots 1 or 2.
- [ ] First press on an occupied New Game slot only arms overwrite.
- [ ] Second press within four seconds overwrites only that slot.
- [ ] Esc or Start opens pause and freezes Rin, projectiles and timers.
- [ ] Resume returns to the same position and state.
- [ ] Restart Checkpoint restores saved HP, ammo and position without adding a death.
- [ ] Exit to Main Menu does not leave the game globally paused.
- [ ] D-pad/left stick and A navigate slot and pause menus.
- [x] B/Circle returns from the slot screen; pause close remains part of the final pause verification.
- [ ] Existing movement, aim, fire, reload, Echo Node and Settings B remain working.
- [x] M3.3 implementation and hotfixes pushed by the owner in commit `c1da2f9`; final acceptance remains pending the unchecked functional tests above.

## M3.3.1 — Continue focus-chain hotfix

### First M3.3 owner test

- [x] Slot 1 saved at the Echo Node and loaded at the correct position.
- [x] Slot 2 was created independently.
- [x] Returning through Continue and selecting Slot 1 restored its own checkpoint.
- [x] Original failure reproduced: after moving focus up/down, the selection skipped over Continue.

### Implemented in 0.3.3.1-m3-main-menu-focus-hotfix

- [x] Reordered the explicit focus array to match the VBox: New Game, Continue, Open Test Room, Settings, Quit.
- [x] Continue is omitted only when disabled because no valid slot exists.
- [x] Continue still receives default focus when at least one slot exists.
- [x] Save data, slot selection, pause and gameplay logic were not changed.

### Owner verification required

- [x] Entered the main menu with occupied slots.
- [x] Continue starts focused when a valid slot exists.
- [x] Focus stops on Continue between Open Test Room and New Game.
- [x] Continue no longer gets skipped during cyclic navigation.
- [x] A/Enter opens Continue and Slot 1/2 load independently.
- [x] No red errors were reported after the accepted Continue focus retest.

## M3.3.2 — Save-slot back-button hotfix

Status: accepted and pushed by the owner in commit `c1da2f9`.

- [x] M3.3.1 Continue focus navigation accepted by the owner.
- [x] Reproduced the remaining issue: B/Circle did not leave the Continue slot screen.
- [x] Save-slot cancel moved to early `_input` handling.
- [x] Direct B/Circle button-index 1 fallback added.
- [x] Slot files and checkpoint data left untouched.
- [x] Owner verified B/Circle return from the Continue slot screen.
- [x] M3.3.2 hotfix accepted; full M3.3 remains open only for Slot 3, overwrite and pause/restart checks.


## M3.4 — Checkpoint-aware section state

### Implemented in 0.3.4-m3-checkpoint-section-state

- [x] Added `CheckpointStateRegistry` with stable IDs, duplicate-ID protection and deterministic capture/restore.
- [x] Added `section_state_version` and `section_state` to the existing checkpoint snapshot.
- [x] Added two ordinary checkpoint Shards worth 10 local test-score points each.
- [x] Added an interactive section latch with checkpoint-aware ON/OFF state.
- [x] Added a section score snapshot so ordinary Shards can return after death without increasing net score.
- [x] Added authored-default fallback for M3.2/M3.3 saves that do not contain section-state data.
- [x] Added live-versus-checkpoint HUD diagnostics for score, Shards and latch state.
- [x] Kept unique permanent collectibles outside this temporary section-state system.
- [x] Kept Web3 and Unichain disabled.

### Owner verification required

- [x] Main menu and Test Room show `M3.4 CHECKPOINT SECTION STATE`.
- [x] No red script or scene errors appear.
- [x] Load an existing slot or create a new slot.
- [x] Collect Shard A before the Echo Node and turn the section latch ON.
- [x] Synchronize the Echo Node; checkpoint HUD must show score 010, Shards 1/2 and latch ON.
- [x] Collect Shard B after the Echo Node and turn the latch OFF.
- [x] Press F9: Shard A stays collected, Shard B returns, latch returns ON and score returns to 010.
- [x] Repeat the same restore through death and Pause -> Restart Checkpoint.
- [x] Return to the main menu, Continue the same slot and confirm the same section snapshot loads.
- [x] Collect Shard B, die, recollect it and confirm live score never grows beyond the current checkpoint plus one Shard.
- [x] Verify movement, aiming, fire, reload, Echo interaction, slots, pause and B/Circle still work.
- [ ] Verify Slot 3/overwrite and pause/restart checks that remain open from full M3.3 acceptance.
- [x] Owner reported M3.4 working.
- [ ] Commit and push together with M3.5 after localization verification.

## Next planned block after M3.4 acceptance

M4 begins the Silent Relay vertical-slice blockout using the accepted movement, combat, checkpoint and section-state foundations.


## M3.5 — Russian and English interface

### Implemented in 0.3.5-m3-bilingual-ui

- [x] Added `LocalizationManager` as the fifteenth Autoload service.
- [x] Added Russian/English dictionaries without paid APIs or external services.
- [x] Added a saved language field to `user://settings.json`.
- [x] Existing installations default to Russian when that field is missing.
- [x] Added a Language OptionButton to Settings and kept gamepad focus navigation.
- [x] Localized Main Menu, save slots, empty shell, Settings and Pause.
- [x] Localized test-room HUD, checkpoint messages, object prompts and debug labels.
- [x] Kept M3.4 checkpoint data and all existing slot files compatible.

### Owner verification required

- [ ] Start the game with the old settings file and confirm the interface opens in Russian.
- [ ] Open Settings and switch to English; the Settings labels update immediately.
- [ ] Return to Main Menu and verify English text in menus, slots, pause and Test Room.
- [ ] Switch back to Russian and restart the project; Russian must remain selected.
- [ ] Verify D-pad/left-stick navigation, A, B/Circle, mouse and keyboard still work.
- [ ] Verify Echo, F9, death respawn, Pause -> Restart and section-state restoration.
- [ ] Confirm no red errors appear.
- [ ] Commit and push only after the checklist passes.

## M3.5.1 — Language selector hotfix

### First owner test

- [x] Russian text loaded by default.
- [ ] Language selector popup did not open through the tested confirmation path.
- [ ] Language remained Russian, so English switching and persistence could not be verified.

### Implemented

- [x] Special-case focused `OptionButton` controls instead of treating them as ordinary buttons.
- [x] Gamepad A and `ui_accept` call `show_popup()` directly.
- [x] Left/right cycles Russian and English while the selector is focused.
- [x] B/Circle closes an open popup before navigating back.
- [x] Mouse behavior and local settings persistence remain intact.

### Owner verification required

- [x] Focus Language and press A/Enter; the Russian/English native list opens.
- [ ] Selecting Russian/English inside the native list did not work in the second owner test.
- [ ] B/Circle did not close the native list or return from Settings in the second owner test.
- [ ] M3.5.1 is superseded by M3.5.2.

## M3.5.2 — Custom in-scene language selector hotfix

### Second owner test

- [x] M3.5.1 opened the native Russian/English popup.
- [ ] Native popup selection did not respond.
- [ ] Native popup B/Circle handling did not respond.

### Implemented

- [x] Replaced the OptionButton node with an ordinary Button trigger.
- [x] Added a full-screen in-scene selector overlay.
- [x] Added separate Russian and English buttons with cyclic focus.
- [x] Added gamepad A/Enter selection through ordinary Button activation.
- [x] Added early B/Circle/Escape handling inside the same Settings scene.
- [x] First B/Circle closes the selector; another B/Circle returns to Main Menu.
- [x] Kept settings persistence, save files and checkpoint data unchanged.

### Owner verification required

- [ ] Open Settings and open the Language selector.
- [ ] Move between Russian and English with D-pad/left stick or keyboard arrows.
- [ ] Select English with A/Enter and verify Settings changes immediately.
- [ ] Open the selector again and select Russian.
- [ ] Open the selector and press B/Circle; it closes without leaving Settings.
- [ ] Press B/Circle again; Settings returns to Main Menu.
- [ ] Select English, restart the project and confirm English persists.
- [ ] Confirm mouse selection and Escape still work.
- [ ] Confirm no red errors appear.

## M3.4 and M3.5 acceptance

- [x] Owner confirmed deterministic section-state restoration works.
- [x] Owner confirmed Russian and English switching works.
- [x] Owner confirmed the custom selector and B/Circle work.
- [x] M3.4, M3.5 and M3.5.2 pushed in commit `d2bf5e5`.

## M3.6 — 720p widescreen layout

### Implemented in 0.3.6-m3-widescreen-layout

- [x] Replaced the 640x360 design canvas with 1280x720.
- [x] Desktop non-fullscreen mode now opens maximized instead of returning to a small window.
- [x] Kept the Settings fullscreen toggle.
- [x] Added keep-height aspect handling and fractional stretch scaling.
- [x] Spread the test HUD across the wider canvas and anchored debug panels to the right edge.
- [x] Rebuilt the death overlay as a full-viewport responsive control.
- [x] Hardened camera clamping for wide viewports.
- [x] Kept saves, localization, checkpoint state and Web3 settings unchanged.

### Owner verification required

- [ ] Main menu shows `M3.6 ШИРОКОФОРМАТНЫЙ ЭКРАН` or `M3.6 WIDESCREEN LAYOUT`.
- [ ] The desktop project opens maximized.
- [ ] Main Menu, Settings and save-slot screens are centered and readable.
- [ ] Russian text is not clipped.
- [ ] Test-room HUD no longer occupies nearly the entire gameplay view.
- [ ] Right-side debug panels remain visible.
- [ ] Death overlay covers the full window and its panel is centered.
- [ ] Pause, F9, Echo, Continue and gamepad navigation remain functional.
- [ ] No red errors appear.

## M3.6 acceptance

- [x] Owner confirmed the 1280x720 widescreen build works.
- [x] Widescreen implementation pushed in commit `fbd85c8`.
- [x] Remote documentation merged in commit `3d015a4`.
- [x] No conflict markers remain in the repository.

## M3.6.1 — Main Menu stick-focus hotfix

### Owner report

- [x] Main Menu initially focuses Continue when a valid save exists.
- [x] Moving upward could focus New Game and then automatically bounce back to Continue several times.

### Implemented in 0.3.6.1-m3-main-menu-stick-focus-hotfix

- [x] Intercepted only the left stick vertical axis before native GUI navigation.
- [x] Added 0.65 press and 0.30 release thresholds.
- [x] Added one-step-per-deflection latching.
- [x] Added a 100 ms neutral rearm delay to suppress snapback.
- [x] Default focus no longer overrides a focus already established by user input.
- [x] D-pad, keyboard, mouse and save/checkpoint behavior remain unchanged.

### Owner verification completed

- [x] Entered Main Menu with Continue available.
- [x] Moving up once with the left stick stays on New Game.
- [x] Releasing the stick does not move focus by itself.
- [x] Repeated Continue -> New Game navigation without bounce.
- [x] Downward navigation and menu cycling remain normal.
- [x] D-pad and keyboard navigation remain normal.
- [x] A/Enter and B/Circle behavior remain unchanged.
- [x] No red errors were reported.


## M3.6.1 acceptance

- [x] Owner confirmed the Main Menu left-stick focus no longer bounces back to Continue.
- [x] Owner confirmed the hotfix works and pushed commit `51cede3`.

## M3.7–M3.7.2 acceptance

- [x] Owner accepted the final fixed-height single jump and one airborne double jump.
- [x] Owner accepted the approximately 25% stronger ordinary jump for nearby platforms.
- [x] Owner accepted tap fire plus held automatic fire.
- [x] Owner accepted the 100 px combined double-jump target.
- [x] Final M3.7 balance package pushed in commit `f51c498`.

## M4.1 — Silent Relay greybox foundation

### Implemented in 0.4.1-m4-silent-relay-greybox-foundation

- [x] Created `levels/level_01_silent_relay/level_01.tscn` and its level controller.
- [x] Built six color-coded macro sections across a 14,080 px horizontal route.
- [x] Added safe introductory obstacles, powered bridge, platform arcs, cover, hazards, upper bypasses and final chamber.
- [x] Reused Player, Camera, Relay-9, HealthComponent, PauseMenu and deterministic checkpoint-state registry.
- [x] Added three Echo Nodes and persisted terminal/Shard state.
- [x] Added bridge-power and main-relay terminals with visible state feedback.
- [x] Added 25 HP fall recovery and non-instant-death hazard strips.
- [x] Added bilingual HUD, section/objective updates and completion overlay.
- [x] New Game setup and Continue now route into Silent Relay; Main Menu debug Test Room remains available.
- [x] Final enemies, encounters, tileset, animation, VFX, audio and Web3 remain outside this foundation.

### M4.1.1 jump and route hotfix

- [x] Raised the fixed normal-jump arc from approximately 65 px to approximately 80 px.
- [x] Replaced the 100 px combined-apex double jump with a second full fixed jump from the current airborne position.
- [x] First and second presses now use the same -520 px/s launch, -380 px/s fixed cut and 80 ms input lock.
- [x] Kept one airborne extra jump only; a third press remains ignored.
- [x] Kept save/checkpoint formats, combat, horizontal movement and Silent Relay geometry unchanged.

### M4.1 / M4.1.1 verification state

- [x] Owner confirmed the M4.1.1 normal and second jump reach works.
- [x] M4.1.1 was pushed by the owner on 2026-07-12; the commit hash is not available in the supplied archive.
- [ ] Full six-section M4.1 traversal, terminal, Echo, exit and regression checklist remains open unless separately confirmed.

## M4.2 — LATCH-01 and first locked encounter

### Implemented in 0.4.2-m4-latch-encounter

- [x] Created reusable `Latch01` and `LatchProjectile` scenes/controllers.
- [x] Implemented the GDD combat values for HP, movement, vision and the three-shot burst.
- [x] Added a first-hit tutorial mode so the Relay Yard LATCH looks away and Rin starts combat.
- [x] Added the first two-gate encounter immediately before Echo Node 1.
- [x] Added deterministic encounter completion to the existing checkpoint-state registry.
- [x] Death, F9 and pre-save fall recovery restore the authored enemy and gate state.
- [x] Echo Node synchronization commits the defeated state and 100-point reward.
- [x] The unsaved reward is rolled back if the encounter is reset before synchronization.
- [x] Enemy shots use ray movement and stop on world geometry, low cover or Rin's Hurtbox.
- [x] Fall recovery now retains the intended 25 HP damage after repositioning Rin.
- [x] No paid asset, external API, wallet, Web3 or Unichain dependency was added.

### Owner verification required

- [ ] Enter Relay Yard after powering the bridge and confirm both gates lock.
- [ ] Confirm the first LATCH faces away, stays non-hostile and only alerts after the first player hit.
- [ ] Confirm Relay-9 disables it in four hits.
- [ ] Confirm the 0.55-second warning, three-projectile burst and cooldown are readable.
- [ ] Confirm low cover and solid geometry stop enemy shots.
- [ ] Confirm victory opens both gates and adds exactly 100 score.
- [ ] Before Echo Node 1, separately test fall recovery, F9 and death; each must restore the enemy, gates and previous score.
- [ ] Defeat LATCH again, synchronize Echo Node 1 and verify F9, death, room re-entry and Continue keep the encounter cleared.
- [ ] Test a slot created before M4.2; the encounter must appear incomplete rather than corrupting the save.
- [ ] Confirm Pause, keyboard, mouse, gamepad and RU/EN switching remain functional.
- [ ] Confirm no red errors appear.

## Next planned block

M4.3: mandatory Vektor-12 reward after the first encounter, two active weapon slots and weapon switching.


## M4.2.1 - Completion-menu input and routing hotfix

### Implemented

- [x] Moved result-screen accept/cancel handling from `_unhandled_input` to `_input`.
- [x] Kept the visible button signal for mouse activation.
- [x] Set decorative result controls to ignore pointer input.
- [x] Made result UI process independently of pause state.
- [x] Added a duplicate-transition guard and deferred SceneRouter call.
- [x] Explicitly unpaused SceneTree before Main Menu routing.
- [x] Left enemy AI, encounter data, score and checkpoint schema unchanged.

### Owner verification required

- [ ] Finish Silent Relay and click Back to Main Menu.
- [ ] Repeat with Enter or gamepad A.
- [ ] Repeat with Esc or gamepad B.
- [ ] Navigate every Main Menu button after returning.
- [ ] Continue the same save and confirm it loads without a stuck overlay or paused tree.
- [ ] Confirm no red errors appear.


## M4.2.1.1 - Gamepad face-button compatibility hotfix

### Implemented

- [x] Added `jump` as an explicit completion confirmation action.
- [x] Replaced the single hard-coded face-button index check with indices 0-3.
- [x] Limited broader face-button acceptance to the result screen only.
- [x] Left combat, checkpoints, score, saves and level content unchanged.

### Owner verification required

- [ ] Finish Silent Relay and press the physical A button.
- [ ] Repeat with Start.
- [ ] Return to the level through Continue and confirm the game is not paused.
- [ ] Confirm no red errors appear.


## M4.2.1.2 - Completion A event-consumption fix

### Implemented

- [x] Reproduced the code-level conflict: PlayerController handles `JOY_BUTTON_A` for jump and calls `set_input_as_handled()`.
- [x] Result activation now disables PlayerController `_input` processing.
- [x] Result processing polls the shared `jump` action as a second path independent of raw-event propagation.
- [x] Checkpoint application restores PlayerController input processing.
- [x] Start, cancel, keyboard and mouse paths remain in place.
- [x] Combat and save content are unchanged.

### Owner verification completed

- [x] Physical gamepad A returns to Main Menu from the completion screen.
- [x] Start remains functional.
- [x] A still performs jump during gameplay.
- [x] Owner accepted the hotfix and continued to M4.3.

## M4.3 - Vektor-12, two weapon slots and no visible reticle

### Final accepted state

- [x] Vektor-12 drops at the actual LATCH-01 death position after the enemy finishes its death sequence.
- [x] LATCH-01 flashes for 1.0 second, disappears, then releases the weapon on the floor.
- [x] Two weapon slots, Q/E, LB/RB, automatic fire, reload and reserve work.
- [x] The visible reticle is removed for mouse and gamepad.
- [x] Weapon ownership and both slot states survive Echo save, death, F9 and Continue.
- [x] The M4.3 startup jump regression and parser errors were corrected.
- [x] Owner confirmed the final build works normally.
- [x] M4.3 was pushed by the owner on 2026-07-13.

## M4.4 - KITE Scout and Antenna Bridge

### Implemented in 0.4.4-m4-kite-antenna-bridge

- [x] Created reusable `KiteScout` and `KiteProjectile` scenes/controllers.
- [x] Implemented 35 HP, 20 impact threshold, 115 px/s movement and 500 px detection range.
- [x] Implemented the 0.48-second aim telegraph and 9-damage pulse bolt at 520 px/s.
- [x] Implemented 1.30-second attack cooldown.
- [x] Added medium-distance flying movement and a direct-overhead avoidance rule.
- [x] Added one 100 px retreat when KITE reaches half health.
- [x] Added a 0.35-second falling visual death with no active damage area.
- [x] Added an open KITE contact in L1-C Antenna Bridge.
- [x] Added 80 score and unsaved reward rollback.
- [x] Added checkpoint-aware completion, reset and legacy default state.
- [x] Refactored EncounterController to discover reusable enemy children and support optional gates.
- [x] Kept the existing Relay Yard encounter and Vektor reward API intact.
- [x] Updated RU/EN milestone, objective and status strings.
- [x] Kept all external network and paid dependencies disabled.

### Owner verification required

- [ ] Enter Antenna Bridge and confirm KITE activates only after Rin approaches its 500 px range.
- [ ] Confirm KITE does not remain directly above Rin.
- [ ] Confirm the purple aiming line is visible for about 0.48 seconds before every shot.
- [ ] Confirm solid platforms and low cover block the pulse bolt.
- [ ] Confirm a successful bolt removes 9 HP subject to Rin's existing invulnerability window.
- [ ] Confirm Relay-9 disables KITE in two ordinary hits.
- [ ] Confirm Vektor-12 disables KITE in four ordinary hits.
- [ ] Confirm KITE retreats once by about 100 px after reaching half HP.
- [ ] Confirm death lasts about 0.35 seconds, causes no damage and awards 80 score.
- [ ] Before Echo Node 2, test death, F9 and fall recovery. KITE and score must reset.
- [ ] After Echo Node 2, test death, F9, Continue and room re-entry. KITE must stay cleared.
- [ ] Confirm Relay Yard LATCH, Vektor-12, weapon switching, jumps and gamepad completion A still work.
- [ ] Confirm no red errors appear.
