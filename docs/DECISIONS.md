# Out of Consensus — locked project decisions

## Budget

- Development uses only free or already available tools.
- No paid AI APIs, assets, Godot plugins, audio libraries, contractors or monthly servers.
- Local mocks are used instead of paid backend and blockchain deployment during development.
- Steam fee, gas, audit, legal review, code signing, localization and promotion are possible later costs only.

## Product

- The game must remain a complete offline single-player experience.
- A Windows build launches as a normal executable; players do not need Godot.
- Wallet connection and blockchain transactions are never required for campaign progress.
- Web3 and Unichain functionality remains disabled during the current gameplay prototype stages.

## Documentation

- The 15-part GDD is treated as the current design reference and is not crossed out or edited during ordinary implementation.
- Development completion is tracked in `docs/PROGRESS.md`.
- Material implementation changes are recorded in `CHANGELOG.md`.
- Numerical movement values come from GDD 003 and live in `player_config.tres`, not scattered through level scripts.
- Numerical Relay-9 values come from GDD 005 and live in `data/weapons/relay_9.tres`.

## Prototype art and audio

- M1 and M2 use temporary geometric visuals only.
- Final Rin, weapon, projectile, target, VFX and audio assets are not created yet.
- A mechanic must work on placeholder geometry before final art is produced.

## Input

- R is reserved for weapon reload according to GDD 003.
- R remains reserved for reload. The test-room full reset is assigned to F9 from M2.5.
- Keyboard/mouse and gamepad remain equal target control schemes.
- Camera look-ahead follows movement direction, never the mouse or weapon direction.
- Mouse aiming keeps the last stable direction inside a 48 px inner radius around Rin.
- Right-stick aiming uses one custom radial dead zone; action dead zones must not be applied a second time.
- Small analog drift must not switch the active device.
- Free right-stick aiming remains a prototype control scheme; the GDD is not revised by this implementation.
- Controller aim sensitivity is user-adjustable from 20% to 150%, defaults to 50%, and affects only the right stick.

## Source control

- The GitHub repository remains private during development.
- Completed, tested blocks are committed to the `main` branch.
- Never commit passwords, wallet seed phrases, private keys or export credential files.

## Crouch and low cover

- Crouch is an approved gameplay addition requested by the project owner; the current GDD files remain unchanged.
- M2.3 uses hold crouch. A Hold/Toggle accessibility option is deferred until the accessibility settings pass.
- Crouch reduces Rin's collision height, movement speed and temporary visual height.
- Jump input is ignored while crouch is held; Rin can jump after standing.
- Rin cannot stand when the clearance volume above the crouched body is blocked.
- Low cover uses collision layer 13. It may overlap the player but blocks projectile and future line-of-sight queries.
- Actual enemy visibility and enemy projectile behavior behind cover will be connected when enemy AI and incoming damage are implemented.

## M2.4 input safety

- Gameplay jump input is captured before GUI controls and marked handled inside the active test scene.
- Gameplay HUD buttons must not keep keyboard/gamepad focus while the player is moving.
- Analog crouch requires a strong downward input; minor diagonal movement or stick drift must not cancel jump.
- Automatic test-room fall recovery returns Rin to the last safe floor position instead of resetting the entire room.
- F9 is the only manual full-room reset during this prototype.
- Jump is read in the physics loop through the Input Map, matching the owner-verified M1 path.

## M2.6 keyboard and platform handling

- Keyboard A/D/S/Space state is latched from physical key events for gameplay movement, while the Input Map remains available for gamepad input and fallback.
- A 0.10-second horizontal direction grace is allowed only while a keyboard jump is beginning, to prevent a brief keyboard rollover dropout from cancelling forward momentum.
- Elevated test-room platforms are one-way platforms. They can be landed on from above but do not behave like solid walls when Rin jumps from below or brushes their side.
- Low cover is a foreground cover plane, not a solid traversal obstacle. Rin passes behind it, its foreground visual covers the lower body, and projectiles are blocked. Enemy line-of-sight behavior will be connected later.


## M2.7 platform collision categories

- Solid steps, walls, ceilings and blocks collide with Rin from every side and cannot be crossed.
- One-way platforms are a separate traversal object: Rin can jump through them from below and land on top.
- One-way platforms must be visually thin and distinct; a thick filled rectangle must never use one-way collision because it makes Rin appear to stand inside solid geometry.
- Low cover remains a third category: foreground pass-behind cover that blocks projectiles but not player traversal.
- M2.7 changes test geometry only; keyboard and gamepad input code remains unchanged.

