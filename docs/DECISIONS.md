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

## Source control

- The GitHub repository remains private during development.
- Completed, tested blocks are committed to the `main` branch.
- Never commit passwords, wallet seed phrases, private keys or export credential files.
