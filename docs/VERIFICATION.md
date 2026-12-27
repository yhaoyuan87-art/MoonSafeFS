# Verification record

Local test date: 2026-12-28 (Beijing). Linux x86_64.
Moon 0.1.20261218; moonc v1.0.0-rc3+59b6157b9.

- MoonBit JS target: 22/22 tests passed.
- MoonBit Wasm target: 22/22 tests passed.
- MoonBit native target: 22/22 tests passed.
- Node.js: 16/16 tests passed (actual CLI, host filesystem transactions in isolated temporary directories, and demo control script against the actual compiled MoonBit functions).
- Recovery matrix: 8 forward and 8 reverse fault-injection windows, spanning all steps of a swap schedule, all recovered the original file contents.
- Stress regression covers 56 fixed-seed permutations plus a 1000-file cycle (2000 steps) with identity audit; no speed claim is made.
- Production JS build and offline bundle succeeded. The browser script test uses a minimal DOM fixture, not full visual browser automation. Cross-platform GitHub Actions is provided; refer to the live repository's Actions results rather than treating the CI configuration as evidence of a successful run.
- No claim of third-party adoption, performance superiority, guaranteed acceptance or prize.

Before use, review operating constraints, open the standalone preview, and practice with disposable test files. Understand the distinction between planning, auditing, host execution and reverse recovery.