## M2.8 gamepad aim behavior

- Right-stick horizontal input is treated as direct left/right intent and flips the aim immediately.
- Opposite horizontal aim must never interpolate through the lower or upper semicircle.
- Downward/upward arcs are entered only when the vertical axis is deliberately dominant.
- Releasing the right stick returns aim to the last deliberate horizontal side.
- Controller sensitivity continues to control only vertical/diagonal response; horizontal side switching is immediate.
- This M2.8 patch does not change keyboard/mouse controls or traversal collision.


## M2.9 gamepad diagonal assist

- The controller prototype uses assisted eight-direction aim sectors for reliable diagonal targeting.
- Horizontal left/right sectors remain immediate and never rotate through an arc.
- Diagonal sectors snap to 45-degree directions when both stick axes are intentional.
- A clearly dominant vertical axis selects straight up or down.
- Releasing the right stick returns to the last horizontal side.
- The controller sensitivity value adjusts the vertical tilt required to leave the horizontal sector.
- Mouse aiming remains fully free and is not quantized.
- M2.9 does not change keyboard movement, jumping, collision or crouch behavior.

## M2.10 keyboard jump reliability

- Keyboard and gamepad jump edges are captured through separate event queues; keyboard jump is not additionally polled through the shared action in the same physics tick.
- Space, W and Up are accepted as equivalent keyboard jump inputs.
- One physical keyboard press may create only one buffered jump request and must be released before another request can be created.
- Keyboard uses one stable full-height jump arc during this prototype. It is not shortened from a polled held-state because keyboard rollover can temporarily hide a held key.
- A keyboard jump with left/right intent guarantees at least 150 px/s horizontal launch speed, preventing a direction+jump chord from turning into a stationary hop.
- Gamepad retains the previously accepted variable-height jump behavior.
- With no directional input in air, horizontal velocity loses only a small amount through dedicated air braking; it must not collapse as if ground braking were applied.
- M2.10 changes no aiming, collision, crouch, low-cover or weapon rules.
## M2.11 gamepad menu navigation

- Every current menu screen must receive a valid default focus when opened.
- D-pad and left-stick up/down move through an explicit cyclic focus chain.
- Gamepad A activates the focused button or checkbox through Godot UI actions.
- Settings sliders keep left/right input for adjustment while up/down changes focus.
- Gamepad B / `ui_cancel` returns from Settings and the local new-game shell.
- Disabled or hidden menu controls are excluded from the focus chain.
- Gameplay HUD controls remain non-focusable so gamepad A cannot trigger a menu action during play.
- M2.11 changes UI focus only and does not alter gameplay input.

## M2.12 menu focus and locomotion facing correction

- Godot Control focus chains use `focus_neighbor_top` and `focus_neighbor_bottom` for directional navigation.
- Sequential focus properties are `focus_previous` and `focus_next`; the nonexistent `focus_neighbor_previous` and `focus_neighbor_next` names must not be used.
- A gamepad-A fallback may activate the currently focused BaseButton only when normal GUI handling leaves the event unhandled, preventing duplicate activation.
- During locomotion, movement direction owns Rin's body facing. Aim may control body facing only while Rin is stationary.
- Pressing the opposite movement direction turns Rin immediately instead of using a backward-walking pose.
- With gamepad aim at rest, the weapon's horizontal rest direction follows locomotion; active aiming remains independent.
- Settings uses early `_input` handling plus direct joypad button index 1 detection for Back, because focused GUI controls may consume `ui_cancel` before `_unhandled_input`.

## M3.1 health and respawn foundation

- M2.12.1 is owner-accepted and its hotfix was pushed before M3 work began.
- Health is owned by a reusable `HealthComponent`; player movement does not calculate HP directly.
- Incoming attacks use the shared `DamagePacket` and enter Rin through an explicit `HurtboxComponent`.
- Rin starts with 100 HP and has no passive regeneration.
- Accepted damage grants 0.75 seconds of invulnerability.
- Light, medium and heavy hit-stun durations are 0.16, 0.22 and 0.28 seconds.
- Death disables player combat and movement until a manual respawn confirmation.
- M3.1 respawn uses the test-room start point only. Echo Node snapshots and persistent save data are reserved for M3.2.
- The test damage pad is prototype-only geometry and is not level content.
- Web3 and Unichain remain disabled.

## M3.2 checkpoint and local save foundation

