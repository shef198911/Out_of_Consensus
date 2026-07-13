# Out of Consensus — M4.5.1.2 Stepped Aim Correction

Current implementation step: **deliberate stepped gamepad aiming**.

- The open Relay Yard route, corrected Echo Node objective, LATCH defeat, Vektor-12 drop and checkpoint behavior are confirmed working.
- Free continuous gamepad aiming has been removed.
- Upward aim now snaps to fixed positions: 30°, 50°, 70° and 90°.
- 90° is the hard upper limit; the weapon cannot rotate beyond vertical.
- Downward aim has one limited 30° position.
- The downward position requires a deliberate strong press on the right stick.
- Left-stick crouching no longer participates in weapon aiming.
- Releasing the right stick returns the weapon to the current horizontal facing direction.
- Mouse aiming is unchanged.

Testing instructions: [`M4_5_1_2_INSTALL_RU.md`](./M4_5_1_2_INSTALL_RU.md)

Ordered Adventure Foundation plan: [`docs/M4_5_ADVENTURE_FOUNDATION.md`](./docs/M4_5_ADVENTURE_FOUNDATION.md)

M4.5.2 AI perception work remains unstarted until this stepped aiming correction is tested and accepted.
