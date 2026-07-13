# Out of Consensus — M4.5.1.3 Aim Axis Fix

Current implementation step: **detect the actual right-stick vertical axis and keep stepped aiming**.

- The stepped positions remain 30°, 50°, 70° and 90° upward.
- Downward aim remains one deliberate 30° position.
- The fix now reads the real right-stick vertical axis from common controller layouts instead of relying only on the standard mapping.
- Left-stick crouching is still excluded from weapon aiming.
- Trigger-like axes resting at -1 or +1 are ignored.
- Mouse aiming is unchanged.

Testing instructions: [`M4_5_1_3_INSTALL_RU.md`](./M4_5_1_3_INSTALL_RU.md)

M4.5.2 AI perception work remains unstarted until this aim-axis hotfix is tested and accepted.