- M3.1 is owner-accepted and was pushed before checkpoint work began.
- The active checkpoint is represented by a deterministic snapshot, not by serializing the live Player node.
- The M3.2 snapshot stores checkpoint ID, respawn position, current HP, maximum HP, equipped weapon ID and current magazine ammo.
- Echo Node synchronization heals Rin to full before committing the snapshot.
- Death and manual F9 restart restore the same snapshot and reset projectiles plus resettable section targets.
- The current prototype uses the existing active `slot_1`; the full three-slot campaign UI remains a separate M3.3 task.
- Local slot writes use a temporary file, a backup copy and SHA-256 checksum validation.
- Old schema-version-1 saves without a checksum remain loadable and receive a checksum on the next write.
- Checkpoint and campaign state remain entirely local. Unichain is not a save backend and remains disabled.

## M3.2.1 checksum migration decision

- The first M3.2 owner test proved the Echo interaction path but failed before checkpoint commit because the newly written JSON slot failed its own checksum after reload.
- Godot JSON converts numeric values to floats when parsing, so checksum input must be normalized through the same JSON round trip before hashing.
- Schema-v1 files created by the broken M3.2 checksum are treated as migration candidates when their JSON and schema are otherwise valid.
- A migrated slot is rewritten with the corrected checksum on the next successful checkpoint save.
- JSON validity and schema version remain hard failures; checksum mismatch is a migration warning for this prototype build.
- M3.2 is not accepted until persistence, death respawn, F9, Test Room re-entry and Continue pass on the owner machine.

## M3.3 save slots and pause flow

- The campaign prototype exposes exactly three independent local files: `slot_1`, `slot_2` and `slot_3`.
- Selecting a slot changes `AppState.active_slot_id`; gameplay systems never infer a slot from screen order.
- New Game never overwrites an occupied slot on the first press. A second press within four seconds is required.
- Continue opens a slot-selection screen instead of silently using the previous in-memory slot.
- Slot cards read validated save summaries and do not duplicate campaign state inside UI nodes.
- Gameplay pause uses a reusable `PauseMenu` that processes while the SceneTree is paused.
- Restart Checkpoint is not a death: it restores the current snapshot and does not increment the death counter.
- Every route out of pause unpauses the SceneTree before replacing the current screen.
- Campaign slots and checkpoint snapshots remain local. Unichain is not a save backend and stays disabled.

## M3.4 checkpoint-aware section state

- A checkpoint stores stable object IDs and small serializable state dictionaries; it never serializes live Node instances.
- Temporary section objects implement `get_checkpoint_state_id`, `capture_checkpoint_state` and `restore_checkpoint_state`.
- Duplicate or empty state IDs are treated as implementation errors because deterministic restoration depends on stable uniqueness.
- Ordinary Consensus Shards belong to the checkpoint snapshot: collecting one after an Echo Node and then dying restores both the Shard and the pre-collection score.
- A Shard captured as collected at an Echo Node remains collected when that checkpoint is restored.
- The prototype section latch demonstrates non-collectible ON/OFF state using the same registry.
- Enemy positions and unfinished enemy HP are not serialized; resettable combat targets still return to authored state on checkpoint reload.
- Permanent secrets and unique campaign rewards remain outside section snapshots and will use immediate campaign autosave.
- Older checkpoint saves without `section_state` remain valid and restore authored defaults until a new Echo synchronization writes the new snapshot.
- Unichain remains disabled and is not used for checkpoint or campaign persistence.



## M3.5 localization decisions

- The game supports Russian and English from the shared local `LocalizationManager`.
- Russian is the fallback/default for settings files created before language support.
- Language choice is stored locally and never depends on a server, wallet or paid API.
- Current prototype/debug text is localized alongside player-facing menus so owner tests remain understandable.
- Stable save IDs, checkpoint IDs and schema keys stay language-neutral and are never translated in storage.

## M3.6 widescreen and viewport decision

- The prototype design canvas is 1280x720 instead of 640x360 because bilingual debug and checkpoint text no longer fits comfortably in the low-resolution canvas.
- Desktop non-fullscreen mode is maximized; the existing fullscreen setting remains optional.
- `canvas_items` remains the stretch mode so 2D elements render at the target resolution.
- `keep_height` preserves vertical gameplay framing while allowing additional horizontal space on wider displays.
- Fractional scale is allowed because the project is not locked to final pixel-art assets yet.
- HUD debug panels are anchored to screen edges and temporary debug text must not dictate future gameplay composition.
- Camera clamping centers a room on an axis when the visible viewport is larger than that room.



## M3.7 jump-model decision

