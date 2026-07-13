# Out of Consensus — M4.5.1.4 Aim Load Fix

Current implementation step: **remove the parse conflict and reuse the stable parent controller axis reader**.

- Fixed the parse error caused by redeclaring `GAMEPAD_VERTICAL_AXIS_CANDIDATES` in the child script.
- The stepped aim script no longer duplicates controller-axis constants or baseline logic from `WeaponController`.
- Right-stick detection now uses the already tested parent controller reader.
- The child script only applies the requested stepped positions: 30°, 50°, 70° and 90° upward, plus one deliberate 30° downward position.
- Left-stick crouching remains excluded from the final aiming vector.
- Mouse aiming is unchanged.

Testing instructions: [`M4_5_1_4_INSTALL_RU.md`](./M4_5_1_4_INSTALL_RU.md)

M4.5.2 AI perception work remains unstarted until this parse hotfix is tested and accepted.
