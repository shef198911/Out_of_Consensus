# Out of Consensus — M4.5.1.1 Adventure Foundation Hotfix

Current implementation step: **open Relay Yard contact, corrected Echo objective and smooth free gamepad aim**.

- Relay Yard remains open before, during and after the LATCH contact.
- Running past LATCH no longer displays the false message that the encounter is complete.
- Before LATCH is defeated, Echo Node 1 now tells the player to return and disable LATCH-01.
- After LATCH is defeated, the existing Vektor-12 pickup objective remains unchanged.
- Gamepad aiming is now continuous instead of snapping only to horizontal, diagonal and vertical sectors.
- Upward aiming is free through the full upper arc.
- Downward aiming is limited to a 45-degree diagonal so Rin cannot aim directly into her feet.
- Controller aim sensitivity still comes from Settings and now controls smooth angular response.

Testing instructions: [`M4_5_1_1_INSTALL_RU.md`](./M4_5_1_1_INSTALL_RU.md)

Ordered Adventure Foundation plan: [`docs/M4_5_ADVENTURE_FOUNDATION.md`](./docs/M4_5_ADVENTURE_FOUNDATION.md)

The owner confirmed that the open route, LATCH defeat, Vektor-12 drop, Echo activation and previous systems work. M4.5.1.1 still requires a focused retest of the corrected objective and new aiming before the stage is accepted.