- The first jump is always the existing short hop; holding the input never extends it.
- One second press is allowed before landing and is consumed as the double jump.
- The target combined apex is 80 px above the first takeoff point, tuned to land only a few pixels above the former full-jump observed apex.
- Double-jump launch speed is derived from remaining vertical distance, so early and late second presses aim for comparable total reach.
- The ability resets on landing and every explicit player reset/recovery path.
- No save schema field is added because double-jump availability is transient movement state.

## M3.7.1 jump balance and held-fire decision

- The single-jump apex is raised by approximately 25% in actual world height, not by multiplying the initial launch velocity blindly.
- `short_jump_velocity` changes from -230 to -310 while the 80 ms launch lock and hold-independent jump model remain unchanged.
- The 80 px double-jump target remains the traversal tool for higher and longer platform gaps.
- Relay-9 reads held Fire input every physics tick, while the existing weapon cooldown remains the sole fire-rate limiter.
- Pressing Fire once still produces one shot because the cooldown prevents duplicate shots in the same press.
- Holding Fire through an empty magazine preserves the existing automatic reload path and resumes firing after reload while input remains held.

## M3.7.2 double-jump height balance decision

- The combined double-jump target apex changes from 80 px to 100 px above the original takeoff point.
- This is a 25% increase in intended height, not a 25% multiplication of launch speed; multiplying speed would increase ballistic height disproportionately.
- Remaining-distance launch-speed calculation and the 620 px/s cap stay unchanged.
- Single-jump tuning and held automatic fire from M3.7.1 remain unchanged.



## M4.1 Silent Relay greybox foundation decision

- Silent Relay starts as a fully traversable greybox before final tiles, enemies or audiovisual polish.
- The six GDD macro sections are represented as one continuous level scene so traversal, camera, checkpoint and route length can be tested immediately.
- The blockout reuses the accepted M1–M3 systems instead of duplicating player, weapon, health, pause or save logic.
- Bridge power and main relay use the existing checkpoint-aware toggle contract, proving level mechanisms can restore deterministically.
- Fall recovery deals 25 HP and returns Rin to the active checkpoint; the first level does not use instant-death pits.
- Main Menu keeps the internal Test Room as a debug route, while prepared New Game and Continue flows enter Silent Relay.
- M4.1 deliberately contains no final enemies, final art, paid assets, audio package, wallet, Web3 or Unichain integration.
- M4.2 will add LATCH-01 and the first real encounter only after the traversal/checkpoint shell passes owner testing.

## M4.1.1 jump-reach decision

- M4.1 owner testing showed that the fixed first jump and the remaining-distance double jump were too weak for authored Silent Relay routes.
- `short_jump_velocity` changes from -310 to -380, restoring an approximately 80 px fixed arc with the existing -520 px/s launch and 80 ms input lock.
- The second airborne press no longer targets one combined apex measured from the original takeoff point.
- The second press now starts the same launch and fixed cut as the first press, adding approximately 80 px of reach from the current airborne position.
- A third airborne press still does nothing, and availability still resets only on landing or explicit player reset/recovery.
- Save data, checkpoint schema, combat, horizontal movement, platform geometry and Web3-disabled state remain unchanged.

## M4.2 LATCH-01 and encounter-state decision

- The first real combat encounter is placed in Relay Yard before Echo Node 1, following the level-one event order in GDD 008.
- The reusable LATCH-01 uses the GDD 006 greybox values: 60 HP, 34 impact threshold, 82 px/s movement, 430 px vision and a 105-degree field of view.
- M4.2 implements the ranged three-shot burst only. The close-range stock strike, weak-point multiplier and final animation set remain later combat-polish tasks.
- The tutorial instance waits for Rin's first hit and keeps its authored facing direction until then; later LATCH instances can use ordinary visual detection.
- The encounter owns a stable checkpoint ID and serializes only `completed`; temporary enemy HP, position, AI timers and in-flight projectiles are never saved.
- Before Echo synchronization, death, F9 or fall recovery restores the authored LATCH and gate state. After synchronization, the completed encounter remains cleared.
- The first encounter grants 100 score on victory. That live reward is removed if the encounter resets before it is committed at an Echo Node.
- Enemy projectiles are transient and are cleared on checkpoint restoration or fall recovery. Low cover and world geometry block them.
- Fall recovery still costs 25 HP; repositioning Rin must not restore the pre-damage health value.
- Vektor-12 is intentionally not bundled into M4.2 so enemy/encounter behavior can be verified independently before the weapon-slot milestone.
- Web3 and Unichain remain disabled.



## M4.2.1 completion-menu and enemy-tuning decision

