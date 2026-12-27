# Verification record

Local test date: 2026-12-28 (Beijing). Linux x86_64.
Moon 0.1.20261218; moonc v1.0.0-rc3+59b6157b9.

- MoonBit JS target: 13/13 tests passed.
- MoonBit Wasm target: 13/13 tests passed.
- MoonBit native target: 13/13 tests passed.
- Node.js host: 8/8 tests passed (temporary isolated directories, not original user files).
- JS production build succeeded, MoonBit exported planner called in host integration tests; offline demo inline module passed Node syntax validation.
- Browser preview connection was unavailable in this environment; the visual browser flow was not independently verified. Windows/macOS CI is supplied, not yet run.
- No claim of third-party adoption, performance superiority, guaranteed acceptance or prize.

Before submission, review the proposed license; open the standalone demo and walk through swap and conflict; read the limitations, inspect the source, and be able to explain the stage/commit algorithm, rollback of a verified prefix, and why the host uses an exclusive hard link rather than overwriting rename.