- Completion-screen navigation must not depend only on `_unhandled_input`, because focused GUI controls can consume accept input first.
- The completion button remains the mouse target, while keyboard/gamepad accept and cancel are handled at the level input stage.
- Main Menu routing is deferred and one-shot so replacing the current screen cannot occur twice inside the same GUI/input callback.
- The LATCH-01 state machine and checkpoint contract are the M4.2 foundation, not final combat balance.
- Existing exported values such as HP, patrol speed, patrol range, vision, windup, burst spacing and cooldown can be tuned later per enemy instance.
- New behaviors such as melee, weak points, smarter pursuit, cover use and difficulty variants belong to later explicit combat milestones rather than this menu hotfix.


## M4.2.1.1 gamepad face-button compatibility decision

- A controller label cannot be assumed to match Godot standardized button index 0 on every Xbox, Nintendo-style or generic layout.
- The result screen accepts the gameplay `jump` action and any pressed face-button index from 0 through 3.
- This broader rule is limited to the completion screen, where every face button has the same harmless intent: return to Main Menu.
- Gameplay jump, fire, interact and reload bindings remain unchanged.
- LATCH-01 behavior and combat balance remain outside this input-only hotfix.


## M4.2.1.2 completion-input ownership decision

- The physical A button is not a controller-layout mystery in this project: it already reaches PlayerController as standardized `JOY_BUTTON_A` and performs jump.
- The failure is input ownership. PlayerController marks the A event handled before the level result controller can react to it.
- While the completion overlay is active, PlayerController input is disabled because gameplay input has no valid purpose on a terminal result screen.
- The level also polls the shared `jump` action during `_process`, providing a propagation-independent confirmation path.
- Input is restored whenever checkpoint/state application returns the level to gameplay.
- No enemy, weapon, checkpoint, score or save-contract behavior is changed by this hotfix.

## M4.3 Vektor-12 and weapon-slot decision

- Vektor-12 is a mandatory campaign reward after the first LATCH-01 encounter and before Echo Node 1.
- Echo Node 1 cannot synchronize until the reward is collected, preventing the player from bypassing the intended progression step.
- Weapon ownership is permanent campaign progression and is autosaved immediately in the active local slot.
- Encounter completion, gates, score and temporary combat state remain checkpoint-scoped. Therefore death or F9 before Echo can restore the encounter while Vektor-12 remains owned.
- The checkpoint snapshot stores both weapon-slot magazines, Vektor reserve, unlock state and active slot. Older snapshots with only `weapon_id` and `magazine_ammo` migrate through a legacy restore path.
- An older checkpoint that already committed the first encounter automatically receives Vektor-12, because the mandatory pickup did not exist when that checkpoint was created.
- Relay-9 remains the infinite-reserve semiautomatic sidearm. Vektor-12 is the finite-reserve automatic rifle.
- Both Q and E, and both LB and RB, use one toggle action because M4.3 contains exactly two active slots.
- Switching uses the GDD 0.18-second lock and a 0.20-second repeat guard, and it cancels reload.
- The visible reticle is removed for both mouse and gamepad. Aiming still rotates the weapon and determines projectile direction.
- Final weapon art, animation, sound, recoil polish, ammo pickups and later weapons remain outside M4.3.
- Web3 and Unichain remain disabled.

## M4.4 KITE and reusable encounter decision

- M4.4 introduces KITE alone in L1-C Antenna Bridge so flying movement and projectile readability can be verified before mixed enemy groups.
- KITE uses the GDD greybox values: 35 HP, 20 impact threshold, 115 px/s movement, 500 px perception, 0.48-second bolt preparation, 9 damage, 520 px/s projectile speed and 1.30-second cooldown.
- The first KITE contact is open rather than gate-locked because Antenna Bridge is a traversal section. The enemy remains checkpoint-aware and awards 80 score.
- KITE keeps a medium horizontal distance, moves away when nearly overhead and performs one 100 px retreat at half health.
- Its death is a 0.35-second visual fall with no damage explosion. Temporary projectiles are cleared by the existing checkpoint reset path.
- EncounterController now discovers enemy children through the shared configure, reset, active and defeated contract. Optional gates allow the same controller to serve locked LATCH arenas and open KITE contacts.
- Encounter checkpoint state continues to store only completion. HP, position, timers and projectiles are transient and reset to authored defaults.
- PIN-3, KITE alarm propagation, weak-point multipliers, mixed LATCH/KITE groups and final audiovisual polish remain later milestones.
- Web3 and Unichain remain disabled.

